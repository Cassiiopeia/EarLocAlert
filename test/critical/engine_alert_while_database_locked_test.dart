// 업데이트 직후 DB 잠김으로 도착 알림이 하루 종일 빠진 사고(#425)의 재발 방지 점검.
// 1) 열기 실패한 연결이 다음 쿼리에서 다시 열리는가 2) DB 가 죽어도 진입 알림이 나가는가
import 'dart:io';

import 'package:drift/native.dart';
import 'package:ear_loc_alert/app/background/background_alert_port.dart';
import 'package:ear_loc_alert/app/background/cached_fallback_geofence_state_repository.dart';
import 'package:ear_loc_alert/app/background/cached_fallback_place_repository.dart';
import 'package:ear_loc_alert/app/background/deferred_write_geofence_event_repository.dart';
import 'package:ear_loc_alert/app/background/geofence_background_processor.dart';
import 'package:ear_loc_alert/app/background/pending_alert.dart';
import 'package:ear_loc_alert/core/database/app_database.dart';
import 'package:ear_loc_alert/core/database/reopening_database.dart';
import 'package:ear_loc_alert/core/domain/alert_direction.dart';
import 'package:ear_loc_alert/features/geofence/data/drift_geofence_event_repository.dart';
import 'package:ear_loc_alert/features/geofence/data/drift_geofence_state_repository.dart';
import 'package:ear_loc_alert/features/geofence/domain/geofence_evaluator.dart';
import 'package:ear_loc_alert/features/geofence/domain/geofence_event.dart';
import 'package:ear_loc_alert/features/places/data/drift_place_repository.dart';
import 'package:ear_loc_alert/features/places/domain/alert_place.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

class _IgnoredAlertPort implements BackgroundAlertPort {
  @override
  Future<void> notify(PendingAlert alert) async {}
}

void main() {
  test('열기 실패한 백그라운드 연결은 다음 쿼리에서 새로 열린다', () async {
    final directory = Directory.systemTemp.createTempSync('earloc_reopen_');
    addTearDown(() => directory.deleteSync(recursive: true));
    final databaseFile = File('${directory.path}/app.sqlite');
    // 표식 파일이 있으면 첫 열기만 잠김으로 실패 (설정은 백그라운드 isolate 에서 실행)
    final failOnceMarkerPath = '${directory.path}/fail_once';
    File(failOnceMarkerPath).writeAsStringSync('1');

    final database = AppDatabase.forTesting(
      ReopeningDatabase(
        () => NativeDatabase.createInBackground(
          databaseFile,
          setup: (Database connection) {
            final marker = File(failOnceMarkerPath);
            if (marker.existsSync()) {
              marker.deleteSync();
              throw SqliteException(261, 'database is locked');
            }
            configureDatabaseConnection(connection);
          },
        ),
        connectionLabel: 'test',
      ),
    );
    addTearDown(database.close);

    await expectLater(
      database.customSelect('SELECT 1').get(),
      throwsA(isA<Object>()),
    );
    final rows = await database.customSelect('SELECT 1 AS one').get();

    expect(rows.single.data['one'], 1);
  });

  test('DB 가 열리지 않아도 마지막 장소·상태로 진입 알림이 나간다', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final places = CachedFallbackPlaceRepository(
      DriftPlaceRepository(database),
    );
    final processor = GeofenceBackgroundProcessor(
      places: places,
      states: CachedFallbackGeofenceStateRepository(
        DriftGeofenceStateRepository(database),
      ),
      events: DeferredWriteGeofenceEventRepository(
        DriftGeofenceEventRepository(database),
      ),
      evaluator: const GeofenceEvaluator(),
      alertPort: _IgnoredAlertPort(),
      idGenerator: () => DateTime.now().microsecondsSinceEpoch.toString(),
      clock: DateTime.now,
    );
    await places.save(
      AlertPlace(
        id: 'station',
        name: 'Station',
        latitude: 37.5,
        longitude: 127.1,
        radiusMeters: 500,
        direction: AlertDirection.enter,
        createdAt: DateTime.utc(2026, 12, 1),
      ),
    );
    // 엔진 시작 때처럼 장소를 읽고, 밖에 있었음을 기록
    await places.findAll();
    await processor.handleTransition(
      placeId: 'station',
      eventType: GeofenceEventType.exited,
    );

    // 이후 모든 DB 호출 실패
    await database.close();
    final alert = await processor.handleTransition(
      placeId: 'station',
      eventType: GeofenceEventType.entered,
    );

    expect(alert, isNotNull);
    expect(alert!.placeName, 'Station');
  });
}
