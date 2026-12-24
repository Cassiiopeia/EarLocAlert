part of 'settings_screen.dart';

/// 권한 한 줄 (이슈 #102)
///
/// 허용된 것도 **숨기지 않고 보여준다.** 무엇이 켜져 있고 무엇이 꺼져
/// 있는지가 한눈에 보여야 "알림이 왜 약한가"를 스스로 판단할 수 있다.
class _PermissionTile extends StatelessWidget {
  const _PermissionTile({required this.row});

  final SettingsPermissionRow row;

  @override
  Widget build(BuildContext context) {
    // 이미 허용된 권한도 열 수 있게 둔다. 사용자가 끄고 싶을 수 있다
    if (!row.granted) {
      return GroupedListRow.navigation(
        icon: AppRowIcons.stateMissing,
        title: row.title,
        subtitle: row.description,
        onTap: row.onTap,
      );
    }

    // 허용됨: 상태 점(민트) + 짧은 글
    return GroupedListRow.withTrailing(
      icon: AppRowIcons.stateOn,
      title: row.title,
      trailing: _StatusDotValue(label: context.l10n.settingsPermissionGranted),
      onTap: row.onTap,
    );
  }
}

/// 상태 점 + 짧은 글 + 화살표
class _StatusDotValue extends StatelessWidget {
  const _StatusDotValue({required this.label});

  final String label;

  // 점 지름
  static const double _dotDiameter = AppSpacing.xs;

  @override
  Widget build(BuildContext context) {
    final semantic = Theme.of(context).extension<AppSemanticColors>();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: _dotDiameter,
          height: _dotDiameter,
          decoration: BoxDecoration(
            color: semantic?.statusActive ?? context.appColors.accent,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(label, style: context.appTextStyles.caption),
        Icon(
          Icons.chevron_right_outlined,
          size: AppIconSize.inline,
          color: context.appColors.textSecondary,
        ),
      ],
    );
  }
}

/// 잠금 화면 알람 한 줄 (이슈 #235)
///
/// iOS 26 미만에서도 숨기지 않는다 — "왜 내 아이폰은 화면을 덮지 않나"의 답이
/// 여기 있어야 한다. 그때는 누를 것이 없으니 버튼을 달지 않는다.
class _LockScreenAlarmTile extends StatelessWidget {
  const _LockScreenAlarmTile({required this.alarm});

  final SettingsLockScreenAlarm alarm;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = Theme.of(context).extension<AppSemanticColors>();
    final onColor = semantic?.statusActive ?? context.appColors.textSecondary;

    final subtitle = switch (alarm.state) {
      LockScreenAlarmState.on => l10n.settingsLockAlarmOn,
      LockScreenAlarmState.notDetermined => l10n.settingsLockAlarmNotDetermined,
      LockScreenAlarmState.denied => l10n.settingsLockAlarmDenied,
      LockScreenAlarmState.needsNewerOs => l10n.settingsLockAlarmNeedsNewerOs,
    };
    final actionLabel = switch (alarm.state) {
      LockScreenAlarmState.notDetermined => l10n.settingsLockAlarmAllow,
      LockScreenAlarmState.denied => l10n.settingsLockAlarmOpenSettings,
      LockScreenAlarmState.on || LockScreenAlarmState.needsNewerOs => null,
    };
    final on = alarm.state == LockScreenAlarmState.on;

    return GroupedListRow.withTrailing(
      icon: on ? AppRowIcons.stateOn : AppRowIcons.lockScreenAlarm,
      iconColor: on ? onColor : null,
      title: l10n.settingsLockAlarmTitle,
      subtitle: subtitle,
      trailing: actionLabel == null || alarm.onAction == null
          ? null
          : TextButton(onPressed: alarm.onAction, child: Text(actionLabel)),
      onTap: actionLabel == null ? null : alarm.onAction,
    );
  }
}
