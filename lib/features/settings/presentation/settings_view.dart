part of 'settings_screen.dart';

extension _SettingsView on SettingsScreen {
  Widget _buildScreen(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.settingsTitle)),
      body: SafeArea(
        // iOS 설정 앱처럼 묶음마다 둥근 카드에 담는다 (이슈 #272)
        // 부제는 지금 값·상태만 둔다. 제목으로 뜻이 드러나는 줄에 설명을 달지 않음 (#396)
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.xs,
            AppSpacing.sm,
            AppSpacing.lg,
          ),
          children: [
            ?planCard,
            GroupedListSection(
              header: context.l10n.settingsSectionAlert,
              children: [
                GroupedListRow.navigation(
                  icon: AppRowIcons.arrivalHistory,
                  title: context.l10n.settingsHistoryTitle,
                  onTap: onOpenArrivalHistory,
                ),
                GroupedListRow.navigation(
                  icon: AppRowIcons.routine,
                  title: context.l10n.routineTitle,
                  onTap: onOpenRoutines,
                ),
                GroupedListRow.navigation(
                  icon: AppRowIcons.vibrationIntensity,
                  title: context.l10n.settingsVibrationTitle,
                  onTap: onOpenVibrationSettings,
                ),
                GroupedListRow.navigation(
                  icon: AppRowIcons.vibrationPattern,
                  title: context.l10n.settingsVibrationPatternTitle,
                  onTap: onOpenVibrationPatternSettings,
                ),
                // 다시 깨우기를 못 쓰는 기기는 줄 없음 (#562)
                if (onOpenSnoozeSettings != null)
                  GroupedListRow.navigation(
                    icon: AppRowIcons.snooze,
                    title: context.l10n.snoozeSettingTitle,
                    subtitle: context.l10n.snoozeMinutesOption(snoozeMinutes),
                    onTap: onOpenSnoozeSettings,
                  ),
                GroupedListRow.navigation(
                  icon: AppRowIcons.alertVolume,
                  title: context.l10n.settingsVolumeTitle,
                  onTap: onOpenVolumeSettings,
                ),
                GroupedListRow.navigation(
                  icon: AppRowIcons.bluetoothDevices,
                  title: context.l10n.btDevicesTitle,
                  onTap: onOpenBluetoothDevices,
                ),
                // 화면이 꺼진 채 도착했을 때 무엇이 보이는지를 정하는 항목이라 알림 묶음에 둔다
                if (lockScreenAlarm != null)
                  _LockScreenAlarmTile(alarm: lockScreenAlarm!),
                // 화면이 꺼진 채 진동이 오는지는 시험해야만 안다 — 막혔을 때 찾아올 자리
                if (onOpenVibrationCheck != null)
                  GroupedListRow.navigation(
                    icon: AppRowIcons.vibrationCheck,
                    title: context.l10n.settingsVibrationCheckTitle,
                    subtitle: context.l10n.settingsVibrationCheckSubtitle,
                    onTap: onOpenVibrationCheck!,
                  ),
                // 폰 알림이 워치로 가려면 워치 쪽 토글을 켜야 한다 — 사용자가 알 길이 없어 안내한다
                if (onOpenWatchGuide != null)
                  GroupedListRow.navigation(
                    icon: AppRowIcons.watch,
                    title: context.l10n.settingsWatchTitle,
                    onTap: onOpenWatchGuide!,
                  ),
              ],
            ),

            if (permissions.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              GroupedListSection(
                header: context.l10n.settingsSectionReach,
                children: [
                  for (final row in permissions) _PermissionTile(row: row),
                ],
              ),
            ],

            // 언어는 "문제 해결" 이 아니라 일반 설정이다 (이슈 #229). 자주 바꾸는 값이
            // 아니라 알림 묶음 뒤에 둔다 (#163). 지구본 아이콘을 달아 문구를 못
            // 읽는 언어가 되어도 알아볼 수 있게 하고, 바꾼 직후에는 되돌리기가 뜬다
            const SizedBox(height: AppSpacing.md),
            GroupedListSection(
              header: context.l10n.settingsSectionGeneral,
              children: [
                GroupedListRow.value(
                  icon: AppRowIcons.language,
                  title: context.l10n.settingsLanguageTitle,
                  valueText: _languageSubtitle(context),
                  onTap: () => _openLanguage(context),
                ),
                GroupedListRow.value(
                  icon: AppRowIcons.themeMode,
                  title: context.l10n.settingsThemeTitle,
                  valueText: themePreferenceLabel(
                    context.l10n,
                    themePreference,
                  ),
                  onTap: () => _openTheme(context),
                ),
                GroupedListRow.value(
                  icon: AppRowIcons.accentColor,
                  title: context.l10n.settingsAccentTitle,
                  valueText: accentPreferenceLabel(
                    context.l10n,
                    accentPreference,
                  ),
                  onTap: () => _openAccent(context),
                ),
                GroupedListRow.navigation(
                  icon: AppRowIcons.coachMark,
                  title: context.l10n.settingsCoachMarkTitle,
                  onTap: onReplayCoachMarks,
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.md),
            GroupedListSection(
              header: context.l10n.settingsSectionTroubleshoot,
              children: [
                GroupedListRow.navigation(
                  icon: AppRowIcons.diagnostics,
                  title: context.l10n.settingsDiagnosticsTitle,
                  onTap: onOpenDiagnostics,
                ),
                GroupedListRow.navigation(
                  icon: AppRowIcons.problemReport,
                  title: context.l10n.settingsReportTitle,
                  onTap: onReportProblem,
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.md),
            GroupedListSection(
              header: context.l10n.settingsSectionBackup,
              children: _backupRowsLockedIfFree(context),
            ),

            // 약관과 방침은 스토어 심사 항목이고, 사용자가 찾는 자리다 (이슈 #188)
            // 맨 끝의 버전 줄도 같은 묶음에 둔다 (이슈 #179)
            const SizedBox(height: AppSpacing.md),
            GroupedListSection(
              header: context.l10n.settingsSectionAbout,
              children: [
                Builder(
                  builder: (rowContext) => GroupedListRow.navigation(
                    icon: AppRowIcons.shareApp,
                    title: context.l10n.settingsShareAppTitle,
                    onTap: () => onShareApp(_screenRectOf(rowContext)),
                  ),
                ),
                GroupedListRow.navigation(
                  icon: AppRowIcons.terms,
                  title: context.l10n.settingsTermsTitle,
                  onTap: onOpenTerms,
                ),
                GroupedListRow.navigation(
                  icon: AppRowIcons.privacy,
                  title: context.l10n.settingsPrivacyTitle,
                  onTap: onOpenPrivacy,
                ),
                if (onOpenAdPrivacy != null)
                  GroupedListRow.navigation(
                    icon: AppRowIcons.adPrivacy,
                    title: context.l10n.settingsAdPrivacyTitle,
                    onTap: onOpenAdPrivacy!,
                  ),
                GroupedListRow.navigation(
                  icon: AppRowIcons.licenses,
                  title: context.l10n.settingsLicensesTitle,
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: context.l10n.appName,
                  ),
                ),
                // 맨 끝의 읽기 전용 줄 (이슈 #179). 눌러서 업데이트를 바로 확인한다
                // 다른 줄과 같은 아이콘색·글자 스타일을 쓴다 — 이 줄만 밝게 튀었다
                GroupedListRow.withTrailing(
                  icon: AppRowIcons.appVersion,
                  title: context.l10n.settingsVersionTitle,
                  subtitle: appVersion,
                  keepSubtitleWordsTogether: false,
                  trailing: onCheckUpdate == null
                      ? null
                      : TextButton(
                          onPressed: onCheckUpdate,
                          child: Text(context.l10n.settingsVersionCheck),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Rect _screenRectOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is RenderBox && box.hasSize) {
      return box.localToGlobal(Offset.zero) & box.size;
    }
    // 위치를 못 구해도 0 크기가 아닌 값 (iPad·iOS 26 은 기준이 없으면 예외)
    return MediaQuery.sizeOf(context).center(Offset.zero) & const Size(1, 1);
  }
}
