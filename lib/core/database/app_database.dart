import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' show Database;

// 생성 코드(app_database.g.dart)가 쓰는 타입들이다.
// `part` 파일은 이 파일의 import 스코프를 그대로 쓰므로, 여기에 없으면
// "Type 'AlertSchedule' not found" 로 빌드가 깨진다. analysis_options 가
// 생성 파일을 분석에서 제외하기 때문에 `flutter analyze` 는 통과하고
// 실제 컴파일에서만 터진다 — 지우지 않는다.
import '../diagnostics/diagnostics.dart';
import '../domain/alert_schedule.dart';
import '../domain/alert_sound.dart';
import 'alert_schedule_converter.dart';
import 'alert_sound_converter.dart';
import 'reopening_database.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// 앱 로컬 데이터베이스 (docs/03-DOMAIN.md 저장소 경계)
///
/// 백그라운드 진입점에서도 열린다 — 포그라운드 서비스·지오펜스 콜백은
/// UI 없이 실행되므로 이 클래스가 `BuildContext` 에 의존해서는 안 된다
/// (docs/02-ARCHITECTURE.md 규칙 5).
@DriftDatabase(
  tables: [
    AlertPlaces,
    GeofenceEvents,
    GeofenceStates,
    CustomSounds,
    PlaceRoutines,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// [connectionLabel]: 로그에서 연결을 구분하는 이름 (ui / engine / geofence_callback)
  AppDatabase({this.connectionLabel = 'ui'})
    : super(_openConnection(connectionLabel, _mainDatabaseFile));

  final String connectionLabel;

  /// 도착·출발 이력 파일 `{지원 폴더}/history/events.sqlite` (#524)
  ///
  /// 장소 DB 와 파일을 나눠 `history/` 만 OS 백업에서 뺌 (XML 규칙·iOS Swift 와 같은 이름).
  /// 구조는 같은 스키마를 쓰고 `geofence_events` 표만 사용
  AppDatabase.history({this.connectionLabel = 'history'})
    : super(_openConnection(connectionLabel, historyDatabaseFile)) {
    // 같은 클래스의 연결 둘은 서로 다른 파일이라 drift 경고 대상이 아님
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  }

  static Future<File> historyDatabaseFile() async {
    final dir = await getApplicationSupportDirectory();
    return File(p.join(dir.path, 'history', 'events.sqlite'));
  }

  /// 테스트용 — 인메모리 DB 를 주입한다
  AppDatabase.forTesting(super.executor) : connectionLabel = 'test';

  @override
  Future<void> close() {
    Diagnostics.log('db', 'closed label=$connectionLabel');
    return super.close();
  }

  /// v2 — `alert_places.schedules` 추가 (이슈 #81)
  /// v3 — `alert_places.sound` 추가 · `custom_sounds` 테이블 추가 (이슈 #121)
  /// v4 — `alert_places.vibration_pattern` 추가 (#311)
  /// v5 — `place_routines` 테이블 추가 (#315)
  @override
  int get schemaVersion => 6;

  /// 기존 사용자의 데이터를 살린 채 컬럼을 더한다.
  ///
  /// **재생성(`deleteEverything`)을 쓰지 않는다.** 장소를 잃으면 사용자는
  /// 앱을 다시 설정해야 하고, 지오펜스 상태까지 날아가 첫 진입 알림을
  /// 놓친다 (docs/03-DOMAIN.md).
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // 컬럼 기본값이 '[]' 이므로 기존 장소는 전부 "항상 활성"으로
        // 올라온다 — 동작이 바뀌지 않는다
        await m.addColumn(alertPlaces, alertPlaces.schedules);
      }
      if (from < 3) {
        // 기본값이 'preset:default' 라 기존 장소는 지금까지와 같은
        // 소리로 올라온다 — 사용자가 체감하는 변화가 없다
        await m.addColumn(alertPlaces, alertPlaces.sound);
        await m.createTable(customSounds);
      }
      if (from < 4) {
        // nullable 이라 기존 장소는 기본 패턴을 따름 (진동 변화 없음)
        await m.addColumn(alertPlaces, alertPlaces.vibrationPattern);
      }
      if (from < 6) {
        await m.addColumn(alertPlaces, alertPlaces.ringsOnce);
        await m.addColumn(alertPlaces, alertPlaces.hasRung);
      }
      if (from < 5) {
        // 새 테이블이라 기존 데이터 변화 없음
        await m.createTable(placeRoutines);
      }
    },
  );
}

/// 연결 설정: 잠김 대기 > WAL (#337, #425)
///
/// 화면 isolate 와 백그라운드 감시가 같은 파일을 각자 연결로 연다.
/// 대기 없이 열면 한쪽이 쓰는 동안 다른 쪽이 즉시 실패한다.
void configureDatabaseConnection(Database database) {
  // 대기 먼저 (파일을 건드리지 않아 실패하지 않음). 뒤의 PRAGMA 도 이 대기를 받음
  // 잠겨 있어도 5초까지 기다렸다 재시도 (기본 0 = 즉시 실패)
  database.execute('PRAGMA busy_timeout = 5000;');
  _enableWriteAheadLogIfNeeded(database);
}

/// WAL 전환: 이미 WAL 이면 건너뜀, 실패해도 연결은 살림 (다음 연결이 다시 시도)
///
/// 업데이트 직후 다른 연결이 WAL 복구 중이면 전환 문장이 잠김으로 실패한다 (#425).
void _enableWriteAheadLogIfNeeded(Database database) {
  try {
    final currentMode = database
        .select('PRAGMA journal_mode;')
        .first
        .values
        .first;
    if ('$currentMode'.toLowerCase() == 'wal') return;
    database.execute('PRAGMA journal_mode = WAL;');
  } on Object catch (error) {
    Diagnostics.log('db', 'wal setup skipped reason=error error=$error');
  }
}

Future<File> _mainDatabaseFile() async {
  final dir = await getApplicationDocumentsDirectory();
  return File(p.join(dir.path, 'ear_loc_alert.sqlite'));
}

QueryExecutor _openConnection(
  String connectionLabel,
  Future<File> Function() resolveFile,
) {
  // 열기 실패한 연결은 버리고 다음 쿼리에서 새로 연다 (#425)
  return ReopeningDatabase(
    () => LazyDatabase(() async {
      final file = await resolveFile();
      // 잠김 원인 추적: 어느 연결이 살아 있는지 (#340)
      Diagnostics.log('db', 'opened label=$connectionLabel');
      return NativeDatabase.createInBackground(
        file,
        setup: configureDatabaseConnection,
      );
    }),
    connectionLabel: connectionLabel,
  );
}
