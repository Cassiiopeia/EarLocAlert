part of 'settings_screen.dart';

extension _SettingsRows on SettingsScreen {
  Future<void> _openLanguage(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final picked = await showLanguageSheet(
      context,
      current: language,
      deviceLanguageName: SettingsScreen._deviceLanguageName,
    );
    if (picked == null || picked == language) return;

    onLanguageChanged(picked);

    // **실수로 눌렀을 때 바로 되돌릴 수 있게 한다.** 문구는 화면이 아직 옛
    // 언어이므로 **바뀐 언어로** 직접 찾아 보여준다
    final strings = AppStrings.forLocale(
      resolveAppLocale(picked, PlatformDispatcher.instance.locales),
    );
    showSnackBarWithActionButton(
      messenger,
      message: strings.languageChanged,
      actionLabel: strings.languageUndo,
      onActionPressed: () => onLanguageChanged(language),
      duration: const Duration(seconds: 8),
    );
  }

  Future<void> _openTheme(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final picked = await showThemeModeSheet(context, current: themePreference);
    if (picked == null || picked == themePreference) return;

    onThemeChanged(picked);

    // 실수로 눌렀을 때 바로 되돌릴 수 있게 한다 — 언어 설정과 같은 방식
    showSnackBarWithActionButton(
      messenger,
      message: l10n.themeChanged,
      actionLabel: l10n.themeUndo,
      onActionPressed: () => onThemeChanged(themePreference),
      duration: const Duration(seconds: 8),
    );
  }

  Future<void> _openAccent(BuildContext context) async {
    final picked = await showAccentColorSheet(
      context,
      current: accentPreference,
    );
    if (picked == null || picked == accentPreference) return;
    final unlock = onUnlockAccent;
    if (unlock != null) return unlock();
    onAccentChanged(picked);
  }

  /// 장소 백업·동기화 네 줄 (내보내기, 불러오기, 자동 백업, 드라이브 동기화). 무료면 한 덩어리로 흐리게 잠금 (#294)
  List<Widget> _backupRowsLockedIfFree(BuildContext context) {
    final rows = [
      GroupedListRow.navigation(
        icon: AppRowIcons.exportPlaces,
        title: context.l10n.settingsBackupExportTitle,
        onTap: onExportPlaces,
      ),
      GroupedListRow.navigation(
        icon: AppRowIcons.importPlaces,
        title: context.l10n.settingsBackupImportTitle,
        onTap: onImportPlaces,
      ),
      GroupedListRow.navigation(
        icon: AppRowIcons.autoBackup,
        title: context.l10n.autoBackupTitle,
        subtitle: autoBackupSubtitle,
        onTap: onOpenAutoBackup,
      ),
      GroupedListRow.navigation(
        icon: AppRowIcons.cloudSync,
        title: context.l10n.cloudSyncTitle,
        subtitle: cloudSyncSubtitle,
        onTap: onOpenCloudSync,
      ),
    ];
    final onUnlock = onUnlockPro;
    if (!isPlaceBackupLocked || onUnlock == null) return rows;
    return [
      LockedContentBlur(
        caption: context.l10n.proLockedBackup,
        actionLabel: context.l10n.proUnlockAction,
        onUnlock: onUnlock,
        child: Column(children: rows),
      ),
    ];
  }
}
