// 첫 동기화가 실패해도 이후 장소 변경은 OS 에 등록돼야 한다 (#447).
import 'dart:async';

import 'package:ear_loc_alert/app/geofence_registration_sync.dart';
import 'package:ear_loc_alert/core/domain/alert_direction.dart';
import 'package:ear_loc_alert/features/geofence/domain/geofence_monitor.dart';
import 'package:ear_loc_alert/features/geofence/domain/geofence_state.dart';
import 'package:ear_loc_alert/features/geofence/domain/geofence_state_repository.dart';
import 'package:ear_loc_alert/features/geofence/domain/geofence_target.dart';
import 'package:ear_loc_alert/features/places/domain/alert_place.dart';
import 'package:ear_loc_alert/features/places/domain/place_repository.dart';
import 'package:flutter_test/flutter_test.dart';

// 첫 조회만 실패하는 저장소
class _FailingFirstReadPlaces implements PlaceRepository {
  final changes = StreamController<List<AlertPlace>>();
  var stored = <AlertPlace>[];
  var isLocked = true;

  @override
  Future<List<AlertPlace>> findAll() async {
    if (isLocked) throw StateError('db locked');
    return stored;
  }

  @override
  Stream<List<AlertPlace>> watchAll() => changes.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingMonitor implements GeofenceMonitor {
  final synced = <List<String>>[];

  @override
  Future<void> sync(List<GeofenceTarget> targets) async =>
      synced.add([for (final target in targets) target.placeId]);

  @override
  Future<List<String>> registeredPlaceIds() async => const [];

  @override
  Future<void> stopAll() async {}
}

class _EmptyStates implements GeofenceStateRepository {
  @override
  Future<GeofenceState> stateOf(String placeId) async => GeofenceState.unknown;

  @override
  Future<Map<String, GeofenceState>> allStates() async => const {};

  @override
  Future<void> updateState(String placeId, GeofenceState state) async {}

  @override
  Future<void> remove(String placeId) async {}
}

void main() {
  test('첫 동기화가 실패해도 구독이 살아 있어 다음 목록을 등록한다', () async {
    final places = _FailingFirstReadPlaces();
    final monitor = _RecordingMonitor();
    final sync = GeofenceRegistrationSync(
      places: places,
      monitor: monitor,
      states: _EmptyStates(),
      maxTargets: 20,
    );

    await sync.start();
    places.isLocked = false;
    places.stored = [
      AlertPlace(
        id: 'station',
        name: 'Station',
        latitude: 37.5,
        longitude: 127.1,
        radiusMeters: 500,
        direction: AlertDirection.enter,
        createdAt: DateTime.utc(2026, 12, 1),
      ),
    ];
    places.changes.add(places.stored);
    await pumpEventQueue();

    expect(monitor.synced, [
      ['station'],
    ]);
  });
}
