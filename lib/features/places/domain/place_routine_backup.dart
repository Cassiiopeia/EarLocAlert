import '../../../core/domain/id_generator.dart';
import 'alert_place.dart';
import 'place_backup.dart';
import 'place_routine.dart';
import 'place_routine_json.dart';

/// 백업 파일의 루틴 영역 (#394): 쓰기, 읽기, 불러오기 병합 계획
///
/// 파일은 장소 id 를 담지 않음 > 루틴은 파일 안 장소 키(p1…)로 장소를 가리킴
abstract final class PlaceRoutineBackup {
  /// 루틴 > 파일 항목. 장소 id > 파일 안 키 (파일에 없는 장소는 뺌)
  static List<Map<String, Object?>> encodeSection(
    List<PlaceRoutine> routines, {
    required Map<String, String> keyByPlaceId,
  }) => [
    for (final routine in routines)
      PlaceRoutineJson.encode(
        routine,
        placeReferences: [
          for (final placeId in routine.placeIds)
            if (keyByPlaceId[placeId] case final key?) key,
        ],
      ),
  ];

  /// 파일 항목 > 새 id 루틴. 장소 키 > 읽은 장소의 새 id (모르는 키는 뺌)
  ///
  /// [section] 이 목록이 아니면 루틴 영역이 없는 옛 파일
  static PlaceRoutineSectionDecoded decodeSection(
    Object? section, {
    required Map<String, String> placeIdByKey,
    required DateTime now,
  }) {
    if (section is! List<Object?>) return PlaceRoutineSectionDecoded.absent;
    final routines = <PlaceRoutine>[];
    var invalidCount = 0;
    for (final item in section) {
      final fields = PlaceRoutineJson.decode(item);
      if (fields == null) {
        invalidCount++;
        continue;
      }
      routines.add(
        PlaceRoutine(
          id: IdGenerator.generate(),
          name: fields.name,
          placeIds: [
            for (final key in fields.placeReferences)
              if (placeIdByKey[key] case final placeId?) placeId,
          ],
          isExclusive: fields.isExclusive,
          // 저장소가 초 단위로 만든 순서를 매김 > 1초씩 벌려 파일 순서 유지
          createdAt: now.toUtc().add(Duration(seconds: routines.length)),
        ),
      );
    }
    return PlaceRoutineSectionDecoded(
      routines: routines,
      invalidCount: invalidCount,
      hasSection: true,
    );
  }

  /// 불러올 루틴 <-> 기존 루틴 병합 계획
  ///
  /// 경우 4개: 추가(같은 이름은 장소 합침), 모두 바꾸기(기존 삭제 후 파일 루틴),
  /// 옛 파일로 모두 바꾸기(기존 루틴을 같은 장소에 다시 이음), 옛 파일 추가(변화 없음)
  static PlaceRoutineImportPlan plan({
    required List<PlaceRoutine> existingRoutines,
    required List<PlaceRoutine> incomingRoutines,
    required bool hasRoutineSection,
    required bool replace,

    /// 불러온 장소 id > 최종 장소 id ([PlaceImportPlan.finalPlaceIdByIncomingId])
    required Map<String, String> finalPlaceIdByIncomingId,
    required List<AlertPlace> existingPlaces,
    required List<AlertPlace> addedPlaces,
  }) {
    if (!hasRoutineSection) {
      return replace
          ? _relinkExisting(
              existingRoutines: existingRoutines,
              existingPlaces: existingPlaces,
              addedPlaces: addedPlaces,
            )
          : PlaceRoutineImportPlan.unchanged;
    }

    final routineByName = <String, PlaceRoutine>{
      if (!replace)
        for (final routine in existingRoutines.reversed)
          _nameKey(routine.name): routine,
    };
    final changedNames = <String>[];
    var addedCount = 0;
    var mergedCount = 0;
    var skippedCount = 0;

    for (final incoming in incomingRoutines) {
      final resolvedPlaceIds = <String>[];
      for (final incomingId in incoming.placeIds) {
        final finalId = finalPlaceIdByIncomingId[incomingId];
        if (finalId != null && !resolvedPlaceIds.contains(finalId)) {
          resolvedPlaceIds.add(finalId);
        }
      }
      // 묶을 장소가 하나도 안 남은 루틴 (상한·깨진 장소)
      if (resolvedPlaceIds.isEmpty) {
        skippedCount++;
        continue;
      }

      final name = _nameKey(incoming.name);
      final sameName = routineByName[name];
      if (sameName == null) {
        routineByName[name] = incoming.copyWith(placeIds: resolvedPlaceIds);
        changedNames.add(name);
        addedCount++;
        continue;
      }
      final newPlaceIds = [
        for (final placeId in resolvedPlaceIds)
          if (!sameName.placeIds.contains(placeId)) placeId,
      ];
      if (newPlaceIds.isEmpty) {
        skippedCount++;
        continue;
      }
      routineByName[name] = sameName.copyWith(
        placeIds: [...sameName.placeIds, ...newPlaceIds],
      );
      // 이번에 새로 넣은 루틴에 또 합친 것은 추가 1건으로 셈
      if (!changedNames.contains(name)) {
        changedNames.add(name);
        mergedCount++;
      }
    }

    return PlaceRoutineImportPlan(
      toSave: [for (final name in changedNames) routineByName[name]!],
      toDeleteIds: replace
          ? [for (final routine in existingRoutines) routine.id]
          : const [],
      addedCount: addedCount,
      mergedCount: mergedCount,
      skippedCount: skippedCount,
      relinkedCount: 0,
    );
  }

  /// 옛 파일로 모두 바꾸기: 지워질 장소 id > 같은 장소(이름 같고 1m 안)의 새 id
  static PlaceRoutineImportPlan _relinkExisting({
    required List<PlaceRoutine> existingRoutines,
    required List<AlertPlace> existingPlaces,
    required List<AlertPlace> addedPlaces,
  }) {
    final existingPlaceById = {
      for (final place in existingPlaces) place.id: place,
    };
    final relinked = <PlaceRoutine>[];
    for (final routine in existingRoutines) {
      final newPlaceIds = <String>[];
      for (final placeId in routine.placeIds) {
        final before = existingPlaceById[placeId];
        if (before == null) continue;
        for (final added in addedPlaces) {
          if (!PlaceBackup.isSamePlace(before, added)) continue;
          if (!newPlaceIds.contains(added.id)) newPlaceIds.add(added.id);
          break;
        }
      }
      relinked.add(routine.copyWith(placeIds: newPlaceIds));
    }
    return PlaceRoutineImportPlan(
      toSave: relinked,
      toDeleteIds: const [],
      addedCount: 0,
      mergedCount: 0,
      skippedCount: 0,
      relinkedCount: relinked.length,
    );
  }

  /// 같은 루틴으로 보는 이름 (앞뒤 공백 제외, 대소문자 무시)
  static String _nameKey(String name) => name.trim().toLowerCase();
}

/// 파일에서 읽은 루틴 영역
class PlaceRoutineSectionDecoded {
  const PlaceRoutineSectionDecoded({
    required this.routines,
    required this.invalidCount,
    required this.hasSection,
  });

  /// 루틴 영역 없음 (#394 이전 파일, 읽기 실패)
  static const absent = PlaceRoutineSectionDecoded(
    routines: [],
    invalidCount: 0,
    hasSection: false,
  );

  /// 새 id 가 붙은 루틴 (장소 id 는 같은 파일에서 읽은 장소의 새 id)
  final List<PlaceRoutine> routines;

  /// 이름이 없거나 깨져 건너뛴 루틴 수
  final int invalidCount;

  /// 파일에 루틴 영역이 있는가 (false = #394 이전 파일)
  final bool hasSection;
}

/// 루틴 불러오기 계획: 저장할 것, 지울 것, 결과 수
class PlaceRoutineImportPlan {
  const PlaceRoutineImportPlan({
    required this.toSave,
    required this.toDeleteIds,
    required this.addedCount,
    required this.mergedCount,
    required this.skippedCount,
    required this.relinkedCount,
  });

  static const unchanged = PlaceRoutineImportPlan(
    toSave: [],
    toDeleteIds: [],
    addedCount: 0,
    mergedCount: 0,
    skippedCount: 0,
    relinkedCount: 0,
  );

  /// 새로 넣거나 내용이 바뀐 루틴 (id 가 같으면 덮어씀)
  final List<PlaceRoutine> toSave;

  /// 모두 바꾸기로 지울 기존 루틴 id
  final List<String> toDeleteIds;

  /// 새로 만든 루틴 수
  final int addedCount;

  /// 같은 이름 루틴에 장소를 합친 수
  final int mergedCount;

  /// 묶을 장소가 없거나 더할 것이 없어 건너뛴 수
  final int skippedCount;

  /// 옛 파일로 모두 바꾸며 새 장소에 다시 이은 기존 루틴 수
  final int relinkedCount;

  /// 사용자에게 보여 줄 불러온 루틴 수
  int get importedCount => addedCount + mergedCount;
}
