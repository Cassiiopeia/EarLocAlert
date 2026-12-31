import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';

import '../../../core/ui/foundation/app_row_icons.dart';
import '../../../core/l10n/app_language.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/l10n/locale_resolver.dart';
import 'language_sheet.dart';
import 'accent_color_sheet.dart';
import 'theme_mode_sheet.dart';
import '../../../core/ui/components/grouped_list_row.dart';
import '../../../core/ui/feedback/app_feedback.dart';
import '../../../core/ui/components/grouped_list_section.dart';
import '../../../core/ui/components/locked_content_blur.dart';
import '../../../core/ui/foundation/app_accent_preference.dart';
import '../../../core/ui/foundation/app_theme_preference.dart';

import '../../../core/ui/foundation/app_color_palette.dart';
import '../../../core/ui/foundation/app_semantic_colors.dart';
import '../../../core/ui/foundation/app_spacing.dart';

part 'settings_tiles.dart';
part 'settings_sheet_openers.dart';
part 'settings_view.dart';

/// 설정 화면이 보여줄 권한 한 줄 (이슈 #102)
///
/// **왜 권한 타입을 그대로 받지 않나** — settings 는 permission feature 를
/// 직접 import 하지 않는다 (docs/02-ARCHITECTURE.md 규칙 1). app 계층이
/// 권한 상태를 읽어 이 형태로 옮겨 내려준다.
class SettingsPermissionRow {
  const SettingsPermissionRow({
    required this.title,
    required this.description,
    required this.granted,
    required this.onTap,
  });

  final String title;

  /// 없으면 무엇이 안 되는지. 권한 이름만으로는 아무도 켜지 않는다
  final String description;
  final bool granted;
  final VoidCallback onTap;
}

/// 잠금 화면 알람 상태 (이슈 #235)
enum LockScreenAlarmState {
  /// 허용됨 — 화면이 꺼져 있으면 잠금 화면 전체를 덮는다
  on,

  /// 아직 묻지 않았다 — 눌러서 허용을 묻는다
  notDetermined,

  /// 거부됐다 — OS 가 다시 묻지 않으므로 설정 앱으로 보낸다
  denied,

  /// iOS 26 미만 — 알림과 진동으로만 알린다는 안내만 보인다
  needsNewerOs,
}

/// 설정 화면이 보여줄 잠금 화면 알람 한 줄 (이슈 #235)
///
/// [SettingsPermissionRow] 와 같은 이유로 값으로 받는다 — AlarmKit 상태는
/// app 계층이 읽어 내려준다 (docs/02-ARCHITECTURE.md 규칙 1).
class SettingsLockScreenAlarm {
  const SettingsLockScreenAlarm({required this.state, this.onAction});

  final LockScreenAlarmState state;

  /// 허용 묻기 또는 설정 앱 열기. 할 일이 없는 상태면 null
  final VoidCallback? onAction;
}

/// 설정 화면 — 값과 동작은 app 계층이 내려준다 (docs/02-ARCHITECTURE.md 규칙 1)
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    required this.onOpenVolumeSettings,
    required this.onOpenBluetoothDevices,
    required this.onOpenVibrationSettings,
    required this.onOpenVibrationPatternSettings,
    required this.snoozeMinutes,
    required this.onOpenSnoozeSettings,
    required this.onOpenDiagnostics,
    required this.onReplayCoachMarks,
    required this.onOpenArrivalHistory,
    required this.onOpenRoutines,
    required this.onExportPlaces,
    required this.onImportPlaces,
    required this.autoBackupSubtitle,
    required this.onOpenAutoBackup,
    required this.cloudSyncSubtitle,
    required this.onOpenCloudSync,
    required this.onReportProblem,
    required this.language,
    required this.onLanguageChanged,
    required this.themePreference,
    required this.onThemeChanged,
    required this.accentPreference,
    required this.onAccentChanged,
    this.onUnlockAccent,
    required this.appVersion,
    this.onCheckUpdate,
    required this.onShareApp,
    required this.onOpenTerms,
    required this.onOpenPrivacy,
    this.onOpenAdPrivacy,
    this.permissions = const [],
    this.lockScreenAlarm,
    this.onOpenVibrationCheck,
    this.onOpenWatchGuide,
    this.planCard,
    this.isPlaceBackupLocked = false,
    this.onUnlockPro,
    super.key,
  });

  /// 맨 위 무료/프로 영역 (#294) — pro feature 위젯을 app 이 넣는다. 없으면 숨김
  final Widget? planCard;

  /// 무료라 장소 백업이 잠겼는가 (#294) — 흐리게 + 열기 버튼
  final bool isPlaceBackupLocked;

  /// 잠긴 기능을 눌렀을 때 — 프로 안내
  final VoidCallback? onUnlockPro;

  final VoidCallback onOpenVolumeSettings;

  /// 블루투스 소리 기기 (#516). 시트는 app 계층이 연다
  final VoidCallback onOpenBluetoothDevices;

  /// 진동 세기 (이슈 #103)
  final VoidCallback onOpenVibrationSettings;

  /// 기본 진동 패턴 (#311)
  final VoidCallback onOpenVibrationPatternSettings;

  /// 다시 깨우기 시간 (#562)
  final int snoozeMinutes;
  final VoidCallback? onOpenSnoozeSettings;
  final VoidCallback onOpenDiagnostics;

  /// 홈 코치마크 다시 보기 (#326)
  final VoidCallback onReplayCoachMarks;

  /// 도착 기록 화면 (#313)
  final VoidCallback onOpenArrivalHistory;

  /// 루틴 목록 (#315)
  final VoidCallback onOpenRoutines;

  /// 장소 내보내기·불러오기 (이슈 #256). 구현은 places feature 에 있어 app 계층이 잇는다
  final VoidCallback onExportPlaces;
  final VoidCallback onImportPlaces;

  /// 자동 백업 (#314): 상태 문구와 시트 열기 (places feature 시트를 app 이 잇는다)
  final String autoBackupSubtitle;
  final VoidCallback onOpenAutoBackup;

  /// 구글 드라이브 동기화 줄 (#330): 부제(꺼짐 / 계정 · 마지막)와 시트 열기
  final String cloudSyncSubtitle;
  final VoidCallback onOpenCloudSync;

  /// 문제 신고 메일 (이슈 #255). 시트는 diagnostics feature 에 있어 app 계층이 연결한다
  final VoidCallback onReportProblem;

  /// 지금 고른 앱 언어와 바꾸는 방법 (이슈 #163). app 계층이 값을 내려준다
  final AppLanguage language;
  final ValueChanged<AppLanguage> onLanguageChanged;

  /// 화면 모드 (이슈 #272). app 계층이 값을 내려주고, 고르면 바로 적용된다
  final AppThemePreference themePreference;
  final ValueChanged<AppThemePreference> onThemeChanged;

  /// 지금 보이는 강조 색 (#329). [onUnlockAccent] 가 있으면 잠겨 있어 민트 외는 프로 안내
  final AppAccentPreference accentPreference;
  final ValueChanged<AppAccentPreference> onAccentChanged;
  final VoidCallback? onUnlockAccent;

  /// 설치된 앱 버전과 업데이트 확인 (이슈 #179). app 계층이 값과 동작을 내려준다.
  /// 버전은 읽기 전에도 `-` 로 자리를 지킨다 — 줄이 깜빡이며 생기지 않게 한다
  final String appVersion;

  /// **null 이면 확인 버튼을 숨긴다** (이슈 #229). iOS 는 앱 내 업데이트가 없어
  /// 눌러도 아무 반응이 없었다 — 버전 글자만 남긴다
  final VoidCallback? onCheckUpdate;

  /// 친구에게 알려주기 (#564). 인자 = 누른 줄의 화면 위치 (iPad 공유 창 기준)
  final void Function(Rect origin) onShareApp;

  /// 이용약관·개인정보처리방침 (이슈 #188). 링크를 여는 일은 app 계층이 맡는다
  final VoidCallback onOpenTerms;
  final VoidCallback onOpenPrivacy;

  /// 광고 동의 선택을 다시 여는 방법. **해당 지역이 아니면 null** 이고 항목을 숨긴다
  final VoidCallback? onOpenAdPrivacy;

  /// 알림이 확실히 도달하는 데 필요한 권한들 (이슈 #102)
  final List<SettingsPermissionRow> permissions;

  /// 잠금 화면 알람 (이슈 #235). **null 이면 줄을 숨긴다** — Android 에는 없다
  final SettingsLockScreenAlarm? lockScreenAlarm;

  /// 알림이 안 울릴 때 진동 점검 시트 (이슈 #301) — iPhone 만, Android 는 null
  final VoidCallback? onOpenVibrationCheck;

  /// 워치로 알림 받는 방법 안내 (이슈 #270). 시트는 app 계층이 플랫폼에 맞춰 연다.
  /// **null 이면 줄을 숨긴다**
  final VoidCallback? onOpenWatchGuide;

  /// 기기 언어를 따를 때 지금 어느 언어로 보이는지
  static String get _deviceLanguageName {
    final device = resolveAppLocale(
      AppLanguage.system,
      PlatformDispatcher.instance.locales,
    );
    return AppLanguage.parse(device.languageCode).nativeName ?? 'English';
  }

  String _languageSubtitle(BuildContext context) =>
      language == AppLanguage.system
      ? context.l10n.languageFollowDeviceHint(_deviceLanguageName)
      : language.nativeName!;

  @override
  Widget build(BuildContext context) => _buildScreen(context);
}
