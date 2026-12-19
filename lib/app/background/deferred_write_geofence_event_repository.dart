import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../core/diagnostics/diagnostics.dart';
import '../../features/geofence/domain/geofence_event.dart';
import '../../features/geofence/domain/geofence_event_repository.dart';

/// 감시 엔진용 이벤트 기록: 쓰기 실패 시 메모리에 두고 다음 기록 때 다시 씀 (#425)
///
/// 이벤트는 이력일 뿐이라 기록 실패가 도착 알림을 막으면 안 됨.
///
/// **기록을 기다리지도 않는다** (#428). 판정은 이 호출이 끝나야 알림을 돌려주는데,
/// 앱 프로세스가 죽었다 살아난 엔진에서는 첫 이벤트 기록이 곧 DB 의 첫 열기다
/// (장소·상태는 스냅샷·상태 파일을 읽어 그 전에 DB 를 열 일이 없다, 결정 096).
/// 그 열기와 잠금 대기(busy_timeout 5초)가 판정 줄과 네이티브 발화 사이에 그대로
/// 끼어 발화를 늦춘다 (CI 에뮬레이터에서 kill 뒤에만 수 초 늦은 실행이 있었다).
/// 쓰기는 뒤에서 순서대로 한다 (결정 098).
class DeferredWriteGeofenceEventRepository implements GeofenceEventRepository {
  DeferredWriteGeofenceEventRepository(this._database);

  final GeofenceEventRepository _database;

  /// 뒤에서 도는 쓰기. 한 번에 하나만 돈다
  Future<void>? _flushing;
  bool _isFlushing = false;

  /// 아직 못 쓴 이벤트 (발생 순서)
  final List<GeofenceEvent> _pendingEvents = [];

  /// 메모리에 쌓아 둘 최대 건수 (넘으면 오래된 것부터 버림)
  static const int _maximumPendingEventCount = 200;

  /// 쌓아 두고 바로 돌아온다. 실제 쓰기는 [_flush] 가 뒤에서 한다
  @override
  Future<void> record(GeofenceEvent event) {
    _pendingEvents.add(event);
    if (_pendingEvents.length > _maximumPendingEventCount) {
      _pendingEvents.removeAt(0);
    }
    if (!_isFlushing) {
      _isFlushing = true;
      _flushing = _flush();
    }
    return Future<void>.value();
  }

  /// 뒤에서 돌던 쓰기가 끝날 때까지 기다린다 (테스트용)
  @visibleForTesting
  Future<void> drain() => _flushing ?? Future<void>.value();

  /// 쌓인 이벤트를 순서대로 쓴다. 실패하면 남겨 두고 멈춤 > 다음 기록 때 다시 시작
  Future<void> _flush() async {
    try {
      while (_pendingEvents.isNotEmpty) {
        final pendingEvent = _pendingEvents.first;
        try {
          await _database.record(pendingEvent);
          _pendingEvents.remove(pendingEvent);
        } on Object catch (error) {
          Diagnostics.log(
            'engine',
            'event write deferred place=${pendingEvent.placeId} '
                'type=${pendingEvent.type.name} pending=${_pendingEvents.length} '
                'error=$error',
          );
          return;
        }
      }
    } finally {
      // 반복이 끝난 같은 순간에 내린다: 사이에 들어온 기록이 쓰기 없이 남지 않게
      _isFlushing = false;
    }
  }

  @override
  Future<List<GeofenceEvent>> findRecent({int limit = 100}) =>
      _database.findRecent(limit: limit);

  @override
  Future<List<GeofenceEvent>> findNotified({
    required DateTime sinceUtc,
    int limit = 1000,
  }) => _database.findNotified(sinceUtc: sinceUtc, limit: limit);

  @override
  Future<List<GeofenceEvent>> findByPlace(String placeId, {int limit = 100}) =>
      _database.findByPlace(placeId, limit: limit);

  @override
  Future<int> deleteOlderThan(DateTime cutoffUtc) =>
      _database.deleteOlderThan(cutoffUtc);
}
