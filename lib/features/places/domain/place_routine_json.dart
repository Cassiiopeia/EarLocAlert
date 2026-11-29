import 'place_routine.dart';

/// 루틴 한 건의 파일 모양 (#394): 백업 파일과 동기화 파일의 단일 원본
///
/// 모르는 필드는 건너뛰고 없는 선택 필드는 기본값 > 필드를 더해도 파일 버전을 올리지 않음
abstract final class PlaceRoutineJson {
  static const _nameKey = 'name';
  // 장소 참조 목록: 백업 파일은 파일 안 키(p1…), 동기화 파일은 장소 id
  static const _placeReferencesKey = 'places';
  static const _isExclusiveKey = 'isExclusive';

  /// 루틴 > 파일 필드 (id·createdAt 제외). [placeReferences] 는 쓰는 쪽이 정함
  static Map<String, Object?> encode(
    PlaceRoutine routine, {
    required List<String> placeReferences,
  }) => {
    _nameKey: routine.name,
    _placeReferencesKey: placeReferences,
    _isExclusiveKey: routine.isExclusive,
  };

  /// 파일 필드 > 루틴 필드. 이름이 없거나 길면 null (그 루틴만 건너뜀)
  static PlaceRoutineFields? decode(Object? item) {
    if (item is! Map<String, Object?>) return null;
    final rawName = item[_nameKey];
    if (rawName is! String) return null;
    final name = rawName.trim();
    if (name.isEmpty || name.length > PlaceRoutine.maxNameLength) return null;
    final rawReferences = item[_placeReferencesKey];
    return PlaceRoutineFields(
      name: name,
      // 순서 유지, 겹친 참조는 한 번만
      placeReferences: rawReferences is List<Object?>
          ? rawReferences.whereType<String>().toSet().toList()
          : const [],
      isExclusive: item[_isExclusiveKey] == true,
    );
  }
}

/// 파일에서 읽은 루틴 필드 (장소 참조는 아직 풀리지 않음)
class PlaceRoutineFields {
  const PlaceRoutineFields({
    required this.name,
    required this.placeReferences,
    required this.isExclusive,
  });

  final String name;
  final List<String> placeReferences;
  final bool isExclusive;
}
