part of '../router.dart';

// 설정 화면의 권한 줄 조립과 신뢰도 재권유

/// 설정 화면에 내려줄 권한 목록 (이슈 #102).
///
/// **알림이 도달하는 데 관여하는 것만 넣는다.** 위치 권한은 감시 자체의
/// 전제라 홈 상태 알약이 담당하고, 여기 섞으면 "알림이 왜 약한가"라는
/// 질문의 답이 흐려진다.
///
/// 설명은 권한 이름이 아니라 **없으면 무엇이 안 되는지**를 쓴다. "다른 앱
/// 위에 표시"라고만 적힌 항목을 사용자가 켤 이유가 없다.
List<SettingsPermissionRow> _permissionRows(
  WidgetRef ref,
  PermissionSnapshot? snapshot,
  AppLocalizations l10n,
) {
  if (snapshot == null) return const [];

  // iOS 에는 배터리 최적화도 오버레이도 없다 — 항상 허용으로 보고되므로
  // 목록에 넣으면 켤 수 없는 항목만 늘어선다
  if (!Platform.isAndroid) return const [];

  void request(PermissionKind kind) {
    unawaited(ref.read(permissionControllerProvider.notifier).requestOne(kind));
  }

  return [
    SettingsPermissionRow(
      title: l10n.settingsPermNotifyTitle,
      description: l10n.settingsPermNotifyDesc,
      granted: snapshot.canNotify,
      onTap: () => request(PermissionKind.notification),
    ),
    SettingsPermissionRow(
      title: l10n.settingsPermBatteryTitle,
      description: l10n.settingsPermBatteryDesc,
      granted: snapshot.survivesDoze,
      onTap: () => request(PermissionKind.batteryOptimization),
    ),
    SettingsPermissionRow(
      title: l10n.settingsPermOverlayTitle,
      description: l10n.settingsPermOverlayDesc,
      granted: snapshot.canCoverScreen,
      onTap: () => request(PermissionKind.overlay),
    ),
    SettingsPermissionRow(
      title: l10n.settingsPermFullScreenTitle,
      description: l10n.settingsPermFullScreenDesc,
      granted: snapshot.canWakeScreen,
      onTap: () => request(PermissionKind.fullScreenIntent),
    ),
  ];
}

/// iOS 에서 앱이 읽을 수 있는 알림 설정 줄 (이슈 #237).
///
/// Android 의 권한 줄과 같은 자리·모양이다. 읽지 못했으면 줄을 숨긴다 — 모르는 값을
/// "꺼짐"으로 그리지 않는다. 고치는 곳은 둘 다 설정 앱의 이 앱 알림 페이지다.
List<SettingsPermissionRow> _iosNotificationRows(
  WidgetRef ref,
  IosNotificationSettings? settings,
  AppLocalizations l10n,
) {
  if (settings == null ||
      settings.authorization == IosNotificationAuthorization.unknown) {
    return const [];
  }
  void openSettings() {
    Diagnostics.log('permission', 'ios notification settings open tapped');
    unawaited(ref.read(permissionControllerProvider.notifier).openSettings());
  }

  return [
    SettingsPermissionRow(
      title: l10n.settingsPermNotifyTitle,
      description: l10n.settingsPermNotifyDesc,
      granted: !settings.isBlocked,
      onTap: openSettings,
    ),
    // 기기에 없는 항목이면 줄을 만들지 않는다
    if (settings.lockScreen != IosNotificationSetting.notSupported &&
        settings.lockScreen != IosNotificationSetting.unknown)
      SettingsPermissionRow(
        title: l10n.settingsLockScreenNotifyTitle,
        description: l10n.settingsLockScreenNotifyDesc,
        granted: settings.lockScreen == IosNotificationSetting.enabled,
        onTap: openSettings,
      ),
    // 집중 모드를 뚫는 항목 (#575)
    if (settings.timeSensitive != IosNotificationSetting.notSupported &&
        settings.timeSensitive != IosNotificationSetting.unknown)
      SettingsPermissionRow(
        title: l10n.settingsTimeSensitiveTitle,
        description: l10n.settingsTimeSensitiveDesc,
        granted: settings.timeSensitive == IosNotificationSetting.enabled,
        onTap: openSettings,
      ),
  ];
}

/// 홈 경고 항목에 위치 권한이 있는가
bool _hasLocationGap(List<ReliabilityGap> gaps) =>
    gaps.any((gap) => gap.isLocation);

/// 이 앱의 시스템 설정 화면
void _openSystemSettings(WidgetRef ref) =>
    unawaited(ref.read(permissionControllerProvider.notifier).openSettings());

/// iOS 홈 경고를 눌렀을 때 (이슈 #237, #301).
///
/// 알림 허용·잠금 화면·진동 중 하나라도 있으면 진동 점검 시트 — 앞의 둘은 시트가 읽고
/// 이 앱 알림 설정으로 바로 보낸다. 잠금 화면 알람만 남았으면 이 앱 설정 페이지.
void _fixIosReliability(
  BuildContext context,
  WidgetRef ref,
  List<ReliabilityGap> gaps,
) {
  // 위치 권한이 빠졌으면 설정 앱이 먼저 (#516)
  final needsVibrationCheck =
      !gaps.any((gap) => gap.isLocation) &&
      gaps.any(
        (gap) =>
            gap == ReliabilityGap.vibration ||
            gap == ReliabilityGap.notifications ||
            gap == ReliabilityGap.lockScreen,
      );
  Diagnostics.log(
    'home',
    'ios weak banner tapped gaps=[${gaps.map((gap) => gap.name).join(",")}] '
        'target=${needsVibrationCheck ? "vibration_check" : "system_settings"}',
  );
  if (needsVibrationCheck) {
    _runVibrationCheck(context, trigger: 'home_banner');
  } else if (gaps.any((gap) => gap.fixedInSystemSettings)) {
    unawaited(
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(permissionControllerProvider.notifier).openSettings(),
    );
  }
}

/// 신뢰성 권한(#74)을 다시 권하고 온보딩으로 보낸다.
///
/// 기록 삭제가 실패해도 화면은 이동한다 — 그 경우 온보딩이 곧장 완료
/// 화면으로 넘어가지만, 사용자를 홈에 묶어두는 것보다는 낫다.
Future<void> _reofferReliability(BuildContext context, WidgetRef ref) async {
  try {
    await ref.read(reliabilityPromptProvider.notifier).reset();
  } on Object catch (error) {
    // 아래 이동은 그대로 진행한다
    Diagnostics.log('reliability', 'prompt reset failed error=$error');
  }
  if (context.mounted) context.go(AppRoutes.onboarding);
}
