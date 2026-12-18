import '../../core/diagnostics/diagnostics.dart';
import '../../features/geofence/domain/geofence_event.dart';
import '../../features/geofence/domain/geofence_event_repository.dart';

/// 감시 엔진용 이벤트 기록: 쓰기 실패 시 메모리에 두고 다음 기록 때 다시 씀 (#425)
///
/// 이벤트는 이력일 뿐이라 기록 실패가 도착 알림을 막으면 안 됨.
class DeferredWriteGeofenceEventRepository implements GeofenceEventRepository {
  DeferredWriteGeofenceEventRepository(this._database);

  final GeofenceEventRepository _database;

  /// 아직 못 쓴 이벤트 (발생 순서)
  final List<GeofenceEvent> _pendingEvents = [];

  /// 메모리에 쌓아 둘 최대 건수 (넘으면 오래된 것부터 버림)
  static const int _maximumPendingEventCount = 200;

  @override
  Future<void> record(GeofenceEvent event) async {
    _pendingEvents.add(event);
    if (_pendingEvents.length > _maximumPendingEventCount) {
      _pendingEvents.removeAt(0);
    }
    while (_pendingEvents.isNotEmpty) {
      final pendingEvent = _pendingEvents.first;
      try {
        await _database.record(pendingEvent);
        _pendingEvents.removeAt(0);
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
