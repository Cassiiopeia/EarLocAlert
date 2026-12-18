import '../../core/domain/alert_direction.dart';
import '../../core/storage/alarm_files_directory.dart';
import '../../features/geofence/data/file_geofence_state_repository.dart';
import '../../features/geofence/domain/geofence_state_repository.dart';
import '../../features/places/data/alarm_snapshot_file.dart';
import '../../features/places/data/snapshot_place_repository.dart';
import '../../features/places/domain/alert_place.dart';

/// 판정 경로가 읽는 장소 저장소: 스냅샷 > DB 재생성 > 네이티브 감시 대상 > 메모리 (#430)
///
/// [loadFromDatabase] 는 스냅샷이 없거나 깨졌을 때만 불린다 (판정 경로의 DB 호출은 여기뿐)
SnapshotPlaceRepository buildDecisionPlaceRepository({
  required Future<List<AlertPlace>> Function() loadFromDatabase,
  Future<List<Map<String, Object?>>> Function()? loadNativeFences,
  AlarmSnapshotFile? snapshotFile,
}) {
  return SnapshotPlaceRepository(
    snapshotFile: snapshotFile ?? AlarmSnapshotFile(alarmFilesDirectory),
    rebuildSources: [
      AlarmSnapshotSource(
        name: 'database',
        loadPlaces: loadFromDatabase,
        shouldPersist: true,
      ),
      if (loadNativeFences != null)
        AlarmSnapshotSource(
          name: 'native_fences',
          loadPlaces: () async =>
              placesFromNativeFences(await loadNativeFences()),
          // 이름·알림음이 빠진 임시 목록이라 스냅샷으로 굳히지 않음
          shouldPersist: false,
        ),
    ],
  );
}

/// 판정 경로가 읽는 상태 저장소: 장소별 파일 (옛 DB 값은 파일 없을 때 한 번 가져옴)
GeofenceStateRepository buildDecisionStateRepository({
  GeofenceStateRepository? legacyStates,
}) {
  return FileGeofenceStateRepository(
    alarmStatesDirectory,
    legacyStates: legacyStates,
  );
}

/// 네이티브 저장 감시 대상 > 임시 장소 목록 (마지막 수단)
///
/// 있는 값: id·좌표·반경·방향. 없는 값(이름·알림음·시간대)은 기본값 —
/// 시간대가 빠지면 "항상 알림"이라 안 울리는 쪽보다 안전
List<AlertPlace> placesFromNativeFences(List<Map<String, Object?>> fences) {
  final places = <AlertPlace>[];
  for (final fence in fences) {
    final placeId = fence['placeId'];
    final latitude = fence['latitude'];
    final longitude = fence['longitude'];
    final radiusMeters = fence['radiusMeters'];
    if (placeId is! String ||
        latitude is! num ||
        longitude is! num ||
        radiusMeters is! num) {
      continue;
    }
    places.add(
      AlertPlace(
        id: placeId,
        name: '',
        latitude: latitude.toDouble(),
        longitude: longitude.toDouble(),
        radiusMeters: radiusMeters.round(),
        direction: AlertDirection.values.firstWhere(
          (direction) => direction.name == fence['direction'],
          orElse: () => AlertDirection.enter,
        ),
        createdAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      ),
    );
  }
  return places;
}
