part of 'place_backup.dart';

/// 파일 내용과, 담지 못해 바꾼 것의 수
class PlaceBackupExport {
  const PlaceBackupExport({
    required this.json,
    required this.placeCount,
    required this.routineCount,
    required this.customSoundCount,
  });

  final String json;
  final int placeCount;

  /// 함께 담은 루틴 수 (#394)
  final int routineCount;

  /// 사용자 음원이라 기본음으로 바꿔 적은 장소 수
  final int customSoundCount;
}

enum PlaceBackupError {
  /// JSON 이 아니다
  notJson,

  /// JSON 이지만 이 앱의 장소 파일이 아니다
  notBackup,

  /// 더 새 버전의 앱이 만든 파일이다
  newerVersion,
}

class PlaceBackupDecoded {
  const PlaceBackupDecoded._({
    required this.places,
    required this.invalidCount,
    required this.routineSection,
  }) : error = null;

  const PlaceBackupDecoded.failure(PlaceBackupError this.error)
    : places = const [],
      invalidCount = 0,
      routineSection = PlaceRoutineSectionDecoded.absent;

  final PlaceBackupError? error;

  /// 새 id 가 붙은, 저장할 수 있는 장소
  final List<AlertPlace> places;

  /// 검증을 통과하지 못해 건너뛴 항목 수
  final int invalidCount;

  /// 파일의 루틴 영역 (#394). 루틴의 장소 id 는 [places] 의 새 id
  final PlaceRoutineSectionDecoded routineSection;
}

class PlaceImportPlan {
  const PlaceImportPlan({
    required this.toAdd,
    required this.duplicateCount,
    required this.overLimitCount,
    required this.finalPlaceIdByIncomingId,
  });

  final List<AlertPlace> toAdd;

  /// 불러온 장소 id > 최종 장소 id (#394, 루틴 참조를 푸는 표)
  ///
  /// 추가한 장소는 자기 id, 이미 있어 건너뛴 장소는 그 기존 장소 id, 상한에 걸린 장소는 없음
  final Map<String, String> finalPlaceIdByIncomingId;

  /// 같은 장소가 이미 있어 건너뛴 수
  final int duplicateCount;

  /// 등록 상한(20개)에 걸려 건너뛴 수
  final int overLimitCount;
}
