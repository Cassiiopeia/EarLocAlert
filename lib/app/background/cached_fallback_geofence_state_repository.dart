import '../../core/diagnostics/diagnostics.dart';
import '../../features/geofence/domain/geofence_state.dart';
import '../../features/geofence/domain/geofence_state_repository.dart';

/// 감시 엔진용 상태 저장: DB 실패 시 메모리 상태로 판정, 쓰기는 다음 성공 때 반영 (#425)
///
/// 상태 쓰기 실패가 판정을 끊으면 도착 알림이 사라짐. 메모리 값이 DB 보다 최신.
class CachedFallbackGeofenceStateRepository implements GeofenceStateRepository {
  CachedFallbackGeofenceStateRepository(this._database);

  final GeofenceStateRepository _database;

  /// 마지막으로 알려진 장소별 상태 (DB 읽기 + 이 엔진의 쓰기)
  final Map<String, GeofenceState> _lastKnownStateByPlaceId = {};

  /// DB 에 아직 못 쓴 변경: 값 null = 삭제
  final Map<String, GeofenceState?> _pendingWriteByPlaceId = {};

  @override
  Future<GeofenceState> stateOf(String placeId) async {
    await _flushPendingWrites();
    // 못 쓴 변경이 있으면 DB 값은 낡음 (삭제 대기 = unknown)
    if (_pendingWriteByPlaceId.containsKey(placeId)) {
      return _lastKnownStateByPlaceId[placeId] ?? GeofenceState.unknown;
    }
    try {
      final state = await _database.stateOf(placeId);
      _lastKnownStateByPlaceId[placeId] = state;
      return state;
    } on Object catch (error) {
      final cachedState = _lastKnownStateByPlaceId[placeId];
      Diagnostics.log(
        'engine',
        'state read failed place=$placeId '
            'fallback=${cachedState?.name ?? 'none'} error=$error',
      );
      if (cachedState == null) rethrow;
      return cachedState;
    }
  }

  @override
  Future<Map<String, GeofenceState>> allStates() async {
    await _flushPendingWrites();
    try {
      final states = await _database.allStates();
      for (final entry in states.entries) {
        if (_pendingWriteByPlaceId.containsKey(entry.key)) continue;
        _lastKnownStateByPlaceId[entry.key] = entry.value;
      }
      return Map.of(_lastKnownStateByPlaceId);
    } on Object catch (error) {
      Diagnostics.log(
        'engine',
        'state read failed op=all_states fallback=cached '
            'count=${_lastKnownStateByPlaceId.length} error=$error',
      );
      if (_lastKnownStateByPlaceId.isEmpty) rethrow;
      return Map.of(_lastKnownStateByPlaceId);
    }
  }

  @override
  Future<void> updateState(String placeId, GeofenceState state) async {
    _lastKnownStateByPlaceId[placeId] = state;
    _pendingWriteByPlaceId[placeId] = state;
    await _flushPendingWrites();
  }

  @override
  Future<void> remove(String placeId) async {
    _lastKnownStateByPlaceId.remove(placeId);
    _pendingWriteByPlaceId[placeId] = null;
    await _flushPendingWrites();
  }

  /// 못 쓴 변경 반영 (실패하면 남겨 두고 다음 호출에 다시, 예외는 던지지 않음)
  Future<void> _flushPendingWrites() async {
    if (_pendingWriteByPlaceId.isEmpty) return;
    for (final placeId in _pendingWriteByPlaceId.keys.toList()) {
      final state = _pendingWriteByPlaceId[placeId];
      try {
        if (state == null) {
          await _database.remove(placeId);
        } else {
          await _database.updateState(placeId, state);
        }
        _pendingWriteByPlaceId.remove(placeId);
      } on Object catch (error) {
        Diagnostics.log(
          'engine',
          'state write deferred place=$placeId state=${state?.name ?? 'removed'} '
              'pending=${_pendingWriteByPlaceId.length} error=$error',
        );
        return;
      }
    }
  }
}
