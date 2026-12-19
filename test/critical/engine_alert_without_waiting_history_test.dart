// 도착 알림은 이력 기록(DB)을 기다리지 않는다 (#428).
// 앱 프로세스가 죽었다 살아난 엔진에서는 첫 이벤트 기록이 곧 DB 의 첫 열기라,
// 판정이 그 쓰기를 기다리면 네이티브 발화가 그만큼 늦는다 (결정 098).
import 'dart:async';

import 'package:ear_loc_alert/app/background/deferred_write_geofence_event_repository.dart';
import 'package:ear_loc_alert/features/geofence/domain/geofence_event.dart';
import 'package:ear_loc_alert/features/geofence/domain/geofence_event_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('기록이 끝나지 않아도 record 는 바로 돌아오고, 쓰기가 풀리면 순서대로 남는다', () async {
    final database = _GatedEventRepository();
    final repository = DeferredWriteGeofenceEventRepository(database);

    // DB 가 열리는 중(쓰기가 멈춰 있음)이어도 판정 쪽 호출은 기다리지 않는다
    await repository
        .record(_event('first'))
        .timeout(const Duration(milliseconds: 200));
    await repository
        .record(_event('second'))
        .timeout(const Duration(milliseconds: 200));
    expect(database.written, isEmpty);

    database.open();
    await repository.drain();

    expect(database.written, ['first', 'second']);
  });

  test('쓰기가 실패하면 남겨 두었다가 다음 기록 때 함께 쓴다', () async {
    final database = _GatedEventRepository()..open();
    final repository = DeferredWriteGeofenceEventRepository(database);

    database.failNext = true;
    await repository.record(_event('locked'));
    await repository.drain();
    expect(database.written, isEmpty);

    await repository.record(_event('after'));
    await repository.drain();

    expect(database.written, ['locked', 'after']);
  });

  test('대조군: DB 쓰기를 직접 기다리면 같은 상황에서 판정이 멈춘다', () async {
    final database = _GatedEventRepository();

    await expectLater(
      database
          .record(_event('blocked'))
          .timeout(const Duration(milliseconds: 200)),
      throwsA(isA<TimeoutException>()),
    );
  });
}

GeofenceEvent _event(String id) => GeofenceEvent(
  id: id,
  placeId: 'station',
  type: GeofenceEventType.entered,
  occurredAt: DateTime.utc(2026, 12, 19, 9),
  latitude: 37.5665,
  longitude: 126.978,
  accuracyMeters: 5,
  notified: true,
);

/// 열리기 전까지 쓰기가 멈춰 있는 DB 흉내 (콜드 엔진의 첫 DB 열기)
class _GatedEventRepository implements GeofenceEventRepository {
  final Completer<void> _opened = Completer<void>();
  final List<String> written = [];
  bool failNext = false;

  void open() {
    if (!_opened.isCompleted) _opened.complete();
  }

  @override
  Future<void> record(GeofenceEvent event) async {
    await _opened.future;
    if (failNext) {
      failNext = false;
      throw StateError('database is locked');
    }
    written.add(event.id);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
