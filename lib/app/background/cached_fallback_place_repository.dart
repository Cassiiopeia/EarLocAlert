import '../../core/diagnostics/diagnostics.dart';
import '../../features/places/domain/alert_place.dart';
import '../../features/places/domain/place_repository.dart';

/// 감시 엔진용 장소 읽기: DB 읽기 실패 시 마지막으로 읽은 목록으로 판정 (#425)
///
/// DB 가 잠겨도 도착 알림은 울려야 함. 쓰기는 그대로 위임 (엔진은 장소를 쓰지 않음).
class CachedFallbackPlaceRepository implements PlaceRepository {
  CachedFallbackPlaceRepository(this._database);

  final PlaceRepository _database;

  /// 마지막으로 성공한 전체 목록 (null = 아직 한 번도 못 읽음)
  List<AlertPlace>? _lastKnownPlaces;

  @override
  Future<List<AlertPlace>> findAll() async {
    try {
      final places = await _database.findAll();
      _lastKnownPlaces = places;
      return places;
    } on Object catch (error) {
      return _lastKnownPlacesOrRethrow(error, 'find_all');
    }
  }

  @override
  Future<List<AlertPlace>> findEnabled() async {
    try {
      return await _database.findEnabled();
    } on Object catch (error) {
      final places = _lastKnownPlacesOrRethrow(error, 'find_enabled');
      return places.where((place) => place.enabled).toList();
    }
  }

  @override
  Future<AlertPlace?> findById(String id) async {
    try {
      return await _database.findById(id);
    } on Object catch (error) {
      final places = _lastKnownPlacesOrRethrow(error, 'find_by_id');
      for (final place in places) {
        if (place.id == id) return place;
      }
      return null;
    }
  }

  /// 캐시 있으면 캐시 반환 + 기록, 없으면 원래 오류 그대로
  List<AlertPlace> _lastKnownPlacesOrRethrow(Object error, String operation) {
    final places = _lastKnownPlaces;
    if (places == null) {
      Diagnostics.log(
        'engine',
        'places read failed op=$operation fallback=none error=$error',
      );
      throw error;
    }
    Diagnostics.log(
      'engine',
      'places read failed op=$operation fallback=cached count=${places.length} '
          'error=$error',
    );
    return places;
  }

  @override
  Future<void> save(AlertPlace place) => _database.save(place);

  @override
  Future<void> delete(String id) => _database.delete(id);

  @override
  Future<void> setEnabled(String id, {required bool enabled}) =>
      _database.setEnabled(id, enabled: enabled);

  @override
  Future<void> setEnabledMany(Map<String, bool> enabledById) =>
      _database.setEnabledMany(enabledById);

  @override
  Future<int> count() => _database.count();

  @override
  Stream<List<AlertPlace>> watchAll() => _database.watchAll();
}
