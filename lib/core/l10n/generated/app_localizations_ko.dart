// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appName => '이어폰위치알림';

  @override
  String get settingsLanguageTitle => '언어';

  @override
  String get languageSheetHint => '고르면 바로 바뀌어요';

  @override
  String get languageFollowDevice => '기기 설정 따르기';

  @override
  String languageFollowDeviceHint(String language) {
    return '지금은 $language';
  }

  @override
  String get languageChanged => '언어를 바꿨어요';

  @override
  String get languageUndo => '되돌리기';

  @override
  String get permissionLocalOnlyFootnote => '위치 정보는 이 기기에만 저장되고 어디에도 보내지 않아요.';

  @override
  String get onboardingErrorTitle => '권한 상태를 확인하지 못했어요';

  @override
  String get onboardingErrorHint => '잠시 후 다시 시도해 주세요.';

  @override
  String get onboardingRetry => '다시 시도';

  @override
  String get settingsTitle => '설정';

  @override
  String get settingsSectionAlert => '알림';

  @override
  String get settingsVibrationTitle => '진동 세기';

  @override
  String get settingsVolumeTitle => '알림음 크기';

  @override
  String get settingsSectionReach => '알림 도달 권한';

  @override
  String get settingsSectionGeneral => '일반';

  @override
  String get settingsSectionTroubleshoot => '문제 해결';

  @override
  String get settingsDiagnosticsTitle => '동작 기록';

  @override
  String get settingsPermissionGranted => '허용됨';

  @override
  String get settingsPermNotifyTitle => '알림 표시';

  @override
  String get settingsPermNotifyDesc => '없으면 도착해도 알림이 뜨지 않아요';

  @override
  String get settingsPermBatteryTitle => '배터리 최적화 제외';

  @override
  String get settingsPermBatteryDesc => '없으면 절전 중에 알림이 늦거나 오지 않아요';

  @override
  String get settingsPermOverlayTitle => '다른 앱 위에 표시';

  @override
  String get settingsPermOverlayDesc => '없으면 다른 앱을 쓰는 중에 알림 화면이 뜨지 않아요';

  @override
  String get settingsPermFullScreenTitle => '전체 화면 알림';

  @override
  String get settingsPermFullScreenDesc => '없으면 화면이 꺼져 있을 때 알림 화면이 뜨지 않아요';

  @override
  String get diagnosticsTitle => '동작 기록';

  @override
  String get diagnosticsRefresh => '새로고침';

  @override
  String get diagnosticsClear => '지우기';

  @override
  String get diagnosticsCancel => '취소';

  @override
  String get diagnosticsExport => '내보내기';

  @override
  String get diagnosticsExportSubject => '이어폰위치알림 기록';

  @override
  String get diagnosticsCopied => '클립보드에 복사했어요';

  @override
  String get diagnosticsClearTitle => '기록을 지울까요?';

  @override
  String get diagnosticsClearBody => '지운 기록은 되돌릴 수 없어요.';

  @override
  String diagnosticsHeader(int lineCount, String size, String maxSize) {
    return '$lineCount건 · $size / 최대 $maxSize\n이 기기에만 저장되고 전송되지 않아요. 가득 차면 오래된 것부터 지워요';
  }

  @override
  String get diagnosticsReadFailed => '기록을 읽지 못했어요';

  @override
  String get diagnosticsEmpty => '아직 기록이 없어요';

  @override
  String get diagnosticsCopyAll => '전체 복사';

  @override
  String get diagnosticsAppState => '앱 상태';

  @override
  String get diagnosticsAppStateHint => '권한·장소·설정·기기 상태예요. 내보내기에 함께 담겨요';

  @override
  String get diagnosticsSearchHint => '태그·장소·내용 검색';

  @override
  String diagnosticsProblemsOnly(int count) {
    return '문제만 $count';
  }

  @override
  String get diagnosticsAllSources => '전체';

  @override
  String get diagnosticsSourceApp => '앱';

  @override
  String get diagnosticsSourceBackground => '백그라운드';

  @override
  String get diagnosticsSourceNative => '네이티브';

  @override
  String get diagnosticsSourceIos => 'iOS';

  @override
  String diagnosticsShownCount(int shown) {
    return '$shown건 표시 중';
  }

  @override
  String diagnosticsPeriod(String from, String to) {
    return '기간 $from ~ $to';
  }

  @override
  String get diagnosticsNoMatch => '조건에 맞는 기록이 없어요';

  @override
  String get routeDeletedSound => '삭제된 음원 (기본음으로 알림)';

  @override
  String get notificationChannelName => '도착·출발 알림';

  @override
  String get notificationChannelDescription => '등록한 장소에 도착하거나 떠날 때 알립니다';

  @override
  String get notificationArrived => '도착했습니다';

  @override
  String get notificationLeft => '떠났습니다';

  @override
  String get alertScreenLeft => '떠났습니다';

  @override
  String get alertScreenArrived => '도착했습니다';

  @override
  String alertScreenTimeAm(String hour, String minute) {
    return '오전 $hour:$minute';
  }

  @override
  String alertScreenTimePm(String hour, String minute) {
    return '오후 $hour:$minute';
  }

  @override
  String get alertScreenRouteHeadphones => '이어폰으로 알림 중';

  @override
  String get alertScreenRouteSoundFailed => '소리를 재생하지 못해 진동으로 알림 중';

  @override
  String get alertScreenRouteVibrationOnly => '진동으로만 알림 중';

  @override
  String get alertScreenDismiss => '알림 끄기';

  @override
  String get alertAlarmOpenApp => '앱 열기';

  @override
  String alertScreenRadius(int meters) {
    return '반경 ${meters}m';
  }

  @override
  String get alertNotificationChannelName => '알림 진행 중';

  @override
  String get alertNotificationChannelDescription =>
      '알림 화면을 벗어났을 때 다시 돌아오는 알림입니다';

  @override
  String get alertDismissedTitle => '알림을 껐어요';

  @override
  String get volumeTitle => '알림음 크기';

  @override
  String get volumeDescription =>
      '울릴 때 볼륨이 이보다 낮으면 여기까지 올리고, 알림을 끄면 원래대로 돌려놓아요.';

  @override
  String get volumePreviewStop => '미리듣기 멈추기';

  @override
  String get volumePreviewNoHeadphones => '이어폰을 연결해야 미리 들을 수 있어요.';

  @override
  String get volumePreviewFailed => '재생하지 못했어요.';

  @override
  String get vibrationTitle => '진동 세기';

  @override
  String get vibrationDescription => '이어폰이 없으면 진동으로만 알려요. 고르면 그 세기로 한 번 울려요.';

  @override
  String get vibrationWeak => '약하게';

  @override
  String get vibrationNormal => '보통';

  @override
  String get vibrationStrong => '강하게';

  @override
  String get vibrationWeakHint => '조용한 곳에서 주변에 들리지 않게';

  @override
  String get vibrationNormalHint => '기본값';

  @override
  String get vibrationStrongHint => '주머니나 가방 속에서도 느껴지게';

  @override
  String get soundPreview => '미리듣기';

  @override
  String get soundCancel => '취소';

  @override
  String get soundDelete => '삭제';

  @override
  String get soundDone => '완료';

  @override
  String get soundPickerTitle => '알림음';

  @override
  String get soundPickerPresetHeader => '기본 알림음';

  @override
  String soundPickerCustomHeader(int count, int max) {
    return '내 음원  $count/$max';
  }

  @override
  String get soundPickerCustomEmpty => '기기에 있는 음원 파일을 알림음으로 쓸 수 있어요.';

  @override
  String get soundPickerAdd => '음원 추가';

  @override
  String get soundPickerChecking => '확인 중…';

  @override
  String get soundPickerHeadphoneNotice =>
      '이어폰을 연결하면 들어볼 수 있어요. 알림음은 이어폰으로만 나와요.';

  @override
  String get soundPreviewFailed => '재생할 수 없는 음원이에요';

  @override
  String get soundSaveFailed => '음원을 저장하지 못했어요. 잠시 후 다시 시도해 주세요.';

  @override
  String get soundDeleteTitle => '음원을 삭제할까요?';

  @override
  String soundDeleteBody(String name) {
    return '$name\n\n이 음원을 쓰던 장소는 기본음으로 울려요.';
  }

  @override
  String soundDurationMinutesSeconds(int minutes, int seconds) {
    return '$minutes분 $seconds초';
  }

  @override
  String soundImportLimitReached(int max) {
    return '음원은 $max개까지 등록할 수 있어요. 쓰지 않는 음원을 지운 뒤 다시 시도해 주세요.';
  }

  @override
  String soundImportNoExtension(String allowed) {
    return '확장자가 없는 파일이에요. $allowed 형식만 쓸 수 있어요.';
  }

  @override
  String soundImportUnsupported(String extension, String allowed) {
    return '$extension 형식은 쓸 수 없어요. $allowed 형식만 가능해요.';
  }

  @override
  String soundImportTooLarge(String size, String max) {
    return '파일이 너무 커요 ($size / 최대 $max).';
  }

  @override
  String soundImportTooLong(String duration, String max) {
    return '너무 길어요 ($duration / 최대 $max). 알림음은 반복해서 울리니 짧아도 괜찮아요.';
  }

  @override
  String get soundImportNotPlayable => '재생할 수 없는 파일이에요. 다른 파일을 골라 주세요.';

  @override
  String get soundPresetDefault => '기본음';

  @override
  String get soundPresetBell => '종소리';

  @override
  String get soundPresetElectronic => '전자음';

  @override
  String get soundPresetSiren => '사이렌';

  @override
  String get soundPresetChime => '차임';

  @override
  String get placeSearchUnnamed => '이름 없는 장소';

  @override
  String get placePickerTitle => '지도에서 선택';

  @override
  String get placeMyLocation => '내 위치';

  @override
  String get placeSearchHint => '장소·주소 검색';

  @override
  String get placeSearchUnavailable => '지금은 검색할 수 없어요. 지도를 움직여 위치를 맞춰 주세요';

  @override
  String get placePickerPinHint => '지도를 움직여 핀을 맞춰 주세요';

  @override
  String get placePickerConfirm => '이 위치로 선택';

  @override
  String get placeDirectionEnter => '도착 알림';

  @override
  String get placeDirectionExit => '출발 알림';

  @override
  String get placeDirectionBoth => '도착·출발';

  @override
  String placeRadiusInfo(String direction, int meters) {
    return '$direction · 반경 ${meters}m';
  }

  @override
  String placeDeleted(String name) {
    return '\'$name\' 삭제됨';
  }

  @override
  String get placeUndo => '되돌리기';

  @override
  String get placeSwipeDeleteLabel => '삭제';

  @override
  String get placeFormDelete => '이 장소 삭제';

  @override
  String get placeFormDeleteTitle => '이 장소를 삭제할까요?';

  @override
  String placeFormDeleteBody(String name) {
    return '\'$name\' 장소를 지워요. 지운 직후에는 되돌릴 수 있어요.';
  }

  @override
  String get placeDeleteCancel => '취소';

  @override
  String get placeFormLeaveTitle => '저장하지 않고 나갈까요?';

  @override
  String get placeFormLeaveBody => '바꾼 내용은 저장되지 않아요.';

  @override
  String get placeFormKeepEditing => '계속 편집';

  @override
  String get placeFormLeave => '나가기';

  @override
  String get placeFormTitleNew => '장소 등록';

  @override
  String get placeFormTitleEdit => '장소 편집';

  @override
  String get placeFormNameLabel => '이름';

  @override
  String get placeFormNameHint => '예: 내릴 정류장, 약속 장소';

  @override
  String get placeFormLocationLabel => '위치';

  @override
  String get placeFormPickOnMap => '지도에서 선택';

  @override
  String get placeFormRepickOnMap => '지도에서 다시 선택';

  @override
  String get placeFormNoLocation => '아직 위치를 고르지 않았어요';

  @override
  String placeFormCoordinates(String value) {
    return '좌표  $value';
  }

  @override
  String get placeFormCoordinatesManual => '좌표 직접 입력';

  @override
  String get placeFormLatitude => '위도';

  @override
  String get placeFormLongitude => '경도';

  @override
  String get placeFormRadiusLabel => '알림 반경';

  @override
  String placeFormRadiusValue(int meters) {
    return '${meters}m';
  }

  @override
  String get placeFormTimingLabel => '알림 시점';

  @override
  String get placeFormTimingEnter => '도착';

  @override
  String get placeFormTimingExit => '출발';

  @override
  String get placeFormTimingBoth => '둘 다';

  @override
  String get placeFormSoundTitle => '이어폰 소리';

  @override
  String get placeFormSoundDescription => '이어폰이 연결됐을 때만 울려요. 스피커로는 나지 않아요';

  @override
  String get placeFormSoundLabel => '알림음';

  @override
  String get placeFormCustomSound => '내 음원';

  @override
  String get placeFormSubmitNew => '등록';

  @override
  String get placeFormSubmitSave => '저장';

  @override
  String get placeErrorEmptyName => '이름을 입력해 주세요';

  @override
  String placeErrorRadius(int min, int max) {
    return '반경은 ${min}m ~ ${max}m 사이로 정해 주세요';
  }

  @override
  String get placeErrorCoordinates => '위치 좌표가 올바르지 않아요';

  @override
  String placeErrorLimit(int max) {
    return '장소는 $max개까지 등록할 수 있어요';
  }

  @override
  String get placeErrorEmptyWindow =>
      '시간대의 시작과 종료가 같아요. 하루 종일 알리려면 시간대를 지워 주세요';

  @override
  String get placeErrorNoDays => '시간대에 요일을 하나 이상 골라 주세요';

  @override
  String get placeEmptyTitle => '첫 장소를 등록해 주세요';

  @override
  String get placeEmptyAction => '장소 등록';

  @override
  String get placeHomeLocationUnavailable => '현재 위치를 확인할 수 없어요. 위치 권한을 확인해 주세요';

  @override
  String get placeLocationSlow => '현재 위치를 찾는 중 시간이 걸리고 있어요. 잠시 후 다시 눌러주세요';

  @override
  String get placeHomeStatusWatching => '감시 중';

  @override
  String get placeHomeStatusOff => '감시 꺼짐';

  @override
  String get placeHomeStatusChecking => '확인 중';

  @override
  String get placeHomeStatusIdle => '감시 대기';

  @override
  String get placeHomeAudioHeadphones => '이어폰';

  @override
  String get placeHomeAudioVibrationOnly => '진동만';

  @override
  String get placeHomeWeakTitle => '알림이 안 울릴 수 있어요';

  @override
  String get placeHomeWeakChip => '알림 약함';

  @override
  String get decisionFailureTitle => '알림이 동작하지 않아요';

  @override
  String get decisionFailureChip => '동작 안 함';

  @override
  String get decisionFailureNotificationBody => '도착 알림이 지금 동작하지 않아요. 눌러서 다시 켜기';

  @override
  String get decisionFailureRestartButton => '다시 켜기';

  @override
  String get decisionFailureReportButton => '문제 신고';

  @override
  String get decisionFailureRestartDone => '다시 켰어요';

  @override
  String get decisionFailureRestartFailed => '다시 켜지 못했어요';

  @override
  String get placeHomeWeakFixButton => '켜기';

  @override
  String get placeHomeWeakPowerSaving => '절전 중이거나 다른 앱을 쓰는 동안 알림이 약해져요';

  @override
  String placeHomeWeakMissing(String items) {
    return '$items 꺼짐 · 눌러서 켜기';
  }

  @override
  String get placeHomeAddPlace => '장소 추가';

  @override
  String get placeHomeLoadFailed => '장소를 불러오지 못했어요';

  @override
  String get placeHomeSettings => '설정';

  @override
  String get placeHomeSheetExpand => '장소 목록 올리기';

  @override
  String get placeHomeSheetCollapse => '장소 목록 내리기';

  @override
  String get scheduleTitle => '알림 시간대';

  @override
  String get scheduleAlways => '항상 알림';

  @override
  String get scheduleAlwaysHint => '지금은 항상 울려요. 시간대를 넣으면 그 시간에만 울려요';

  @override
  String get scheduleAdd => '시간대 추가';

  @override
  String get scheduleRemove => '이 시간대 삭제';

  @override
  String get scheduleSheetAddTitle => '시간대 추가';

  @override
  String get scheduleSheetEditTitle => '시간대 편집';

  @override
  String get scheduleDaysLabel => '요일';

  @override
  String get scheduleEveryday => '매일';

  @override
  String get scheduleWeekdays => '평일';

  @override
  String get scheduleWeekends => '주말';

  @override
  String get scheduleDayMon => '월';

  @override
  String get scheduleDayTue => '화';

  @override
  String get scheduleDayWed => '수';

  @override
  String get scheduleDayThu => '목';

  @override
  String get scheduleDayFri => '금';

  @override
  String get scheduleDaySat => '토';

  @override
  String get scheduleDaySun => '일';

  @override
  String get scheduleStart => '시작';

  @override
  String get scheduleEnd => '종료';

  @override
  String scheduleCrossesMidnight(String window) {
    return '종료가 시작보다 이르면 다음 날까지 이어져요 ($window)';
  }

  @override
  String get scheduleSameStartEnd => '시작과 종료가 같아요. 하루 종일 알리려면 시간대를 만들지 않아도 돼요.';

  @override
  String get scheduleSave => '저장';

  @override
  String get scheduleAddButton => '추가';

  @override
  String get settingsWatchTitle => '워치로 알림 받기';

  @override
  String get watchGuideIntro =>
      '스마트워치를 차고 있다면 워치에서도 알림을 받을 수 있어요. 워치 쪽 설정을 한 번만 켜 주세요.';

  @override
  String get watchGuideAndroidStep1 => '폰에서 Galaxy Wearable 같은 워치 앱을 열어요';

  @override
  String get watchGuideAndroidStep2 => '워치 설정 → 알림 → 앱 알림으로 들어가요';

  @override
  String watchGuideAndroidStep3(String appName) {
    return '목록에서 \"$appName\"을 켜요';
  }

  @override
  String get watchGuideIosStep1 => 'iPhone에서 Watch 앱을 열어요';

  @override
  String get watchGuideIosStep2 => '알림으로 들어가요';

  @override
  String watchGuideIosStep3(String appName) {
    return '\"$appName\"이 보이면 켜요. iPhone이 잠겨 있을 때 워치로 알림이 가요';
  }

  @override
  String get watchGuideNote => '워치가 울리는 방식은 워치 설정에 따라 다를 수 있어요.';

  @override
  String get watchGuideConfirm => '알겠어요';

  @override
  String get settingsThemeTitle => '화면 모드';

  @override
  String get themeSystem => '기기 설정 따르기';

  @override
  String get themeLight => '라이트';

  @override
  String get themeDark => '다크';

  @override
  String get themeSheetHint => '알림이 울리는 화면은 눈부시지 않게 항상 어둡게 보여요.';

  @override
  String get themeChanged => '화면 모드를 바꿨어요';

  @override
  String get themeUndo => '되돌리기';

  @override
  String get placeFormSaveFailed => '저장하지 못했어요. 잠시 후 다시 시도해 주세요.';

  @override
  String get scheduleCancel => '취소';

  @override
  String scheduleWindow(String days, String start, String end) {
    return '$days $start ~ $end';
  }

  @override
  String scheduleWindowNextDay(String days, String start, String end) {
    return '$days $start ~ $end (익일)';
  }

  @override
  String scheduleTimeRange(String start, String end) {
    return '$start ~ $end';
  }

  @override
  String scheduleTimeRangeNextDay(String start, String end) {
    return '$start ~ $end (익일)';
  }

  @override
  String scheduleMore(String first, int count) {
    return '$first 외 $count개';
  }

  @override
  String get appUpdateReady => '새 버전을 받았어요';

  @override
  String get appUpdateRestart => '다시 시작';

  @override
  String get settingsVersionTitle => '앱 버전';

  @override
  String get settingsVersionCheck => '업데이트 확인';

  @override
  String get appUpdateNone => '지금 받을 수 있는 업데이트가 없어요';

  @override
  String get settingsSectionAbout => '정보';

  @override
  String get settingsTermsTitle => '이용약관';

  @override
  String get settingsPrivacyTitle => '개인정보처리방침';

  @override
  String get settingsLicensesTitle => '오픈소스 라이선스';

  @override
  String get settingsAdPrivacyTitle => '광고 개인정보 설정';

  @override
  String get settingsOpenLinkFailed => '링크를 열 수 없어요. 브라우저가 설치되어 있는지 확인해 주세요';

  @override
  String get settingsLockAlarmTitle => '잠금화면 알람';

  @override
  String get settingsLockAlarmOn => '화면이 꺼져 있으면 잠금 화면 전체에 알람을 띄워요';

  @override
  String get settingsLockAlarmNotDetermined =>
      '허용하면 화면이 꺼져 있을 때 잠금 화면 전체에 알람을 띄워요';

  @override
  String get settingsLockAlarmDenied =>
      '꺼져 있어요. 설정에서 알람을 허용하면 잠금 화면 전체에 알람을 띄워요';

  @override
  String get settingsLockAlarmNeedsNewerOs =>
      '화면 전체를 덮는 알람은 iOS 26 이상에서 쓸 수 있어요. 지금은 알림과 진동으로 알려 드려요.';

  @override
  String get settingsLockAlarmAllow => '허용';

  @override
  String get settingsLockAlarmOpenSettings => '설정 열기';

  @override
  String get settingsVibrationTestTitle => '진동 시험';

  @override
  String get vibrationCheckTitle => '화면이 꺼져 있어도\n진동이 오는지 확인할게요';

  @override
  String get vibrationCheckDescription =>
      '이어폰이 없을 땐 진동이 유일한 알림이에요. 아이폰 설정에 따라 진동이 막혀 있을 수 있어요.';

  @override
  String get vibrationCheckItemNotifications => '알림 허용';

  @override
  String get vibrationCheckItemLockScreen => '잠금 화면에 표시';

  @override
  String get vibrationCheckItemSound => '알림 사운드';

  @override
  String get vibrationCheckItemHaptics => '햅틱 · 진동';

  @override
  String get vibrationCheckStatusOn => '켜짐';

  @override
  String get vibrationCheckStatusOff => '꺼짐';

  @override
  String get vibrationCheckStatusByTest => '시험으로 확인';

  @override
  String get vibrationCheckBlockedHint =>
      '꺼진 항목을 먼저 켜 주세요. 알림 사운드가 꺼지면 진동도 함께 빠져요. 소리는 나지 않는 알림음이에요.';

  @override
  String get vibrationCheckOpenNotificationSettings => '알림 설정 열기';

  @override
  String get vibrationCheckSendTest => '시험 알림 보내기';

  @override
  String get vibrationCheckLater => '나중에';

  @override
  String get vibrationCheckScheduleFailed => '시험 알림을 보내지 못했어요. 다시 눌러 주세요.';

  @override
  String get vibrationCheckNotificationTitle => '진동 점검';

  @override
  String get vibrationCheckNotificationBody => '진동이 왔나요? 앱으로 돌아와 알려 주세요';

  @override
  String get vibrationCheckWaitingTitle => '지금 화면을 잠가 주세요';

  @override
  String vibrationCheckWaitingBody(int seconds) {
    return '$seconds초 뒤 도착 알림과 똑같은 알림이 와요. 진동이 오는지 느껴 보세요.';
  }

  @override
  String get vibrationCheckCancel => '취소';

  @override
  String get vibrationCheckNotLockedTitle => '화면을 잠그지 않았어요';

  @override
  String get vibrationCheckNotLockedBody =>
      '앱이 켜져 있으면 실제 도착과 달라 시험이 안 돼요. 버튼을 누른 뒤 바로 화면을 잠가 주세요.';

  @override
  String get vibrationCheckTryAgain => '다시 시험하기';

  @override
  String get vibrationCheckAskTitle => '방금 알림이 올 때\n진동을 느꼈나요?';

  @override
  String get vibrationCheckAskBody => '소리는 나지 않는 게 맞아요. 떨림만 확인해 주세요.';

  @override
  String get vibrationCheckAnswerFelt => '느꼈어요';

  @override
  String get vibrationCheckAnswerNotFelt => '못 느꼈어요';

  @override
  String get vibrationCheckAnswerNoNotification => '알림이 안 왔어요';

  @override
  String get vibrationCheckGuideHapticsEyebrow => '가장 흔한 원인';

  @override
  String get vibrationCheckGuideHapticsTitle => '햅틱을 \'항상 재생\'으로';

  @override
  String get vibrationCheckGuideAccessibilityEyebrow => '기기 전체 진동 스위치';

  @override
  String get vibrationCheckGuideAccessibilityTitle => '진동 켜기';

  @override
  String get vibrationCheckGuideAccessibilityHint =>
      '이 스위치가 꺼져 있으면 전화와 알림 진동이 전부 막혀요.';

  @override
  String get vibrationCheckGuideFocusEyebrow => '마지막 확인';

  @override
  String get vibrationCheckGuideFocusTitle => '집중 모드에서 이 앱 허용';

  @override
  String get vibrationCheckGuideFocusHint =>
      '\'긴급한 알림\'을 켜도 도착을 알 수 있어요. 집중 모드를 안 쓰면 넘어가세요.';

  @override
  String get vibrationCheckGuideOpenSettingsHint =>
      '\'설정 열기\'는 이 앱 설정 페이지를 열어요. 왼쪽 위 뒤로 버튼으로 설정 첫 화면에 가 주세요.';

  @override
  String get vibrationCheckOpenSettings => '설정 열기';

  @override
  String get vibrationCheckGuideChanged => '바꿨어요';

  @override
  String get vibrationCheckGuideStillNot => '그래도 안 되면';

  @override
  String get vibrationCheckSuccessTitle => '준비됐어요';

  @override
  String get vibrationCheckSuccessBody => '이어폰이 없어도 도착하면\n화면이 꺼진 채로 진동이 와요.';

  @override
  String get vibrationCheckDone => '확인';

  @override
  String get vibrationCheckStillTitle => '다른 앱 알림은 떨리나요?';

  @override
  String get vibrationCheckStillBody =>
      '메시지가 올 때도 안 떨리면 기기 쪽 설정이에요. 벨소리의 햅틱 패턴이 \'없음\'으로 되어 있지 않은지 확인해 보세요.';

  @override
  String get vibrationCheckClose => '닫기';

  @override
  String get iosSettingsRoot => '설정';

  @override
  String get iosSettingsSoundsAndHaptics => '사운드 및 햅틱';

  @override
  String get iosSettingsHaptics => '햅틱';

  @override
  String get iosSettingsHapticsAlways => '항상 재생';

  @override
  String get iosSettingsHapticsSilentOnly => '무음 모드에서 재생';

  @override
  String get iosSettingsHapticsNotInSilent => '무음 모드에서 재생 안 함';

  @override
  String get iosSettingsHapticsNever => '재생 안 함';

  @override
  String get iosSettingsAccessibility => '손쉬운 사용';

  @override
  String get iosSettingsTouch => '터치';

  @override
  String get iosSettingsTapToWake => '탭하여 깨우기';

  @override
  String get iosSettingsShakeToUndo => '흔들어서 실행 취소';

  @override
  String get iosSettingsVibration => '진동';

  @override
  String get iosSettingsFocus => '집중 모드';

  @override
  String get iosSettingsFocusMode => '사용 중인 모드';

  @override
  String get iosSettingsFocusAllowApp => '허용된 알림 › 앱 추가';

  @override
  String get iosSettingsRingtone => '벨소리';

  @override
  String get iosSettingsRingtoneHapticsNotNone => '햅틱 ≠ 없음';

  @override
  String get settingsVibrationCheckTitle => '알림이 안 울린다면';

  @override
  String get settingsVibrationCheckSubtitle => '진동 점검과 아이폰 설정 안내';

  @override
  String get onboardingVibrationCardTitle => '진동이 느껴지는지 확인해 보세요';

  @override
  String get onboardingVibrationCardBody =>
      'iPhone 진동 설정이 꺼져 있으면 도착해도 아무 느낌이 없어요.';

  @override
  String get homeGapNotifications => '알림 허용';

  @override
  String get homeGapLockScreen => '잠금 화면 알림';

  @override
  String get homeGapVibration => '진동';

  @override
  String get homeGapPreciseLocation => '위치 > 정확한 위치';

  @override
  String get homeGapAlwaysLocation => '위치 > 항상';

  @override
  String get locationAccessWarningTitle => '도착 알림이 안 울릴 수 있어요';

  @override
  String get locationAccessWarningBody =>
      '아이폰 설정 > 이 앱 > 위치에서 \"항상\"과 \"정확한 위치\"를 켜 주세요.';

  @override
  String get settingsLockScreenNotifyTitle => '잠금 화면에 표시';

  @override
  String get settingsLockScreenNotifyDesc =>
      '꺼져 있으면 화면이 꺼진 채 도착했을 때 아무것도 보이지 않아요';

  @override
  String get settingsTimeSensitiveTitle => '긴급한 알림';

  @override
  String get settingsTimeSensitiveDesc =>
      '집중 모드에서는 이 앱을 허용하거나 모드의 \'긴급한 알림\'을 켜야 도착을 알 수 있어요';

  @override
  String get notificationActionDismiss => '알림 끄기';

  @override
  String get settingsReportTitle => '문제 신고';

  @override
  String get reportSheetTitle => '문제 신고';

  @override
  String get reportSheetHint => '메일 앱이 열려요. 내용을 적어 직접 보내 주세요.';

  @override
  String get reportAttachLog => '동작 기록 함께 보내기';

  @override
  String get reportAttachLogNote => '설정과 동작 기록이 붙어요. 메일에서 확인한 뒤 직접 보낼 때만 전송돼요.';

  @override
  String get reportIncludeLocation => '장소 위치도 함께 보내기';

  @override
  String get reportIncludeLocationNote =>
      '등록한 장소의 이름·좌표와 기록에 남은 위치 좌표가 첨부에 담겨요.';

  @override
  String get reportOpenMail => '메일 앱 열기';

  @override
  String get reportMailSubject => '[이어폰위치알림] 문제 신고';

  @override
  String get reportMailPrompt => '어떤 문제가 있었는지 적어 주세요.';

  @override
  String get reportMailInfoHeader => '아래는 확인에 필요한 기기 정보예요. 지우지 말아 주세요.';

  @override
  String reportFallbackNotice(String address) {
    return '메일 계정이 없어 공유 화면으로 열었어요. 받는 사람은 $address예요.';
  }

  @override
  String get reportFailed => '메일을 열지 못했어요. 받는 사람 주소를 복사했어요.';

  @override
  String get settingsSectionBackup => '백업';

  @override
  String get settingsBackupExportTitle => '장소 내보내기';

  @override
  String get settingsBackupImportTitle => '장소 불러오기';

  @override
  String get backupExportEmpty => '내보낼 장소가 없어요';

  @override
  String get backupExportSubject => '이어폰위치알림 장소 백업';

  @override
  String backupExportCustomSound(int count) {
    return '내 음원을 쓰는 장소 $count곳은 기본 알림음으로 담았어요';
  }

  @override
  String get backupImportTitle => '장소를 불러올까요?';

  @override
  String backupImportBody(int count, int existing) {
    return '파일에서 장소 $count곳을 찾았어요. 지금 등록된 장소는 $existing곳이에요. 이미 있는 장소는 건너뛰어요.';
  }

  @override
  String get backupImportAdd => '추가하기';

  @override
  String get backupImportReplace => '모두 바꾸기';

  @override
  String get backupCancel => '취소';

  @override
  String get backupReplaceTitle => '기존 장소를 모두 지울까요?';

  @override
  String backupReplaceBody(int existing) {
    return '지금 등록된 장소 $existing곳이 지워지고 파일의 장소로 바뀌어요. 되돌릴 수 없어요.';
  }

  @override
  String get backupReplaceConfirm => '바꾸기';

  @override
  String backupImportResult(int added, int skipped) {
    return '장소 $added곳을 불러왔어요. 건너뜀 $skipped곳';
  }

  @override
  String get backupImportNone => '불러올 새 장소가 없어요';

  @override
  String backupImportBodyWithRoutines(int count, int routines, int existing) {
    return '파일에서 장소 $count곳과 루틴 $routines개를 찾았어요. 지금 등록된 장소는 $existing곳이에요. 이미 있는 장소는 건너뛰고, 이름이 같은 루틴은 장소를 합쳐요.';
  }

  @override
  String backupImportResultWithRoutines(int added, int routines, int skipped) {
    return '장소 $added곳, 루틴 $routines개를 불러왔어요. 건너뜀 $skipped곳';
  }

  @override
  String backupReplaceBodyWithRoutines(int existing) {
    return '지금 등록된 장소 $existing곳과 루틴이 지워지고 파일의 내용으로 바뀌어요. 되돌릴 수 없어요.';
  }

  @override
  String get backupImportInvalid => '이 앱에서 내보낸 장소 파일이 아니에요';

  @override
  String get backupImportNewer => '더 새 버전의 앱에서 만든 파일이에요. 앱을 업데이트한 뒤 다시 불러와 주세요';

  @override
  String get backupImportReadFailed => '파일을 읽지 못했어요';

  @override
  String get proSheetTitle => '평생 이용권';

  @override
  String proSheetBuy(String price) {
    return '평생 이용권 $price';
  }

  @override
  String get proSheetRestore => '이미 구매했나요? 복원하기';

  @override
  String get proSheetColumnFree => '무료';

  @override
  String get proSheetColumnPro => '프로';

  @override
  String get proRowPlaces => '장소';

  @override
  String get proRowSound => '이어폰 알림음';

  @override
  String get proRowBackup => '장소 백업';

  @override
  String get proRowAds => '알림 끈 뒤 광고';

  @override
  String get proValueOnePlace => '1개';

  @override
  String get proValueDefaultSound => '기본 1개';

  @override
  String get proValueAllSounds => '전체 + 내 음원';

  @override
  String get proValueAdsOn => '있음';

  @override
  String get proValueAdsOff => '없음';

  @override
  String get proUnlockAction => '프로로 열기';

  @override
  String get proLockedSounds => '알림음 전체 · 내 음원';

  @override
  String get proLockedBackup => '장소 백업 · 가져오기';

  @override
  String get proLockedExamplePlaceHome => '집';

  @override
  String get proLockedExamplePlaceStation => '역';

  @override
  String get proCardTitle => '장소는 더 많이, 광고는 없이';

  @override
  String get proCardSubtitle => '알림음, 진동 패턴, 루틴, 도착 기록, 백업까지 전부';

  @override
  String proCardUsage(int count, int limit) {
    return '장소 $count/$limit 사용 중';
  }

  @override
  String get proRowLifetime => '평생 이용권';

  @override
  String proDeviceLimitReached(int max) {
    return '장소는 최대 $max개까지 등록할 수 있어요';
  }

  @override
  String get proPriceLoading => '가격 확인 중…';

  @override
  String get proProductUnavailable => '지금은 구매할 수 없어요. 잠시 뒤 다시 시도해 주세요';

  @override
  String get proPurchasePending => '결제가 확인되면 열려요';

  @override
  String get proPurchaseDone => '프로가 열렸어요';

  @override
  String get proPurchaseFailed => '결제를 마치지 못했어요';

  @override
  String get proRestoreNone => '복원할 구매가 없어요';

  @override
  String get proRestoreDone => '구매를 복원했어요';

  @override
  String get proRestoreChecking => '아직 확인 중이에요. 잠시 뒤 다시 눌러 주세요';

  @override
  String get proChipFree => 'FREE';

  @override
  String get proChipPro => 'PRO';

  @override
  String get proInfoTitle => '이용권 정보';

  @override
  String get proInfoStatus => '상태';

  @override
  String get proInfoStatusActive => '사용 중';

  @override
  String get proInfoSource => '열린 방식';

  @override
  String get proSourcePurchase => '구매';

  @override
  String get proInfoPurchasedAt => '구매일';

  @override
  String get proInfoOrderId => '주문 번호';

  @override
  String get proInfoUnknown => '확인 중';

  @override
  String get proInfoNotePurchase =>
      '이 기기의 Google Play 계정으로 구매됐어요. 기기를 바꿔도 같은 계정이면 \"구매 복원\"으로 다시 열려요.';

  @override
  String get proInfoNotePurchaseAppStore =>
      '이 기기의 Apple 계정으로 구매됐어요. 기기를 바꿔도 같은 Apple 계정이면 \"구매 복원\"으로 다시 열려요.';

  @override
  String get proInfoBenefitsTitle => '프로 혜택';

  @override
  String get proInfoRestore => '구매 복원';

  @override
  String get proSheetRedeem => '프로모션 코드 사용';

  @override
  String get proSheetSubtitleGoogle =>
      '구독 아니에요. 한 번 결제하면 같은 Google 계정에서 계속 쓸 수 있어요';

  @override
  String get proSheetSubtitleApple =>
      '구독 아니에요. 한 번 결제하면 같은 Apple 계정에서 계속 쓸 수 있어요';

  @override
  String proValueMaxPlaces(int count) {
    return '최대 $count개';
  }

  @override
  String get proRowBasics => '기본 알림 기능';

  @override
  String proLockedPlacesAfterAlerts(int count) {
    return '벌써 $count번 울렸어요. 장소를 더 추가해 보세요';
  }

  @override
  String get proSheetRedeemAppStore => '오퍼 코드 사용';

  @override
  String get proHeadlineGeneral => '한 번 결제로 전부 열기';

  @override
  String get proHeadlinePlaces => '집과 회사, 둘 다 알림 받기';

  @override
  String get proHeadlineSounds => '좋아하는 소리로 알림 받기';

  @override
  String get proHeadlineVibrationPatterns => '장소마다 다른 진동으로 구분하기';

  @override
  String get proHeadlineHistory => '지난 알림을 한눈에 보기';

  @override
  String get proHeadlineRoutines => '출근길 장소를 한 번에 켜고 끄기';

  @override
  String get proHeadlineBackup => '기기를 바꿔도 장소 그대로';

  @override
  String get homeStatusSheetTitle => '지금 상태';

  @override
  String get homeStatusWatchingDescription => '켜 둔 장소에 도착하거나 출발하면 알려요';

  @override
  String get homeStatusOffDescription =>
      '켜진 장소가 있는데 감시가 멈춰 있어요. 위치 권한을 확인해 주세요';

  @override
  String get homeStatusCheckingDescription => '감시 상태를 확인하고 있어요';

  @override
  String get homeStatusIdleDescription => '켜진 장소가 없어요. 장소를 켜면 감시가 시작돼요';

  @override
  String get homeAudioHeadphonesDescription => '이어폰으로 소리와 진동이 와요';

  @override
  String get homeAudioVibrationOnlyDescription => '이어폰이 없어서 진동으로만 알려요';

  @override
  String get homeStatusFixButton => '권한 확인하러 가기';

  @override
  String get settingsVibrationPatternTitle => '진동 패턴';

  @override
  String get vibrationPatternTitle => '진동 패턴';

  @override
  String get vibrationPatternDescription =>
      '고르면 실제 알림처럼 반복해서 울려 확인할 수 있어요. 다른 걸 고르거나 닫으면 멈춰요. 진동 세기 설정이 함께 적용돼요.';

  @override
  String get vibrationPatternIosNote =>
      'iOS 정책상 앱 화면이 앞에 없으면 진동이 울리지 않을 수 있어요.';

  @override
  String get vibrationPatternFollowDefault => '기본 설정 따르기';

  @override
  String get vibrationPatternFollowDefaultHint => '설정의 진동 패턴으로 울려요';

  @override
  String get vibrationPatternStandard => '기본';

  @override
  String get vibrationPatternDoubleTap => '톡톡';

  @override
  String get vibrationPatternTripleTap => '톡톡톡';

  @override
  String get vibrationPatternHeartbeat => '심장박동';

  @override
  String get vibrationPatternLongShort => '길게, 짧게';

  @override
  String get vibrationPatternShortLong => '짧게, 길게';

  @override
  String get vibrationPatternSos => 'SOS';

  @override
  String get vibrationPatternRapid => '연타';

  @override
  String get vibrationPatternWave => '파도';

  @override
  String get vibrationPatternCrescendo => '점점 강하게';

  @override
  String get vibrationPatternKnock => '노크';

  @override
  String get vibrationPatternWaltz => '쿵짝짝';

  @override
  String get vibrationPatternSiren => '사이렌';

  @override
  String get vibrationPatternLongPulse => '길게 한 번';

  @override
  String get placeFormVibrationTitle => '진동';

  @override
  String get placeFormVibrationPatternLabel => '진동 패턴';

  @override
  String get proRowVibrationPattern => '진동 패턴';

  @override
  String proValueAllPatterns(int count) {
    return '$count가지';
  }

  @override
  String get proLockedVibrationPatterns => '모든 진동 패턴';

  @override
  String get vibrationPatternDone => '완료';

  @override
  String get proValueDefaultPattern => '기본 1개';

  @override
  String get settingsHistoryTitle => '도착 기록';

  @override
  String get historyTitle => '도착 기록';

  @override
  String get historyEmpty => '아직 울린 알림이 없어요';

  @override
  String get historyRetentionNote => '최근 90일 기록만 이 기기에 보관해요';

  @override
  String get historyArrived => '도착';

  @override
  String get historyDeparted => '출발';

  @override
  String get historyDeletedPlace => '삭제된 장소';

  @override
  String get historyToday => '오늘';

  @override
  String get historyYesterday => '어제';

  @override
  String historyDate(int month, int day) {
    return '$month월 $day일';
  }

  @override
  String get historyAllPlaces => '전체';

  @override
  String historySummaryTitle(int days) {
    return '최근 $days일';
  }

  @override
  String get historyArrivalCountTitle => '도착 알림';

  @override
  String get historyDepartureCountTitle => '출발 알림';

  @override
  String get historyTopPlaceTitle => '가장 자주 울린 장소';

  @override
  String historyCount(int count) {
    return '$count회';
  }

  @override
  String get proRowHistory => '도착 기록';

  @override
  String get proValueRecentHistory => '최근 3건';

  @override
  String get proValueFullHistory => '90일 + 요약';

  @override
  String get proLockedHistory => '전체 기록과 요약';

  @override
  String get autoBackupTitle => '자동 백업';

  @override
  String get autoBackupDescription =>
      '고른 폴더에 장소를 바꿀 때마다 백업 파일을 새로 써요. iCloud Drive 같은 곳을 고르면 앱을 지워도 남아요.';

  @override
  String get autoBackupDescriptionAndroid =>
      '고른 폴더 안에 EarLocAlert 폴더를 만들고, 장소를 바꿀 때마다 그 안의 백업 파일을 새로 써요. 문서(Documents) 폴더를 추천해요. 앱을 지워도 남아요.';

  @override
  String get autoBackupOff => '꺼짐 · 폴더를 고르면 켜져요';

  @override
  String autoBackupOnNever(String folder) {
    return '$folder · 아직 백업 전';
  }

  @override
  String autoBackupOnLast(String folder, String time) {
    return '$folder · 마지막 $time';
  }

  @override
  String get autoBackupFolderTitle => '백업 폴더';

  @override
  String get autoBackupNoFolder => '고르지 않음';

  @override
  String get autoBackupLastTitle => '마지막 백업';

  @override
  String get autoBackupNever => '아직 없음';

  @override
  String get autoBackupRestoreHint =>
      '복원할 때는 장소 불러오기에서 earlocalert-places-auto.json 파일을 고르면 돼요.';

  @override
  String get autoBackupChooseFolder => '폴더 고르기';

  @override
  String get autoBackupNow => '지금 백업하기';

  @override
  String get autoBackupTurnOff => '자동 백업 끄기';

  @override
  String get autoBackupDone => '백업했어요';

  @override
  String get autoBackupFailed => '백업하지 못했어요. 폴더를 다시 골라 주세요';

  @override
  String get routineTitle => '루틴';

  @override
  String get routineDescription => '출근길처럼 함께 쓰는 장소를 묶어 두면 홈에서 한 번에 켜고 끌 수 있어요.';

  @override
  String get routineAdd => '루틴 만들기';

  @override
  String get routineManage => '루틴 관리';

  @override
  String get routineHomeHint => '장소를 묶어 한 번에 켜고 꺼요';

  @override
  String get routineNoPlaces => '장소 없음';

  @override
  String routinePlaceCount(int count) {
    return '장소 $count개';
  }

  @override
  String get routineExclusiveShort => '나머지 끄기';

  @override
  String get routineExampleCommute => '출근길';

  @override
  String get routineExampleHome => '퇴근길';

  @override
  String get routineNewTitle => '루틴 만들기';

  @override
  String get routineEditTitle => '루틴 고치기';

  @override
  String get routineNameLabel => '이름';

  @override
  String get routineNameRequired => '이름을 적어 주세요';

  @override
  String get routinePlacesRequired => '장소를 하나 이상 골라 주세요';

  @override
  String get routineSaveFailed => '저장하지 못했어요. 다시 해 주세요';

  @override
  String get routineExclusiveTitle => '켜면 나머지 장소는 끄기';

  @override
  String get routineExclusiveSubtitle => '출근 모드처럼 이 루틴 장소만 울리게 해요';

  @override
  String routinePlacesHeader(int count) {
    return '묶을 장소 ($count개 고름)';
  }

  @override
  String get routineNoPlacesYet => '아직 등록한 장소가 없어요. 장소를 먼저 등록해 주세요.';

  @override
  String get routineSave => '저장';

  @override
  String get routineDelete => '루틴 지우기';

  @override
  String get routineDeleteTitle => '이 루틴을 지울까요?';

  @override
  String get routineDeleteBody => '묶은 장소는 지워지지 않아요.';

  @override
  String get routineCancel => '취소';

  @override
  String get proRowRoutines => '루틴 묶음';

  @override
  String get proLockedRoutines => '루틴으로 장소 묶기';

  @override
  String get coachMarkStatusTitle => '지금 감시 중인지 보여요';

  @override
  String get coachMarkStatusBody =>
      '감시 중인지, 이어폰이 연결됐는지 아이콘으로 보여요. 누르면 지금 상태를 자세히 알려 줘요';

  @override
  String get coachMarkAddTitle => '장소를 등록해요';

  @override
  String get coachMarkAddBody => '지도에서 위치를 고르고 반경과 알림 시점(도착·출발)을 정해요';

  @override
  String get coachMarkSheetTitle => '등록한 장소를 관리해요';

  @override
  String get coachMarkSheetBody =>
      '스위치로 켜고 끌 수 있고, 누르면 수정할 수 있어요. 위로 끌어 올리면 전체 목록이 보여요';

  @override
  String get coachMarkNext => '다음';

  @override
  String get coachMarkDone => '시작하기';

  @override
  String get coachMarkSkip => '건너뛰기';

  @override
  String coachMarkStepCounter(int current, int total) {
    return '$current / $total';
  }

  @override
  String get settingsCoachMarkTitle => '사용법 다시 보기';

  @override
  String get cloudSyncTitle => '구글 드라이브 동기화';

  @override
  String get cloudSyncDescription =>
      '구글 계정에 장소를 저장해요. 앱을 다시 깔거나 다른 기기(iPhone 포함)에서 같은 계정으로 연결하면 장소가 그대로 돌아와요.';

  @override
  String get cloudSyncPrivacyNote =>
      '내 Drive 의 이 앱 전용 공간에만 저장돼요. 다른 파일은 보지 않아요.';

  @override
  String get cloudSyncOff => '꺼짐 · 구글 계정을 연결하면 켜져요';

  @override
  String cloudSyncOnNever(String account) {
    return '$account · 아직 동기화 전';
  }

  @override
  String cloudSyncOnLast(String account, String time) {
    return '$account · 마지막 $time';
  }

  @override
  String get cloudSyncAccountTitle => '계정';

  @override
  String get cloudSyncLastTitle => '마지막 동기화';

  @override
  String get cloudSyncNever => '아직 없음';

  @override
  String get cloudSyncConnect => '구글 계정 연결';

  @override
  String get cloudSyncNow => '지금 동기화';

  @override
  String get cloudSyncDisconnect => '연결 끊기';

  @override
  String get cloudSyncDisconnectDeleteTitle => 'Drive 에 저장된 장소도 지울까요?';

  @override
  String get cloudSyncDisconnectKeep => '남겨 두기';

  @override
  String get cloudSyncDisconnectDelete => '지우기';

  @override
  String get cloudSyncDeleteFailedTitle => 'Drive 데이터를 지우지 못했어요';

  @override
  String get cloudSyncDeleteFailedMessage =>
      '연결은 그대로 두었어요. 인터넷 연결을 확인하고 다시 시도해 주세요';

  @override
  String get cloudSyncDeleteClose => '닫기';

  @override
  String get cloudSyncDone => '동기화했어요';

  @override
  String get cloudSyncFailed => '동기화하지 못했어요. 인터넷 연결을 확인해 주세요';

  @override
  String get cloudSyncConnectFailed => '구글 계정을 연결하지 못했어요';

  @override
  String get cloudSyncNewerVersion => '앱을 업데이트하면 동기화할 수 있어요';

  @override
  String get cloudSyncImportTitle => '장소를 가져올까요?';

  @override
  String cloudSyncImportMessage(int count, String device, String date) {
    return 'Drive 에 장소 $count개가 있어요 ($device, $date 저장)';
  }

  @override
  String get cloudSyncImportConfirm => '가져오기';

  @override
  String get cloudSyncImportLater => '나중에';

  @override
  String get devToolsTitle => '개발자 도구';

  @override
  String get devToolsDescription => '테스트 빌드 전용입니다. 강제값은 앱을 다시 켜면 꺼집니다';

  @override
  String get devToolsOpen => '개발자 도구 열기';

  @override
  String get devToolsTabPlan => '등급';

  @override
  String get devToolsTabSituation => '상황';

  @override
  String get devToolsTabDiagnostics => '진단';

  @override
  String get devToolsProSection => '등급 강제';

  @override
  String get devToolsProActual => '실제 값 따르기';

  @override
  String get devToolsProForceFree => '무료로 보기';

  @override
  String get devToolsProForcePro => '프로로 보기';

  @override
  String get devToolsProStored => '저장된 등급';

  @override
  String get devToolsProShown => '지금 화면 등급';

  @override
  String get devToolsProFree => '무료';

  @override
  String get devToolsProPro => '프로';

  @override
  String get devToolsPlaceLimit => '장소 한도';

  @override
  String get devToolsPurchaseOrder => '구매 주문 번호';

  @override
  String get devToolsNone => '없음';

  @override
  String get devToolsAlertSection => '알림 시험';

  @override
  String get devToolsAlertArrive => '도착 알림 바로 울리기';

  @override
  String get devToolsAlertLeave => '출발 알림 바로 울리기';

  @override
  String get devToolsAlertSubtitle => '첫 장소로 실제 알림 경로를 탑니다';

  @override
  String get devToolsAlertQueued => '3초 안에 알림이 울립니다';

  @override
  String get devToolsAlertNoPlace => '장소를 먼저 등록하세요';

  @override
  String get devToolsAdSection => '광고';

  @override
  String get devToolsAdShowNow => '전면광고 바로 보기';

  @override
  String get devToolsAdNotReady => '광고를 아직 불러오지 못했습니다';

  @override
  String get devToolsAdReset => '광고 빈도 기록 초기화';

  @override
  String get devToolsReviewSection => '후기 요청';

  @override
  String get devToolsReviewReset => '후기 요청 조건 초기화';

  @override
  String get devToolsReviewRequest => '후기 창 바로 요청';

  @override
  String get devToolsReviewRequestFailed =>
      '후기 창을 띄우지 못했습니다. 스토어에서 설치한 앱에서만 뜰 수 있습니다';

  @override
  String get devToolsOnboardingSection => '처음 상태';

  @override
  String get devToolsOnboardingReplay => '온보딩 다시 보기';

  @override
  String get devToolsDone => '완료했습니다';

  @override
  String get devToolsBuildSection => '빌드';

  @override
  String get devToolsBuildFlavor => '빌드 종류';

  @override
  String get devToolsBuildVersion => '버전';

  @override
  String get devToolsAdUnit => '광고 단위';

  @override
  String get devToolsAdUnitTest => '테스트';

  @override
  String get devToolsAdUnitLive => '실제';

  @override
  String get devToolsWatchSection => '감시·동기화';

  @override
  String get devToolsGeofenceResync => '지오펜스 다시 등록';

  @override
  String get devToolsCloudSyncNow => '드라이브 지금 동기화';

  @override
  String devToolsCloudSyncResult(String outcome) {
    return '동기화 결과: $outcome';
  }

  @override
  String get devToolsCopyState => '상태 전체 복사';

  @override
  String get devToolsCopied => '복사했습니다';

  @override
  String get devToolsOpenDiagnostics => '진단 기록 열기';

  @override
  String devToolsFailed(String error) {
    return '실패했습니다: $error';
  }

  @override
  String get onboardingChecklistTitle => '도착하면 깨워 드리려면\n이것만 켜 주세요';

  @override
  String get onboardingChecklistSubtitle => '앱을 닫아 둬도 내릴 곳에서 진동으로 알려 드려요.';

  @override
  String get onboardingRowLocation => '위치';

  @override
  String get onboardingRowLocationWhy => '지도에서 내릴 곳을 고르고 지금 위치를 보여 줘요.';

  @override
  String get onboardingRowBackground => '위치 · 항상 허용';

  @override
  String get onboardingRowBackgroundWhy => '앱을 닫아 둬도 도착을 알아채려면 필요해요.';

  @override
  String get onboardingRowNotification => '알림';

  @override
  String get onboardingRowNotificationWhy => '도착하거나 떠날 때 알림을 띄워요.';

  @override
  String get onboardingRowBattery => '절전 중에도 제때 알림';

  @override
  String get onboardingRowBatteryWhy => '휴대폰이 배터리를 아낄 때도 알림이 늦지 않게 해요.';

  @override
  String get onboardingRowOverlay => '다른 앱을 쓰는 중에도';

  @override
  String get onboardingRowOverlayWhy => '영상을 보는 중에도 알림 화면을 띄워요.';

  @override
  String get onboardingRowFullScreen => '화면이 꺼져 있어도';

  @override
  String get onboardingRowFullScreenWhy => '잠금 화면을 덮는 알림으로 깨워요.';

  @override
  String get onboardingOptionalHeader => '더 확실하게 받기 · 선택';

  @override
  String get onboardingAllow => '허용';

  @override
  String get onboardingAllowed => '허용됨';

  @override
  String get onboardingOpenSettings => '설정 열기';

  @override
  String get onboardingTagSettings => '설정에서';

  @override
  String get onboardingNext => '다음';

  @override
  String get onboardingGuideLocation => '먼저 위치를 허용해 주세요. 내릴 곳을 지도에서 고를 때 써요.';

  @override
  String get onboardingGuideBackgroundAndroid =>
      '다음은 항상 허용이에요. 설정에서 ‘항상 허용’을 고르고 돌아오면 자동으로 확인해요.';

  @override
  String get onboardingGuideBackgroundIos =>
      '다음은 항상 허용이에요. 창이 뜨면 ‘항상 허용으로 변경’을 눌러 주세요.';

  @override
  String get onboardingGuideNotification => '다음은 알림이에요. 도착하면 알림을 띄울 때 써요.';

  @override
  String get onboardingGuideBlocked => '꺼진 권한이 있어요. ‘설정 열기’를 눌러 직접 켜 주세요.';

  @override
  String get onboardingGuideDone => '필수 권한을 모두 켰어요. ‘다음’을 눌러 주세요.';

  @override
  String get onboardingSceneLocation => '지도에서 내릴 곳을 찍어 두면';

  @override
  String get onboardingSceneBackground => '휴대폰을 주머니에 넣어 둬도 도착하면 진동해요';

  @override
  String get onboardingSceneNotification => '도착하면 이렇게 알려 드려요';

  @override
  String get onboardingReadyTitle => '준비됐어요';

  @override
  String get onboardingReadyBody => '이제 내릴 곳 하나만 정하면 도착할 때 진동으로 깨워 드려요.';

  @override
  String get onboardingReadyAddPlace => '첫 장소 정하기';

  @override
  String get onboardingReadyLater => '나중에 할게요';

  @override
  String get onboardingGuideBattery => '마지막으로 배터리 항목이에요. 창이 뜨면 ‘허용’을 눌러 주세요.';

  @override
  String get onboardingSceneBattery => '휴대폰이 쉬고 있어도 제때 깨워요';

  @override
  String get placeFormSoundToggle => '소리 내기';

  @override
  String get historyEmptyDetail => '장소에 도착하거나 떠나면 여기에 남아요';

  @override
  String get diagnosticsEmptyDetail => '앱을 다시 켜거나 감시가 시작되면 쌓여요';

  @override
  String get routineEmptyTitle => '아직 루틴이 없어요';

  @override
  String get commonRetry => '다시 시도';

  @override
  String get commonClearSearch => '검색어 지우기';

  @override
  String get placeFormRepeatTitle => '알림 횟수';

  @override
  String get placeFormRepeatAlways => '계속';

  @override
  String get placeFormRepeatOnce => '한 번만';

  @override
  String get placeRingsOnceInfo => '한 번만 알림';

  @override
  String get placeRungDoneInfo => '알림 완료 · 다시 켜기';

  @override
  String get settingsAccentTitle => '강조 색';

  @override
  String get accentSheetHint => '선택 표시에 쓰는 색이에요. 알림 화면은 항상 민트예요';

  @override
  String get accentMint => '민트';

  @override
  String get accentBlue => '파랑';

  @override
  String get accentPurple => '보라';

  @override
  String get accentPink => '분홍';

  @override
  String get accentOrange => '주황';

  @override
  String get proRowRingsOnce => '한 번만 울리기';

  @override
  String get proRowAccent => '강조 색';

  @override
  String get proValueDefaultAccent => '민트';

  @override
  String proValueColorCount(int count) {
    return '$count가지';
  }

  @override
  String get btDeviceQuestionTitle => '이 기기는 내 이어폰인가요?';

  @override
  String get btDeviceQuestionBody => '이어폰이면 알림음을 내고, 스피커면 진동만 울려요.';

  @override
  String get btDeviceEarphone => '이어폰이에요';

  @override
  String get btDeviceSpeaker => '스피커예요';

  @override
  String get btDeviceSilentUnknown => '이어폰인지 몰라 소리를 내지 않았어요';

  @override
  String get btDeviceSilentSpeaker => '스피커로 등록한 기기라 소리를 내지 않았어요';

  @override
  String get btDeviceRegister => '내 이어폰으로 등록';

  @override
  String get btDevicesTitle => '블루투스 소리 기기';

  @override
  String get btDevicesEmpty => '블루투스 기기를 연결하고 앱을 열면 여기에 나와요';

  @override
  String get btDeviceUnnamed => '이름 없는 기기';

  @override
  String snoozeButton(int minutes) {
    return '$minutes분 뒤 다시 깨우기';
  }

  @override
  String snoozeButtonLast(int minutes) {
    return '$minutes분 뒤 다시 깨우기 (마지막)';
  }

  @override
  String snoozeCountdown(String time) {
    return '$time 뒤 다시 깨워요';
  }

  @override
  String snoozeWaitingBody(int minutes) {
    return '$minutes분 뒤 다시 깨워요';
  }

  @override
  String get snoozeMissed => '다시 깨우기를 놓쳤어요';

  @override
  String get snoozeMayMiss => '앱이 꺼지면 알림이 한 번만 와서 놓칠 수 있어요';

  @override
  String get snoozeSettingTitle => '다시 깨우기 시간';

  @override
  String get snoozeSettingHint => '도착 알림에서 누르면 이 시간 뒤에 다시 깨워요';

  @override
  String snoozeMinutesOption(int minutes) {
    return '$minutes분';
  }

  @override
  String get snoozeFailed => '다시 깨우기를 예약하지 못했어요';

  @override
  String get snoozeDelivered => '다시 깨울 시간이에요';

  @override
  String get settingsShareAppTitle => '친구에게 알려주기';

  @override
  String get shareAppIntroduction => '내릴 곳에 다 오면 이어폰과 진동으로 알려 주는 앱이에요.';
}
