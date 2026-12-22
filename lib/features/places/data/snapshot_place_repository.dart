import '../../../core/diagnostics/diagnostics.dart';
import '../domain/alert_place.dart';
import '../domain/place_repository.dart';
import 'alarm_snapshot_file.dart';

/// 스냅샷이 없을 때 장소를 다시 만들 원천 하나 (예: DB, 네이티브 감시 대상)
class AlarmSnapshotSource {
  const AlarmSnapshotSource({
    required this.name,
    required this.loadPlaces,
    required this.shouldPersist,
  });

  /// 로그용 이름: database, native_fences
  final String name;
  final Future<List<AlertPlace>> Function() loadPlaces;

  /// 읽은 목록을 스냅샷으로 저장할지 (정보가 빠진 원천은 저장하지 않음)
  final bool shouldPersist;
}

/// 판정 경로 전용 장소 읽기: DB 를 직접 부르지 않음 (#430)
///
/// 읽기 순서 4단계: 스냅샷 파일(현재본 > 백업본) > 재생성 원천(순서대로) > 마지막 정상 목록(메모리)
/// 쓰기는 지원하지 않음 (장소 쓰기는 앱 isolate 의 DB 저장소 몫)
class SnapshotPlaceRepository implements PlaceRepository {
  SnapshotPlaceRepository({
    required AlarmSnapshotFile snapshotFile,
    List<AlarmSnapshotSource> rebuildSources = const [],
    DateTime Function()? clock,
  }) : _snapshotFile = snapshotFile,
       _rebuildSources = rebuildSources,
       _clock = clock ?? DateTime.now;

  final AlarmSnapshotFile _snapshotFile;
  final List<AlarmSnapshotSource> _rebuildSources;
  final DateTime Function() _clock;

  /// 실패한 원천을 다시 부르기까지 쉬는 시간 (DB 대기 5초가 측정마다 반복되지 않게)
  static const Duration sourceRetryCooldown = Duration(seconds: 60);

  /// 마지막으로 읽은 정상 목록 (모든 원천이 실패할 때 사용)
  List<AlertPlace>? _lastGoodPlaces;

  /// 현재본 해석 결과 캐시: 수정 시각·크기가 같으면 다시 해석하지 않음
  DateTime? _cachedModifiedAt;
  int? _cachedSize;

  /// 원천별 마지막 실패 시각
  final Map<String, DateTime> _sourceFailedAtByName = {};

  @override
  Future<List<AlertPlace>> findAll() async {
    final fromFile = await _readSnapshotFile();
    if (fromFile != null) return _remember(fromFile);

    final rebuilt = await _loadFromRebuildSources();
    if (rebuilt != null) return _remember(rebuilt);

    final lastGood = _lastGoodPlaces;
    if (lastGood != null) {
      Diagnostics.log(
        'snapshot',
        'read fallback source=memory places=${lastGood.length}',
      );
      return lastGood;
    }
    Diagnostics.log('snapshot', 'no places source reason=all_sources_failed');
    return const [];
  }

  @override
  Future<List<AlertPlace>> findEnabled() async =>
      (await findAll()).where((place) => place.enabled).toList();

  @override
  Future<AlertPlace?> findById(String id) async {
    for (final place in await findAll()) {
      if (place.id == id) return place;
    }
    return null;
  }

  @override
  Future<int> count() async => (await findAll()).length;

  @override
  Stream<List<AlertPlace>> watchAll() => Stream.fromFuture(findAll());

  @override
  Future<void> save(AlertPlace place) => _rejectWrite('save');

  @override
  Future<void> delete(String id) => _rejectWrite('delete');

  @override
  Future<void> setEnabled(String id, {required bool enabled}) =>
      _rejectWrite('setEnabled');

  @override
  Future<void> markRung(String id) => _rejectWrite('markRung');

  @override
  Future<void> setEnabledMany(Map<String, bool> enabledById) =>
      _rejectWrite('setEnabledMany');

  List<AlertPlace> _remember(List<AlertPlace> places) {
    _lastGoodPlaces = places;
    return places;
  }

  /// 스냅샷 파일 읽기 (현재본이 그대로면 캐시 사용)
  Future<List<AlertPlace>?> _readSnapshotFile() async {
    try {
      final stat = await _snapshotFile.statCurrent();
      final cached = _lastGoodPlaces;
      if (stat != null &&
          cached != null &&
          stat.modified == _cachedModifiedAt &&
          stat.size == _cachedSize) {
        return cached;
      }
      final read = await _snapshotFile.read();
      if (read == null) return null;
      if (read.source == AlarmSnapshotFileSource.current && stat != null) {
        _cachedModifiedAt = stat.modified;
        _cachedSize = stat.size;
      } else {
        _cachedModifiedAt = null;
        _cachedSize = null;
      }
      return read.places;
    } on Object catch (error) {
      Diagnostics.log('snapshot', 'read failed reason=io error=$error');
      return null;
    }
  }

  /// 재생성 원천을 순서대로 시도 (쉬는 중인 원천은 건너뜀)
  Future<List<AlertPlace>?> _loadFromRebuildSources() async {
    final now = _clock();
    for (final source in _rebuildSources) {
      final failedAt = _sourceFailedAtByName[source.name];
      if (failedAt != null && now.difference(failedAt) < sourceRetryCooldown) {
        continue;
      }
      try {
        final places = await source.loadPlaces();
        _sourceFailedAtByName.remove(source.name);
        Diagnostics.log(
          'snapshot',
          'read fallback source=${source.name} places=${places.length}',
        );
        if (source.shouldPersist) await _persistRebuilt(places, source.name);
        return places;
      } on Object catch (error) {
        _sourceFailedAtByName[source.name] = now;
        Diagnostics.log(
          'snapshot',
          'rebuild failed source=${source.name} error=$error',
        );
      }
    }
    return null;
  }

  /// 재생성한 목록을 스냅샷으로 저장 (실패해도 판정은 계속)
  Future<void> _persistRebuilt(
    List<AlertPlace> places,
    String sourceName,
  ) async {
    try {
      await _snapshotFile.writePlaces(places);
      Diagnostics.log('snapshot', 'rebuilt source=$sourceName');
    } on Object catch (error) {
      Diagnostics.log(
        'snapshot',
        'rebuild write failed source=$sourceName error=$error',
      );
    }
  }

  Future<void> _rejectWrite(String operation) {
    throw UnsupportedError(
      'snapshot place repository is read-only (operation=$operation)',
    );
  }
}
