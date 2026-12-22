// 도착 알림은 DB 상태와 무관하게 울려야 한다 (#430).
// 판정 경로가 DB 대신 알람 스냅샷·상태 파일을 읽는지, 스냅샷 손상·부재 때 복구 순서가 맞는지 점검.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:ear_loc_alert/app/background/background_alert_port.dart';
import 'package:ear_loc_alert/app/background/decision_repositories.dart';
import 'package:ear_loc_alert/app/background/deferred_write_geofence_event_repository.dart';
import 'package:ear_loc_alert/app/background/geofence_background_processor.dart';
import 'package:ear_loc_alert/app/background/pending_alert.dart';
import 'package:ear_loc_alert/core/database/app_database.dart';
import 'package:ear_loc_alert/core/domain/alert_direction.dart';
import 'package:ear_loc_alert/features/geofence/data/drift_geofence_event_repository.dart';
import 'package:ear_loc_alert/features/geofence/data/file_geofence_state_repository.dart';
import 'package:ear_loc_alert/features/geofence/domain/geofence_evaluator.dart';
import 'package:ear_loc_alert/features/geofence/domain/geofence_event.dart';
import 'package:ear_loc_alert/features/geofence/domain/geofence_state.dart';
import 'package:ear_loc_alert/features/geofence/domain/geofence_state_repository.dart';
import 'package:ear_loc_alert/features/places/data/alarm_snapshot_file.dart';
import 'package:ear_loc_alert/features/places/data/drift_place_repository.dart';
import 'package:ear_loc_alert/features/places/data/snapshot_place_repository.dart';
import 'package:ear_loc_alert/features/places/data/snapshot_writing_place_repository.dart';
import 'package:ear_loc_alert/features/places/domain/alert_place.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

class _IgnoredAlertPort implements BackgroundAlertPort {
  @override
  Future<void> notify(PendingAlert alert) async {}
}

AlertPlace _station({String id = 'station', bool enabled = true}) => AlertPlace(
  id: id,
  name: 'Station',
  latitude: 37.5,
  longitude: 127.1,
  radiusMeters: 500,
  direction: AlertDirection.enter,
  enabled: enabled,
  createdAt: DateTime.utc(2026, 12, 1),
);

void main() {
  late Directory root;
  late Directory alarmDirectory;
  late AlarmSnapshotFile snapshotFile;

  setUp(() {
    root = Directory.systemTemp.createTempSync('earloc_alarm_');
    alarmDirectory = Directory('${root.path}/alarm')..createSync();
    snapshotFile = AlarmSnapshotFile(() async => alarmDirectory);
  });
  tearDown(() => root.deleteSync(recursive: true));

  GeofenceBackgroundProcessor processorOver({
    required SnapshotPlaceRepository places,
    required AppDatabase eventsDatabase,
  }) {
    return GeofenceBackgroundProcessor(
      places: places,
      states: FileGeofenceStateRepository(() async {
        return Directory('${alarmDirectory.path}/states');
      }),
      events: DeferredWriteGeofenceEventRepository(
        DriftGeofenceEventRepository(eventsDatabase),
      ),
      evaluator: const GeofenceEvaluator(),
      alertPort: _IgnoredAlertPort(),
      idGenerator: () => DateTime.now().microsecondsSinceEpoch.toString(),
      clock: DateTime.now,
    );
  }

  SnapshotPlaceRepository placesOver({
    Future<List<AlertPlace>> Function()? loadFromDatabase,
    Future<List<Map<String, Object?>>> Function()? loadNativeFences,
  }) => buildDecisionPlaceRepository(
    snapshotFile: snapshotFile,
    loadFromDatabase:
        loadFromDatabase ?? () async => throw StateError('db unavailable'),
    loadNativeFences: loadNativeFences,
  );

  test('DB 가 닫혀 있어도 스냅샷과 상태 파일만으로 진입 알림이 나간다', () async {
    await snapshotFile.writePlaces([_station()]);
    final closedDatabase = AppDatabase.forTesting(NativeDatabase.memory());
    await closedDatabase.close();
    final processor = processorOver(
      places: placesOver(),
      eventsDatabase: closedDatabase,
    );

    await processor.handleTransition(
      placeId: 'station',
      eventType: GeofenceEventType.exited,
    );
    final alert = await processor.handleTransition(
      placeId: 'station',
      eventType: GeofenceEventType.entered,
    );

    expect(alert, isNotNull);
    expect(alert!.placeName, 'Station');
  });

  test('이력 저장이 실패해도 진입 알림은 나간다 (#446)', () async {
    await snapshotFile.writePlaces([_station()]);
    final closedDatabase = AppDatabase.forTesting(NativeDatabase.memory());
    await closedDatabase.close();
    final processor = GeofenceBackgroundProcessor(
      places: placesOver(),
      states: FileGeofenceStateRepository(() async {
        return Directory('${alarmDirectory.path}/states');
      }),
      events: DriftGeofenceEventRepository(closedDatabase),
      evaluator: const GeofenceEvaluator(),
      alertPort: _IgnoredAlertPort(),
      idGenerator: () => 'event',
      clock: DateTime.now,
    );

    await processor.handleTransition(
      placeId: 'station',
      eventType: GeofenceEventType.exited,
    );
    final alert = await processor.handleTransition(
      placeId: 'station',
      eventType: GeofenceEventType.entered,
    );

    expect(alert?.placeName, 'Station');
  });

  test('현재 스냅샷이 깨지면 백업본으로 판정한다', () async {
    await snapshotFile.writePlaces([_station(id: 'old')]);
    await snapshotFile.writePlaces([_station(id: 'new')]);
    File(
      '${alarmDirectory.path}/${AlarmSnapshotFile.currentFileName}',
    ).writeAsStringSync('{broken');

    final places = await placesOver().findAll();

    expect(places.map((place) => place.id), ['old']);
  });

  test('깨진 현재본은 백업으로 밀려나지 않는다 (백업은 항상 정상본)', () async {
    await snapshotFile.writePlaces([_station(id: 'first')]);
    await snapshotFile.writePlaces([_station(id: 'second')]);
    File(
      '${alarmDirectory.path}/${AlarmSnapshotFile.currentFileName}',
    ).writeAsStringSync('{broken');

    await snapshotFile.writePlaces([_station(id: 'third')]);

    final backup = File(
      '${alarmDirectory.path}/${AlarmSnapshotFile.backupFileName}',
    ).readAsStringSync();
    expect(backup, contains('first'));
    expect(backup, isNot(contains('broken')));
  });

  test('업데이트 직후 스냅샷이 없으면 DB 에서 만들어 파일에 남긴다', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    await DriftPlaceRepository(database).save(_station());

    final places = await placesOver(
      loadFromDatabase: DriftPlaceRepository(database).findAll,
    ).findAll();

    expect(places.single.id, 'station');
    expect((await snapshotFile.read())!.places.single.id, 'station');
  });

  test('스냅샷·DB 모두 실패하면 네이티브 감시 대상으로 판정한다', () async {
    final places = await placesOver(
      loadNativeFences: () async => [
        {
          'placeId': 'native',
          'latitude': 37.5,
          'longitude': 127.1,
          'radiusMeters': 300.0,
          'direction': 'both',
        },
      ],
    ).findAll();

    expect(places.single.id, 'native');
    expect(places.single.radiusMeters, 300);
    expect(places.single.direction, AlertDirection.both);
    // 임시 목록은 스냅샷으로 굳히지 않는다
    expect(await snapshotFile.read(), isNull);
  });

  test('모든 원천이 실패해도 마지막으로 읽은 목록을 쓴다', () async {
    await snapshotFile.writePlaces([_station()]);
    final places = placesOver();
    expect((await places.findAll()).single.id, 'station');

    File(
      '${alarmDirectory.path}/${AlarmSnapshotFile.currentFileName}',
    ).deleteSync();
    final afterLoss = await places.findAll();

    expect(afterLoss.single.id, 'station');
  });

  test('저장·끄기·삭제마다 앱 저장소가 스냅샷을 갱신한다', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final repository = SnapshotWritingPlaceRepository(
      DriftPlaceRepository(database),
      snapshotFile,
    );

    await repository.save(_station());
    expect((await snapshotFile.read())!.places.single.enabled, isTrue);

    await repository.setEnabled('station', enabled: false);
    expect((await snapshotFile.read())!.places.single.enabled, isFalse);

    await repository.setEnabledMany({'station': true});
    expect((await snapshotFile.read())!.places.single.enabled, isTrue);

    await repository.delete('station');
    expect((await snapshotFile.read())!.places, isEmpty);
  });

  test('옛 DB 상태는 파일이 없을 때 한 번 가져오고, 이후엔 파일이 우선한다', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final legacy = FakeLegacyStates({'station': GeofenceState.outside});
    final states = FileGeofenceStateRepository(
      () async => Directory('${alarmDirectory.path}/states'),
      legacyStates: legacy,
    );

    expect(await states.stateOf('station'), GeofenceState.outside);
    await states.updateState('station', GeofenceState.inside);

    expect(await states.stateOf('station'), GeofenceState.inside);
    expect((await states.allStates())['station'], GeofenceState.inside);
  });

  test('강제 종료 직후처럼 여러 연결이 동시에 열려도 모두 성공한다', () async {
    final databaseFile = File('${root.path}/app.sqlite');
    // 이전 프로세스가 WAL 을 남기고 죽은 상태를 만든다
    final previous = sqlite3.open(databaseFile.path);
    previous.execute('PRAGMA journal_mode = WAL;');
    previous.execute('CREATE TABLE t (v INTEGER);');
    previous.execute('INSERT INTO t VALUES (1);');

    final results = await Future.wait([
      for (var index = 0; index < 6; index++)
        Future(() async {
          final database = AppDatabase.forTesting(
            NativeDatabase.createInBackground(
              databaseFile,
              setup: configureDatabaseConnection,
            ),
          );
          try {
            final rows = await database
                .customSelect('SELECT COUNT(*) AS c FROM t')
                .get();
            return rows.single.data['c'];
          } finally {
            await database.close();
          }
        }),
    ]);
    previous.dispose();

    expect(results, everyElement(1));
  });
}

/// 테스트용 옛 상태 저장소 (읽기만)
class FakeLegacyStates implements GeofenceStateRepository {
  FakeLegacyStates(this._states);
  final Map<String, GeofenceState> _states;

  @override
  Future<GeofenceState> stateOf(String placeId) async =>
      _states[placeId] ?? GeofenceState.unknown;

  @override
  Future<Map<String, GeofenceState>> allStates() async => _states;

  @override
  Future<void> updateState(String placeId, GeofenceState state) async {}

  @override
  Future<void> remove(String placeId) async {}
}
