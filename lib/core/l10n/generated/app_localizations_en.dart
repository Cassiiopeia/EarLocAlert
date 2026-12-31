// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'EarLocAlert';

  @override
  String get settingsLanguageTitle => 'Language';

  @override
  String get languageSheetHint => 'Applies immediately';

  @override
  String get languageFollowDevice => 'Use device language';

  @override
  String languageFollowDeviceHint(String language) {
    return 'Currently $language';
  }

  @override
  String get languageChanged => 'Language changed';

  @override
  String get languageUndo => 'Undo';

  @override
  String get permissionLocalOnlyFootnote =>
      'Your location stays on this device and is never sent anywhere.';

  @override
  String get onboardingErrorTitle => 'Could not check permission status';

  @override
  String get onboardingErrorHint => 'Please try again in a moment.';

  @override
  String get onboardingRetry => 'Try again';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionAlert => 'Alerts';

  @override
  String get settingsVibrationTitle => 'Vibration strength';

  @override
  String get settingsVolumeTitle => 'Alert sound volume';

  @override
  String get settingsSectionReach => 'Permissions for reliable alerts';

  @override
  String get settingsSectionGeneral => 'General';

  @override
  String get settingsSectionTroubleshoot => 'Troubleshooting';

  @override
  String get settingsDiagnosticsTitle => 'Activity log';

  @override
  String get settingsPermissionGranted => 'Allowed';

  @override
  String get settingsPermNotifyTitle => 'Show notifications';

  @override
  String get settingsPermNotifyDesc =>
      'Without it, no alert appears when you arrive';

  @override
  String get settingsPermBatteryTitle => 'Unrestricted battery use';

  @override
  String get settingsPermBatteryDesc =>
      'Without it, alerts may be late or missed in power saving';

  @override
  String get settingsPermOverlayTitle => 'Display over other apps';

  @override
  String get settingsPermOverlayDesc =>
      'Without it, the alert screen will not appear while you use another app';

  @override
  String get settingsPermFullScreenTitle => 'Full-screen notifications';

  @override
  String get settingsPermFullScreenDesc =>
      'Without it, the alert screen will not appear while the screen is off';

  @override
  String get diagnosticsTitle => 'Activity log';

  @override
  String get diagnosticsRefresh => 'Refresh';

  @override
  String get diagnosticsClear => 'Clear';

  @override
  String get diagnosticsCancel => 'Cancel';

  @override
  String get diagnosticsExport => 'Export';

  @override
  String get diagnosticsExportSubject => 'EarLocAlert activity log';

  @override
  String get diagnosticsCopied => 'Copied to clipboard';

  @override
  String get diagnosticsClearTitle => 'Clear the log?';

  @override
  String get diagnosticsClearBody => 'A cleared log cannot be restored.';

  @override
  String diagnosticsHeader(int lineCount, String size, String maxSize) {
    return '$lineCount entries · $size / max $maxSize\nStored only on this device and never sent. When full, the oldest entries are deleted first.';
  }

  @override
  String get diagnosticsReadFailed => 'Could not read the log.';

  @override
  String get diagnosticsEmpty => 'No log entries yet';

  @override
  String get diagnosticsCopyAll => 'Copy all';

  @override
  String get diagnosticsAppState => 'App state';

  @override
  String get diagnosticsAppStateHint =>
      'Permissions, places, settings and device state. Included when you export.';

  @override
  String get diagnosticsSearchHint => 'Search tag, place or text';

  @override
  String diagnosticsProblemsOnly(int count) {
    return 'Problems $count';
  }

  @override
  String get diagnosticsAllSources => 'All';

  @override
  String get diagnosticsSourceApp => 'App';

  @override
  String get diagnosticsSourceBackground => 'Background';

  @override
  String get diagnosticsSourceNative => 'Native';

  @override
  String get diagnosticsSourceIos => 'iOS';

  @override
  String diagnosticsShownCount(int shown) {
    return 'Showing $shown';
  }

  @override
  String diagnosticsPeriod(String from, String to) {
    return 'From $from to $to';
  }

  @override
  String get diagnosticsNoMatch => 'No entries match.';

  @override
  String get routeDeletedSound => 'Deleted sound (plays the default)';

  @override
  String get notificationChannelName => 'Arrival and departure alerts';

  @override
  String get notificationChannelDescription =>
      'Alerts you when you arrive at or leave a saved place';

  @override
  String get notificationArrived => 'You\'ve arrived';

  @override
  String get notificationLeft => 'You\'ve left';

  @override
  String get alertScreenLeft => 'You\'ve left';

  @override
  String get alertScreenArrived => 'You\'ve arrived';

  @override
  String alertScreenTimeAm(String hour, String minute) {
    return '$hour:$minute AM';
  }

  @override
  String alertScreenTimePm(String hour, String minute) {
    return '$hour:$minute PM';
  }

  @override
  String get alertScreenRouteHeadphones => 'Alerting via earphones';

  @override
  String get alertScreenRouteSoundFailed =>
      'Couldn\'t play sound, alerting by vibration';

  @override
  String get alertScreenRouteVibrationOnly => 'Alerting by vibration only';

  @override
  String get alertScreenDismiss => 'Dismiss';

  @override
  String get alertAlarmOpenApp => 'Open app';

  @override
  String alertScreenRadius(int meters) {
    return 'Radius $meters m';
  }

  @override
  String get alertNotificationChannelName => 'Active alert';

  @override
  String get alertNotificationChannelDescription =>
      'A notification that brings you back to the alert screen';

  @override
  String get alertDismissedTitle => 'Alert dismissed';

  @override
  String get volumeTitle => 'Alert sound volume';

  @override
  String get volumeDescription =>
      'If the system volume is lower than this when an alert rings, it is raised to this level and restored when you dismiss it.';

  @override
  String get volumePreviewStop => 'Stop preview';

  @override
  String get volumePreviewNoHeadphones =>
      'Earphones aren\'t connected, so you can\'t preview.';

  @override
  String get volumePreviewFailed => 'Playback failed.';

  @override
  String get vibrationTitle => 'Vibration strength';

  @override
  String get vibrationDescription =>
      'Without earphones, alerts use vibration only. Pick a strength to feel it once.';

  @override
  String get vibrationWeak => 'Light';

  @override
  String get vibrationNormal => 'Medium';

  @override
  String get vibrationStrong => 'Strong';

  @override
  String get vibrationWeakHint => 'Too quiet for others nearby to hear';

  @override
  String get vibrationNormalHint => 'Default';

  @override
  String get vibrationStrongHint => 'Felt even in a pocket or bag';

  @override
  String get soundPreview => 'Preview';

  @override
  String get soundCancel => 'Cancel';

  @override
  String get soundDelete => 'Delete';

  @override
  String get soundDone => 'Done';

  @override
  String get soundPickerTitle => 'Alert sound';

  @override
  String get soundPickerPresetHeader => 'Built-in sounds';

  @override
  String soundPickerCustomHeader(int count, int max) {
    return 'My sounds  $count/$max';
  }

  @override
  String get soundPickerCustomEmpty =>
      'You can add audio files from your device.';

  @override
  String get soundPickerAdd => 'Add sound';

  @override
  String get soundPickerChecking => 'Checking…';

  @override
  String get soundPickerHeadphoneNotice =>
      'Connect earphones to listen. Alert sounds only play when earphones are connected.';

  @override
  String get soundPreviewFailed => 'This sound can\'t be played';

  @override
  String get soundSaveFailed =>
      'Couldn\'t save the sound. Please try again in a moment.';

  @override
  String get soundDeleteTitle => 'Delete this sound?';

  @override
  String soundDeleteBody(String name) {
    return '$name\n\nPlaces using this sound will alert with the default sound.';
  }

  @override
  String soundDurationMinutesSeconds(int minutes, int seconds) {
    return '$minutes min $seconds s';
  }

  @override
  String soundImportLimitReached(int max) {
    return 'You can add up to $max sounds. Delete ones you don\'t use and try again.';
  }

  @override
  String soundImportNoExtension(String allowed) {
    return 'This file has no extension. Only $allowed formats are supported.';
  }

  @override
  String soundImportUnsupported(String extension, String allowed) {
    return 'The $extension format isn\'t supported. Only $allowed are supported.';
  }

  @override
  String soundImportTooLarge(String size, String max) {
    return 'The file is too large ($size / max $max).';
  }

  @override
  String soundImportTooLong(String duration, String max) {
    return 'This file is too long ($duration / max $max). Alert sounds repeat, so a short one is fine.';
  }

  @override
  String get soundImportNotPlayable =>
      'This file can\'t be played. Please choose another one.';

  @override
  String get soundPresetDefault => 'Default';

  @override
  String get soundPresetBell => 'Bell';

  @override
  String get soundPresetElectronic => 'Electronic';

  @override
  String get soundPresetSiren => 'Siren';

  @override
  String get soundPresetChime => 'Chime';

  @override
  String get placeSearchUnnamed => 'Unnamed place';

  @override
  String get placePickerTitle => 'Pick on map';

  @override
  String get placeMyLocation => 'My location';

  @override
  String get placeSearchHint => 'Search places or addresses';

  @override
  String get placeSearchUnavailable =>
      'Search is unavailable. move the map to set the location';

  @override
  String get placePickerPinHint => 'Move the map to place the pin';

  @override
  String get placePickerConfirm => 'Use this location';

  @override
  String get placeDirectionEnter => 'Arrival alert';

  @override
  String get placeDirectionExit => 'Departure alert';

  @override
  String get placeDirectionBoth => 'Arrival & departure';

  @override
  String placeRadiusInfo(String direction, int meters) {
    return '$direction · Radius $meters m';
  }

  @override
  String placeDeleted(String name) {
    return '\'$name\' deleted';
  }

  @override
  String get placeUndo => 'Undo';

  @override
  String get placeSwipeDeleteLabel => 'Delete';

  @override
  String get placeFormDelete => 'Delete this place';

  @override
  String get placeFormDeleteTitle => 'Delete this place?';

  @override
  String placeFormDeleteBody(String name) {
    return '\'$name\' will be removed from your list. You can undo right after deleting.';
  }

  @override
  String get placeDeleteCancel => 'Cancel';

  @override
  String get placeFormLeaveTitle => 'Leave without saving?';

  @override
  String get placeFormLeaveBody => 'Your changes will be lost.';

  @override
  String get placeFormKeepEditing => 'Keep editing';

  @override
  String get placeFormLeave => 'Leave';

  @override
  String get placeFormTitleNew => 'Add place';

  @override
  String get placeFormTitleEdit => 'Edit place';

  @override
  String get placeFormNameLabel => 'Name';

  @override
  String get placeFormNameHint => 'e.g. My stop, meeting spot';

  @override
  String get placeFormLocationLabel => 'Location';

  @override
  String get placeFormPickOnMap => 'Pick on map';

  @override
  String get placeFormRepickOnMap => 'Pick again on map';

  @override
  String get placeFormNoLocation => 'No location picked yet';

  @override
  String placeFormCoordinates(String value) {
    return 'Coordinates  $value';
  }

  @override
  String get placeFormCoordinatesManual => 'Enter coordinates';

  @override
  String get placeFormLatitude => 'Latitude';

  @override
  String get placeFormLongitude => 'Longitude';

  @override
  String get placeFormRadiusLabel => 'Alert radius';

  @override
  String placeFormRadiusValue(int meters) {
    return '$meters m';
  }

  @override
  String get placeFormTimingLabel => 'Alert timing';

  @override
  String get placeFormTimingEnter => 'Arrival';

  @override
  String get placeFormTimingExit => 'Departure';

  @override
  String get placeFormTimingBoth => 'Both';

  @override
  String get placeFormSoundTitle => 'Earphone sound';

  @override
  String get placeFormSoundDescription =>
      'Plays only when earphones are connected. Never through the speaker';

  @override
  String get placeFormSoundLabel => 'Alert sound';

  @override
  String get placeFormCustomSound => 'My sound';

  @override
  String get placeFormSubmitNew => 'Add';

  @override
  String get placeFormSubmitSave => 'Save';

  @override
  String get placeErrorEmptyName => 'Enter a name';

  @override
  String placeErrorRadius(int min, int max) {
    return 'Radius must be between $min m and $max m';
  }

  @override
  String get placeErrorCoordinates => 'The location coordinates are not valid';

  @override
  String placeErrorLimit(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$max places',
      one: '1 place',
    );
    return 'You can add up to $_temp0';
  }

  @override
  String get placeErrorEmptyWindow =>
      'The start and end times are the same. To alert all day, remove the hours';

  @override
  String get placeErrorNoDays => 'Pick at least one day';

  @override
  String get placeEmptyTitle => 'Add your first place';

  @override
  String get placeEmptyAction => 'Add place';

  @override
  String get placeHomeLocationUnavailable =>
      'Can\'t get your current location. Check the location permission';

  @override
  String get placeLocationSlow =>
      'Finding your location is taking a while. Try again in a moment';

  @override
  String get placeHomeStatusWatching => 'Monitoring';

  @override
  String get placeHomeStatusOff => 'Monitoring off';

  @override
  String get placeHomeStatusChecking => 'Checking';

  @override
  String get placeHomeStatusIdle => 'Standby';

  @override
  String get placeHomeAudioHeadphones => 'Earphones';

  @override
  String get placeHomeAudioVibrationOnly => 'Vibration only';

  @override
  String get placeHomeWeakTitle => 'Alerts may not ring';

  @override
  String get placeHomeWeakChip => 'Weak alerts';

  @override
  String get decisionFailureTitle => 'Alerts aren\'t working';

  @override
  String get decisionFailureChip => 'Not working';

  @override
  String get decisionFailureNotificationBody =>
      'Arrival alerts aren\'t working right now. Tap to turn them back on';

  @override
  String get decisionFailureRestartButton => 'Turn back on';

  @override
  String get decisionFailureReportButton => 'Report a problem';

  @override
  String get decisionFailureRestartDone => 'Turned back on';

  @override
  String get decisionFailureRestartFailed => 'Couldn\'t turn back on';

  @override
  String get placeHomeWeakFixButton => 'Turn on';

  @override
  String get placeHomeWeakPowerSaving =>
      'Alerts get weaker in power saving or while using other apps';

  @override
  String placeHomeWeakMissing(String items) {
    return 'Turned off: $items · tap to turn on';
  }

  @override
  String get placeHomeAddPlace => 'Add place';

  @override
  String get placeHomeLoadFailed => 'Couldn\'t load places';

  @override
  String get placeHomeSettings => 'Settings';

  @override
  String get placeHomeSheetExpand => 'Expand place list';

  @override
  String get placeHomeSheetCollapse => 'Collapse place list';

  @override
  String get scheduleTitle => 'Alert schedule';

  @override
  String get scheduleAlways => 'Always alert';

  @override
  String get scheduleAlwaysHint =>
      'Alerts at any time. Add a time range to limit them';

  @override
  String get scheduleAdd => 'Add time range';

  @override
  String get scheduleRemove => 'Delete this time range';

  @override
  String get scheduleSheetAddTitle => 'Add hours';

  @override
  String get scheduleSheetEditTitle => 'Edit hours';

  @override
  String get scheduleDaysLabel => 'Days';

  @override
  String get scheduleEveryday => 'Every day';

  @override
  String get scheduleWeekdays => 'Weekdays';

  @override
  String get scheduleWeekends => 'Weekends';

  @override
  String get scheduleDayMon => 'Mon';

  @override
  String get scheduleDayTue => 'Tue';

  @override
  String get scheduleDayWed => 'Wed';

  @override
  String get scheduleDayThu => 'Thu';

  @override
  String get scheduleDayFri => 'Fri';

  @override
  String get scheduleDaySat => 'Sat';

  @override
  String get scheduleDaySun => 'Sun';

  @override
  String get scheduleStart => 'Start';

  @override
  String get scheduleEnd => 'End';

  @override
  String scheduleCrossesMidnight(String window) {
    return 'The end is earlier than the start, so this runs past midnight ($window)';
  }

  @override
  String get scheduleSameStartEnd =>
      'Start and end are the same. To alert all day, don\'t add a time range.';

  @override
  String get scheduleSave => 'Save';

  @override
  String get scheduleAddButton => 'Add';

  @override
  String get settingsWatchTitle => 'Get alerts on your watch';

  @override
  String get watchGuideIntro =>
      'If you wear a smartwatch, you can get alerts on it too. Turn on one setting on the watch side.';

  @override
  String get watchGuideAndroidStep1 =>
      'On your phone, open your watch app, such as Galaxy Wearable';

  @override
  String get watchGuideAndroidStep2 =>
      'Go to Watch settings → Notifications → App notifications';

  @override
  String watchGuideAndroidStep3(String appName) {
    return 'Turn on \"$appName\" in the list';
  }

  @override
  String get watchGuideIosStep1 => 'On your iPhone, open the Watch app';

  @override
  String get watchGuideIosStep2 => 'Go to Notifications';

  @override
  String watchGuideIosStep3(String appName) {
    return 'Turn on \"$appName\" if it appears. Alerts reach the watch while the iPhone is locked';
  }

  @override
  String get watchGuideNote =>
      'How the watch buzzes can vary with your watch settings.';

  @override
  String get watchGuideConfirm => 'Got it';

  @override
  String get settingsThemeTitle => 'Appearance';

  @override
  String get themeSystem => 'Match device';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeSheetHint =>
      'The alert screen always stays dark so it never glares.';

  @override
  String get themeChanged => 'Appearance changed';

  @override
  String get themeUndo => 'Undo';

  @override
  String get placeFormSaveFailed =>
      'Couldn\'t save. Please try again in a moment.';

  @override
  String get scheduleCancel => 'Cancel';

  @override
  String scheduleWindow(String days, String start, String end) {
    return '$days $start ~ $end';
  }

  @override
  String scheduleWindowNextDay(String days, String start, String end) {
    return '$days $start ~ $end (next day)';
  }

  @override
  String scheduleTimeRange(String start, String end) {
    return '$start ~ $end';
  }

  @override
  String scheduleTimeRangeNextDay(String start, String end) {
    return '$start ~ $end (next day)';
  }

  @override
  String scheduleMore(String first, int count) {
    return '$first +$count more';
  }

  @override
  String get appUpdateReady => 'A new version is ready';

  @override
  String get appUpdateRestart => 'Restart';

  @override
  String get settingsVersionTitle => 'App version';

  @override
  String get settingsVersionCheck => 'Check for updates';

  @override
  String get appUpdateNone => 'No update is available right now';

  @override
  String get settingsSectionAbout => 'About';

  @override
  String get settingsTermsTitle => 'Terms of Service';

  @override
  String get settingsPrivacyTitle => 'Privacy Policy';

  @override
  String get settingsLicensesTitle => 'Open-source licenses';

  @override
  String get settingsAdPrivacyTitle => 'Ad privacy settings';

  @override
  String get settingsOpenLinkFailed =>
      'Couldn\'t open the link. Please check that a browser is installed.';

  @override
  String get settingsLockAlarmTitle => 'Lock screen alarm';

  @override
  String get settingsLockAlarmOn =>
      'When the screen is off, the alarm covers the whole lock screen';

  @override
  String get settingsLockAlarmNotDetermined =>
      'Allow it to cover the whole lock screen with an alarm when the screen is off';

  @override
  String get settingsLockAlarmDenied =>
      'Off. Allow alarms in Settings to cover the whole lock screen when you arrive';

  @override
  String get settingsLockAlarmNeedsNewerOs =>
      'A full-screen alarm needs iOS 26 or later. For now, you will be alerted with a notification and vibration.';

  @override
  String get settingsLockAlarmAllow => 'Allow';

  @override
  String get settingsLockAlarmOpenSettings => 'Open Settings';

  @override
  String get settingsVibrationTestTitle => 'Vibration test';

  @override
  String get vibrationCheckTitle =>
      'Let\'s check you feel\nalerts with the screen off';

  @override
  String get vibrationCheckDescription =>
      'Without earphones, vibration is your only alert. Your iPhone settings may be blocking it.';

  @override
  String get vibrationCheckItemNotifications => 'Allow Notifications';

  @override
  String get vibrationCheckItemLockScreen => 'Show on Lock Screen';

  @override
  String get vibrationCheckItemSound => 'Notification Sounds';

  @override
  String get vibrationCheckItemHaptics => 'Haptics · Vibration';

  @override
  String get vibrationCheckStatusOn => 'On';

  @override
  String get vibrationCheckStatusOff => 'Off';

  @override
  String get vibrationCheckStatusByTest => 'Checked by test';

  @override
  String get vibrationCheckBlockedHint =>
      'Turn on the items that are off first. If notification sounds are off, vibration goes too. The sound itself is silent.';

  @override
  String get vibrationCheckOpenNotificationSettings =>
      'Open notification settings';

  @override
  String get vibrationCheckSendTest => 'Send test alert';

  @override
  String get vibrationCheckLater => 'Later';

  @override
  String get vibrationCheckScheduleFailed =>
      'Couldn\'t send the test alert. Please tap again.';

  @override
  String get vibrationCheckNotificationTitle => 'Vibration check';

  @override
  String get vibrationCheckNotificationBody =>
      'Did it vibrate? Come back to the app and tell us';

  @override
  String get vibrationCheckWaitingTitle => 'Lock your screen now';

  @override
  String vibrationCheckWaitingBody(int seconds) {
    return 'In $seconds seconds, an alert just like an arrival alert will come. Feel for the vibration.';
  }

  @override
  String get vibrationCheckCancel => 'Cancel';

  @override
  String get vibrationCheckNotLockedTitle => 'The screen wasn\'t locked';

  @override
  String get vibrationCheckNotLockedBody =>
      'With the app open, the test doesn\'t match a real arrival. Lock the screen right after tapping the button.';

  @override
  String get vibrationCheckTryAgain => 'Test again';

  @override
  String get vibrationCheckAskTitle =>
      'Did you feel a vibration\nwhen the alert came?';

  @override
  String get vibrationCheckAskBody =>
      'No sound is expected. Just check for the buzz.';

  @override
  String get vibrationCheckAnswerFelt => 'I felt it';

  @override
  String get vibrationCheckAnswerNotFelt => 'I didn\'t';

  @override
  String get vibrationCheckAnswerNoNotification => 'No alert came';

  @override
  String get vibrationCheckGuideHapticsEyebrow => 'Most common cause';

  @override
  String get vibrationCheckGuideHapticsTitle =>
      'Set Haptics to \'Always Play\'';

  @override
  String get vibrationCheckGuideAccessibilityEyebrow =>
      'Device-wide vibration switch';

  @override
  String get vibrationCheckGuideAccessibilityTitle => 'Turn on Vibration';

  @override
  String get vibrationCheckGuideAccessibilityHint =>
      'If this switch is off, all call and notification vibrations are blocked.';

  @override
  String get vibrationCheckGuideFocusEyebrow => 'Last check';

  @override
  String get vibrationCheckGuideFocusTitle => 'Allow this app in Focus';

  @override
  String get vibrationCheckGuideFocusHint =>
      'Turning on Time Sensitive Notifications works too. Skip this if you don\'t use a Focus.';

  @override
  String get vibrationCheckGuideOpenSettingsHint =>
      '\'Open Settings\' opens this app\'s page. Use the back button at the top left to reach the main Settings screen.';

  @override
  String get vibrationCheckOpenSettings => 'Open Settings';

  @override
  String get vibrationCheckGuideChanged => 'Done';

  @override
  String get vibrationCheckGuideStillNot => 'Still not working';

  @override
  String get vibrationCheckSuccessTitle => 'All set';

  @override
  String get vibrationCheckSuccessBody =>
      'Even without earphones, you\'ll feel\na vibration when you arrive, screen off.';

  @override
  String get vibrationCheckDone => 'OK';

  @override
  String get vibrationCheckStillTitle => 'Do other apps\' alerts vibrate?';

  @override
  String get vibrationCheckStillBody =>
      'If messages don\'t vibrate either, it\'s a device setting. Check that the ringtone\'s haptic pattern isn\'t set to \'None\'.';

  @override
  String get vibrationCheckClose => 'Close';

  @override
  String get iosSettingsRoot => 'Settings';

  @override
  String get iosSettingsSoundsAndHaptics => 'Sounds & Haptics';

  @override
  String get iosSettingsHaptics => 'Haptics';

  @override
  String get iosSettingsHapticsAlways => 'Always Play';

  @override
  String get iosSettingsHapticsSilentOnly => 'Play in Silent Mode';

  @override
  String get iosSettingsHapticsNotInSilent => 'Don\'t Play in Silent Mode';

  @override
  String get iosSettingsHapticsNever => 'Never Play';

  @override
  String get iosSettingsAccessibility => 'Accessibility';

  @override
  String get iosSettingsTouch => 'Touch';

  @override
  String get iosSettingsTapToWake => 'Tap to Wake';

  @override
  String get iosSettingsShakeToUndo => 'Shake to Undo';

  @override
  String get iosSettingsVibration => 'Vibration';

  @override
  String get iosSettingsFocus => 'Focus';

  @override
  String get iosSettingsFocusMode => 'Your Focus';

  @override
  String get iosSettingsFocusAllowApp => 'Allowed Notifications › Add App';

  @override
  String get iosSettingsRingtone => 'Ringtone';

  @override
  String get iosSettingsRingtoneHapticsNotNone => 'Haptics ≠ None';

  @override
  String get settingsVibrationCheckTitle => 'If alerts don\'t buzz';

  @override
  String get settingsVibrationCheckSubtitle =>
      'Vibration check and iPhone settings guide';

  @override
  String get onboardingVibrationCardTitle =>
      'Check that you can feel the vibration';

  @override
  String get onboardingVibrationCardBody =>
      'If vibration is off on your iPhone, you won\'t feel anything when you arrive.';

  @override
  String get homeGapNotifications => 'Notifications';

  @override
  String get homeGapLockScreen => 'Lock Screen notifications';

  @override
  String get homeGapVibration => 'Vibration';

  @override
  String get homeGapPreciseLocation => 'Location > Precise Location';

  @override
  String get homeGapAlwaysLocation => 'Location > Always';

  @override
  String get locationAccessWarningTitle => 'Arrival alerts may not ring';

  @override
  String get locationAccessWarningBody =>
      'In iPhone Settings > this app > Location, choose Always and turn on Precise Location.';

  @override
  String get settingsLockScreenNotifyTitle => 'Show on Lock Screen';

  @override
  String get settingsLockScreenNotifyDesc =>
      'When off, nothing shows if you arrive with the screen off';

  @override
  String get settingsTimeSensitiveTitle => 'Time Sensitive Notifications';

  @override
  String get settingsTimeSensitiveDesc =>
      'With a Focus on, allow this app or turn on Time Sensitive Notifications for that Focus';

  @override
  String get notificationActionDismiss => 'Turn off alert';

  @override
  String get settingsReportTitle => 'Report a problem';

  @override
  String get reportSheetTitle => 'Report a problem';

  @override
  String get reportSheetHint =>
      'Your mail app will open. Describe the problem and send it yourself.';

  @override
  String get reportAttachLog => 'Attach the activity log';

  @override
  String get reportAttachLogNote =>
      'Settings and the activity log are attached. Review them in the email; nothing is sent unless you send it.';

  @override
  String get reportIncludeLocation => 'Include place locations';

  @override
  String get reportIncludeLocationNote =>
      'Adds your saved places\' names and coordinates, and the coordinates recorded in the log.';

  @override
  String get reportOpenMail => 'Open mail app';

  @override
  String get reportMailSubject => '[EarLocAlert] Problem report';

  @override
  String get reportMailPrompt => 'Please describe what went wrong.';

  @override
  String get reportMailInfoHeader =>
      'The device details below help us investigate. Please keep them.';

  @override
  String reportFallbackNotice(String address) {
    return 'No mail account is set up, so the share sheet opened instead. Send it to $address.';
  }

  @override
  String get reportFailed =>
      'Could not open mail. The recipient address was copied.';

  @override
  String get settingsSectionBackup => 'Backup';

  @override
  String get settingsBackupExportTitle => 'Export places';

  @override
  String get settingsBackupImportTitle => 'Import places';

  @override
  String get backupExportEmpty => 'There are no places to export';

  @override
  String get backupExportSubject => 'EarLocAlert places backup';

  @override
  String backupExportCustomSound(int count) {
    return '$count places use your own sound and were saved with the default alert sound';
  }

  @override
  String get backupImportTitle => 'Import places?';

  @override
  String backupImportBody(int count, int existing) {
    return 'Found $count places in the file. You have $existing places now. Places you already have are skipped.';
  }

  @override
  String get backupImportAdd => 'Add';

  @override
  String get backupImportReplace => 'Replace all';

  @override
  String get backupCancel => 'Cancel';

  @override
  String get backupReplaceTitle => 'Delete all current places?';

  @override
  String backupReplaceBody(int existing) {
    return 'Your $existing current places will be deleted and replaced with the ones in the file. This cannot be undone.';
  }

  @override
  String get backupReplaceConfirm => 'Replace';

  @override
  String backupImportResult(int added, int skipped) {
    return 'Imported $added places. Skipped $skipped';
  }

  @override
  String get backupImportNone => 'There are no new places to import';

  @override
  String backupImportBodyWithRoutines(int count, int routines, int existing) {
    return 'Found $count places and $routines routines in the file. You have $existing places now. Places you already have are skipped, and routines with the same name are merged.';
  }

  @override
  String backupImportResultWithRoutines(int added, int routines, int skipped) {
    return 'Imported $added places and $routines routines. Skipped $skipped';
  }

  @override
  String backupReplaceBodyWithRoutines(int existing) {
    return 'Your $existing current places and your routines will be deleted and replaced with the file\'s contents. This cannot be undone.';
  }

  @override
  String get backupImportInvalid =>
      'This is not a places file exported from this app';

  @override
  String get backupImportNewer =>
      'This file was made by a newer version of the app. Update the app and try again';

  @override
  String get backupImportReadFailed => 'Could not read the file';

  @override
  String get proSheetTitle => 'Lifetime pass';

  @override
  String proSheetBuy(String price) {
    return 'Lifetime pass $price';
  }

  @override
  String get proSheetRestore => 'Already purchased? Restore';

  @override
  String get proSheetColumnFree => 'Free';

  @override
  String get proSheetColumnPro => 'Pro';

  @override
  String get proRowPlaces => 'Places';

  @override
  String get proRowSound => 'Earphone sounds';

  @override
  String get proRowBackup => 'Place backup';

  @override
  String get proRowAds => 'Ads after an alert';

  @override
  String get proValueOnePlace => '1';

  @override
  String get proValueDefaultSound => 'Default only';

  @override
  String get proValueAllSounds => 'All + your own';

  @override
  String get proValueAdsOn => 'Yes';

  @override
  String get proValueAdsOff => 'None';

  @override
  String get proUnlockAction => 'Unlock with Pro';

  @override
  String get proLockedSounds => 'All sounds · Your own sounds';

  @override
  String get proLockedBackup => 'Back up · Import places';

  @override
  String get proLockedExamplePlaceHome => 'Home';

  @override
  String get proLockedExamplePlaceStation => 'Station';

  @override
  String get proCardTitle => 'More places, no ads';

  @override
  String get proCardSubtitle =>
      'Sounds, vibration patterns, routines, history, backup and more';

  @override
  String proCardUsage(int count, int limit) {
    return '$count/$limit places used';
  }

  @override
  String get proRowLifetime => 'Lifetime pass';

  @override
  String proDeviceLimitReached(int max) {
    return 'You can add up to $max places';
  }

  @override
  String get proPriceLoading => 'Checking price…';

  @override
  String get proProductUnavailable =>
      'Purchase is unavailable right now. Please try again later';

  @override
  String get proPurchasePending =>
      'It will unlock once the payment is confirmed';

  @override
  String get proPurchaseDone => 'Pro unlocked';

  @override
  String get proPurchaseFailed => 'The payment could not be completed';

  @override
  String get proRestoreNone => 'No purchase to restore';

  @override
  String get proRestoreDone => 'Purchase restored';

  @override
  String get proRestoreChecking =>
      'Still checking your purchase. Please try again in a moment';

  @override
  String get proChipFree => 'FREE';

  @override
  String get proChipPro => 'PRO';

  @override
  String get proInfoTitle => 'Pass details';

  @override
  String get proInfoStatus => 'Status';

  @override
  String get proInfoStatusActive => 'Active';

  @override
  String get proInfoSource => 'Unlocked by';

  @override
  String get proSourcePurchase => 'Purchase';

  @override
  String get proInfoPurchasedAt => 'Purchased on';

  @override
  String get proInfoOrderId => 'Order number';

  @override
  String get proInfoUnknown => 'Checking';

  @override
  String get proInfoNotePurchase =>
      'Purchased with this device\'s Google Play account. On a new phone, the same account can bring it back with \"Restore purchase\".';

  @override
  String get proInfoNotePurchaseAppStore =>
      'Purchased with this device\'s Apple Account. On a new phone, the same Apple Account can bring it back with \"Restore purchase\".';

  @override
  String get proInfoBenefitsTitle => 'Pro benefits';

  @override
  String get proInfoRestore => 'Restore purchase';

  @override
  String get proSheetRedeem => 'Redeem promo code';

  @override
  String get proSheetSubtitleGoogle =>
      'Not a subscription. Pay once and keep it on the same Google account';

  @override
  String get proSheetSubtitleApple =>
      'Not a subscription. Pay once and keep it on the same Apple Account';

  @override
  String proValueMaxPlaces(int count) {
    return 'Up to $count';
  }

  @override
  String get proRowBasics => 'Basic alerts';

  @override
  String proLockedPlacesAfterAlerts(int count) {
    return 'Rang $count times already. Add more places';
  }

  @override
  String get proSheetRedeemAppStore => 'Redeem offer code';

  @override
  String get proHeadlineGeneral => 'Unlock everything with one payment';

  @override
  String get proHeadlinePlaces => 'Get alerts for both home and work';

  @override
  String get proHeadlineSounds => 'Get alerts with sounds you like';

  @override
  String get proHeadlineVibrationPatterns => 'Tell places apart by vibration';

  @override
  String get proHeadlineHistory => 'See past alerts at a glance';

  @override
  String get proHeadlineRoutines =>
      'Turn your commute places on and off at once';

  @override
  String get proHeadlineBackup => 'Keep your places on a new phone';

  @override
  String get homeStatusSheetTitle => 'Current status';

  @override
  String get homeStatusWatchingDescription =>
      'You\'ll be alerted when you arrive at or leave a place that\'s turned on';

  @override
  String get homeStatusOffDescription =>
      'Places are on but monitoring has stopped. Check location permission';

  @override
  String get homeStatusCheckingDescription => 'Checking monitoring status';

  @override
  String get homeStatusIdleDescription =>
      'No places are on. Turn one on to start monitoring';

  @override
  String get homeAudioHeadphonesDescription =>
      'Sound and vibration come through your earphones';

  @override
  String get homeAudioVibrationOnlyDescription =>
      'No earphones connected, so alerts are vibration only';

  @override
  String get homeStatusFixButton => 'Check permissions';

  @override
  String get settingsVibrationPatternTitle => 'Vibration pattern';

  @override
  String get vibrationPatternTitle => 'Vibration pattern';

  @override
  String get vibrationPatternDescription =>
      'Pick one to feel it repeat like a real alert. It stops when you pick another or close this. Your vibration strength applies too.';

  @override
  String get vibrationPatternIosNote =>
      'Due to iOS limits, vibration may not play when the app isn\'t on screen.';

  @override
  String get vibrationPatternFollowDefault => 'Use default setting';

  @override
  String get vibrationPatternFollowDefaultHint =>
      'Uses the pattern chosen in Settings';

  @override
  String get vibrationPatternStandard => 'Default';

  @override
  String get vibrationPatternDoubleTap => 'Double tap';

  @override
  String get vibrationPatternTripleTap => 'Triple tap';

  @override
  String get vibrationPatternHeartbeat => 'Heartbeat';

  @override
  String get vibrationPatternLongShort => 'Long, short';

  @override
  String get vibrationPatternShortLong => 'Short, long';

  @override
  String get vibrationPatternSos => 'SOS';

  @override
  String get vibrationPatternRapid => 'Rapid';

  @override
  String get vibrationPatternWave => 'Wave';

  @override
  String get vibrationPatternCrescendo => 'Crescendo';

  @override
  String get vibrationPatternKnock => 'Knock';

  @override
  String get vibrationPatternWaltz => 'Waltz';

  @override
  String get vibrationPatternSiren => 'Siren';

  @override
  String get vibrationPatternLongPulse => 'One long buzz';

  @override
  String get placeFormVibrationTitle => 'Vibration';

  @override
  String get placeFormVibrationPatternLabel => 'Vibration pattern';

  @override
  String get proRowVibrationPattern => 'Vibration pattern';

  @override
  String proValueAllPatterns(int count) {
    return '$count patterns';
  }

  @override
  String get proLockedVibrationPatterns => 'All vibration patterns';

  @override
  String get vibrationPatternDone => 'Done';

  @override
  String get proValueDefaultPattern => 'Default only';

  @override
  String get settingsHistoryTitle => 'Alert history';

  @override
  String get historyTitle => 'Alert history';

  @override
  String get historyEmpty => 'No alerts yet';

  @override
  String get historyRetentionNote =>
      'Only the last 90 days are kept on this device';

  @override
  String get historyArrived => 'Arrived';

  @override
  String get historyDeparted => 'Left';

  @override
  String get historyDeletedPlace => 'Deleted place';

  @override
  String get historyToday => 'Today';

  @override
  String get historyYesterday => 'Yesterday';

  @override
  String historyDate(int month, int day) {
    return '$month/$day';
  }

  @override
  String get historyAllPlaces => 'All';

  @override
  String historySummaryTitle(int days) {
    return 'Last $days days';
  }

  @override
  String get historyArrivalCountTitle => 'Arrival alerts';

  @override
  String get historyDepartureCountTitle => 'Departure alerts';

  @override
  String get historyTopPlaceTitle => 'Most frequent place';

  @override
  String historyCount(int count) {
    return '$count';
  }

  @override
  String get proRowHistory => 'Alert history';

  @override
  String get proValueRecentHistory => 'Last 3';

  @override
  String get proValueFullHistory => '90 days + summary';

  @override
  String get proLockedHistory => 'Full history and summary';

  @override
  String get autoBackupTitle => 'Auto backup';

  @override
  String get autoBackupDescription =>
      'Writes a fresh backup file to the folder you pick whenever your places change. Pick a place like iCloud Drive and it stays even if you delete the app.';

  @override
  String get autoBackupDescriptionAndroid =>
      'Creates an EarLocAlert folder inside the folder you pick and rewrites the backup file there whenever your places change. We recommend the Documents folder. It stays even if you delete the app.';

  @override
  String get autoBackupOff => 'Off · Pick a folder to turn it on';

  @override
  String autoBackupOnNever(String folder) {
    return '$folder · Not backed up yet';
  }

  @override
  String autoBackupOnLast(String folder, String time) {
    return '$folder · Last $time';
  }

  @override
  String get autoBackupFolderTitle => 'Backup folder';

  @override
  String get autoBackupNoFolder => 'None';

  @override
  String get autoBackupLastTitle => 'Last backup';

  @override
  String get autoBackupNever => 'Not yet';

  @override
  String get autoBackupRestoreHint =>
      'To restore, choose earlocalert-places-auto.json in Import places.';

  @override
  String get autoBackupChooseFolder => 'Choose folder';

  @override
  String get autoBackupNow => 'Back up now';

  @override
  String get autoBackupTurnOff => 'Turn off auto backup';

  @override
  String get autoBackupDone => 'Backed up';

  @override
  String get autoBackupFailed =>
      'Couldn\'t back up. Please choose the folder again';

  @override
  String get routineTitle => 'Routines';

  @override
  String get routineDescription =>
      'Group places you use together, like your commute, and turn them on or off at once from the home screen.';

  @override
  String get routineAdd => 'New routine';

  @override
  String get routineManage => 'Manage';

  @override
  String get routineHomeHint => 'Group places and switch them together';

  @override
  String get routineNoPlaces => 'No places';

  @override
  String routinePlaceCount(int count) {
    return '$count places';
  }

  @override
  String get routineExclusiveShort => 'Turns others off';

  @override
  String get routineExampleCommute => 'Commute';

  @override
  String get routineExampleHome => 'Way home';

  @override
  String get routineNewTitle => 'New routine';

  @override
  String get routineEditTitle => 'Edit routine';

  @override
  String get routineNameLabel => 'Name';

  @override
  String get routineNameRequired => 'Please enter a name';

  @override
  String get routinePlacesRequired => 'Please choose at least one place';

  @override
  String get routineSaveFailed => 'Couldn\'t save. Please try again';

  @override
  String get routineExclusiveTitle => 'Turn other places off';

  @override
  String get routineExclusiveSubtitle =>
      'Only this routine\'s places alert, like a commute mode';

  @override
  String routinePlacesHeader(int count) {
    return 'Places ($count chosen)';
  }

  @override
  String get routineNoPlacesYet =>
      'You haven\'t added any places yet. Please add a place first.';

  @override
  String get routineSave => 'Save';

  @override
  String get routineDelete => 'Delete routine';

  @override
  String get routineDeleteTitle => 'Delete this routine?';

  @override
  String get routineDeleteBody => 'Its places won\'t be deleted.';

  @override
  String get routineCancel => 'Cancel';

  @override
  String get proRowRoutines => 'Routines';

  @override
  String get proLockedRoutines => 'Group places into routines';

  @override
  String get coachMarkStatusTitle => 'See if watching is on';

  @override
  String get coachMarkStatusBody =>
      'Icons show whether monitoring is on and earphones are connected. Tap for details';

  @override
  String get coachMarkAddTitle => 'Add a place';

  @override
  String get coachMarkAddBody =>
      'Pick a spot on the map, then set the radius and when to alert (arrive or leave)';

  @override
  String get coachMarkSheetTitle => 'Manage your places';

  @override
  String get coachMarkSheetBody =>
      'Use the switch to turn a place on or off, and tap it to edit. Drag up to see the full list';

  @override
  String get coachMarkNext => 'Next';

  @override
  String get coachMarkDone => 'Get started';

  @override
  String get coachMarkSkip => 'Skip';

  @override
  String coachMarkStepCounter(int current, int total) {
    return '$current / $total';
  }

  @override
  String get settingsCoachMarkTitle => 'Replay the tour';

  @override
  String get cloudSyncTitle => 'Google Drive sync';

  @override
  String get cloudSyncDescription =>
      'Saves your places to your Google account. Reinstall the app or connect the same account on another phone, including iPhone, and your places come back.';

  @override
  String get cloudSyncPrivacyNote =>
      'Stored only in this app\'s private space in your Drive. We don\'t see your other files.';

  @override
  String get cloudSyncOff => 'Off · Connect a Google account to turn on';

  @override
  String cloudSyncOnNever(String account) {
    return '$account · Not synced yet';
  }

  @override
  String cloudSyncOnLast(String account, String time) {
    return '$account · Last $time';
  }

  @override
  String get cloudSyncAccountTitle => 'Account';

  @override
  String get cloudSyncLastTitle => 'Last sync';

  @override
  String get cloudSyncNever => 'Not yet';

  @override
  String get cloudSyncConnect => 'Connect Google account';

  @override
  String get cloudSyncNow => 'Sync now';

  @override
  String get cloudSyncDisconnect => 'Disconnect';

  @override
  String get cloudSyncDisconnectDeleteTitle =>
      'Also delete the places saved in Drive?';

  @override
  String get cloudSyncDisconnectKeep => 'Keep them';

  @override
  String get cloudSyncDisconnectDelete => 'Delete';

  @override
  String get cloudSyncDeleteFailedTitle => 'Couldn\'t delete your Drive data';

  @override
  String get cloudSyncDeleteFailedMessage =>
      'You\'re still connected. Check your internet connection and try again';

  @override
  String get cloudSyncDeleteClose => 'Close';

  @override
  String get cloudSyncDone => 'Synced';

  @override
  String get cloudSyncFailed =>
      'Couldn\'t sync. Check your internet connection';

  @override
  String get cloudSyncConnectFailed => 'Couldn\'t connect your Google account';

  @override
  String get cloudSyncNewerVersion => 'Update the app to sync';

  @override
  String get cloudSyncImportTitle => 'Bring back your places?';

  @override
  String cloudSyncImportMessage(int count, String device, String date) {
    return 'Drive has $count places (saved on $device, $date)';
  }

  @override
  String get cloudSyncImportConfirm => 'Bring back';

  @override
  String get cloudSyncImportLater => 'Later';

  @override
  String get devToolsTitle => 'Developer tools';

  @override
  String get devToolsDescription =>
      'Test builds only. Overrides turn off when you restart the app';

  @override
  String get devToolsOpen => 'Open developer tools';

  @override
  String get devToolsTabPlan => 'Plan';

  @override
  String get devToolsTabSituation => 'Scenarios';

  @override
  String get devToolsTabDiagnostics => 'Diagnostics';

  @override
  String get devToolsProSection => 'Force plan';

  @override
  String get devToolsProActual => 'Follow actual plan';

  @override
  String get devToolsProForceFree => 'View as Free';

  @override
  String get devToolsProForcePro => 'View as Pro';

  @override
  String get devToolsProStored => 'Saved plan';

  @override
  String get devToolsProShown => 'Plan on screen';

  @override
  String get devToolsProFree => 'Free';

  @override
  String get devToolsProPro => 'Pro';

  @override
  String get devToolsPlaceLimit => 'Place limit';

  @override
  String get devToolsPurchaseOrder => 'Purchase order ID';

  @override
  String get devToolsNone => 'None';

  @override
  String get devToolsAlertSection => 'Alert test';

  @override
  String get devToolsAlertArrive => 'Ring arrival alert now';

  @override
  String get devToolsAlertLeave => 'Ring departure alert now';

  @override
  String get devToolsAlertSubtitle =>
      'Uses the first place through the real alert path';

  @override
  String get devToolsAlertQueued => 'The alert will ring within 3 seconds';

  @override
  String get devToolsAlertNoPlace => 'Add a place first';

  @override
  String get devToolsAdSection => 'Ads';

  @override
  String get devToolsAdShowNow => 'Show interstitial now';

  @override
  String get devToolsAdNotReady => 'The ad hasn\'t loaded yet';

  @override
  String get devToolsAdReset => 'Reset ad frequency history';

  @override
  String get devToolsReviewSection => 'Review prompt';

  @override
  String get devToolsReviewReset => 'Reset review prompt conditions';

  @override
  String get devToolsReviewRequest => 'Request review now';

  @override
  String get devToolsReviewRequestFailed =>
      'Couldn\'t show the review prompt. It may only appear in apps installed from the store';

  @override
  String get devToolsOnboardingSection => 'First-run state';

  @override
  String get devToolsOnboardingReplay => 'Replay onboarding';

  @override
  String get devToolsDone => 'Done';

  @override
  String get devToolsBuildSection => 'Build';

  @override
  String get devToolsBuildFlavor => 'Build type';

  @override
  String get devToolsBuildVersion => 'Version';

  @override
  String get devToolsAdUnit => 'Ad units';

  @override
  String get devToolsAdUnitTest => 'Test';

  @override
  String get devToolsAdUnitLive => 'Live';

  @override
  String get devToolsWatchSection => 'Monitoring & sync';

  @override
  String get devToolsGeofenceResync => 'Re-register geofences';

  @override
  String get devToolsCloudSyncNow => 'Sync Drive now';

  @override
  String devToolsCloudSyncResult(String outcome) {
    return 'Sync result: $outcome';
  }

  @override
  String get devToolsCopyState => 'Copy full state';

  @override
  String get devToolsCopied => 'Copied';

  @override
  String get devToolsOpenDiagnostics => 'Open diagnostics log';

  @override
  String devToolsFailed(String error) {
    return 'Failed: $error';
  }

  @override
  String get onboardingChecklistTitle =>
      'To wake you at your stop,\nturn these on';

  @override
  String get onboardingChecklistSubtitle =>
      'Even with the app closed, we vibrate when you reach your stop.';

  @override
  String get onboardingRowLocation => 'Location';

  @override
  String get onboardingRowLocationWhy =>
      'Pick your stop on the map and see where you are.';

  @override
  String get onboardingRowBackground => 'Location · Always';

  @override
  String get onboardingRowBackgroundWhy =>
      'Needed to notice your arrival while the app is closed.';

  @override
  String get onboardingRowNotification => 'Notifications';

  @override
  String get onboardingRowNotificationWhy =>
      'Shows an alert when you arrive or leave.';

  @override
  String get onboardingRowBattery => 'On-time alerts in power saving';

  @override
  String get onboardingRowBatteryWhy =>
      'Keeps alerts on time even when your phone saves battery.';

  @override
  String get onboardingRowOverlay => 'While using other apps';

  @override
  String get onboardingRowOverlayWhy =>
      'Shows the alert screen even while you watch videos.';

  @override
  String get onboardingRowFullScreen => 'Even with the screen off';

  @override
  String get onboardingRowFullScreenWhy =>
      'Wakes you with an alert over the lock screen.';

  @override
  String get onboardingOptionalHeader => 'More reliable alerts · Optional';

  @override
  String get onboardingAllow => 'Allow';

  @override
  String get onboardingAllowed => 'Allowed';

  @override
  String get onboardingOpenSettings => 'Open settings';

  @override
  String get onboardingTagSettings => 'In settings';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingGuideLocation =>
      'First, allow location. It\'s used to pick your stop on the map.';

  @override
  String get onboardingGuideBackgroundAndroid =>
      'Next is Always. Choose \'Allow all the time\' in settings and come back; we\'ll check automatically.';

  @override
  String get onboardingGuideBackgroundIos =>
      'Next is Always. When asked, tap \'Change to Always Allow\'.';

  @override
  String get onboardingGuideNotification =>
      'Next is notifications. They\'re used to alert you on arrival.';

  @override
  String get onboardingGuideBlocked =>
      'Some permissions are off. Tap \'Open settings\' to turn them on.';

  @override
  String get onboardingGuideDone =>
      'All required permissions are on. Tap \'Next\'.';

  @override
  String get onboardingSceneLocation => 'Mark your stop on the map';

  @override
  String get onboardingSceneBackground =>
      'It vibrates on arrival, even in your pocket';

  @override
  String get onboardingSceneNotification =>
      'This is how we tell you that you\'ve arrived';

  @override
  String get onboardingReadyTitle => 'You\'re all set';

  @override
  String get onboardingReadyBody =>
      'Now pick one stop and we\'ll wake you with a vibration when you get there.';

  @override
  String get onboardingReadyAddPlace => 'Pick your first stop';

  @override
  String get onboardingReadyLater => 'Maybe later';

  @override
  String get onboardingGuideBattery =>
      'Last, the battery item. When asked, tap \'Allow\'.';

  @override
  String get onboardingSceneBattery =>
      'Wakes you on time even while your phone rests';

  @override
  String get placeFormSoundToggle => 'Play sound';

  @override
  String get historyEmptyDetail =>
      'When you arrive at or leave a place, it shows up here.';

  @override
  String get diagnosticsEmptyDetail =>
      'They will appear when you reopen the app or monitoring starts.';

  @override
  String get routineEmptyTitle => 'No routines yet';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonClearSearch => 'Clear search';

  @override
  String get placeFormRepeatTitle => 'Alert repeat';

  @override
  String get placeFormRepeatAlways => 'Every time';

  @override
  String get placeFormRepeatOnce => 'Only once';

  @override
  String get placeRingsOnceInfo => 'Alerts once';

  @override
  String get placeRungDoneInfo => 'Done · turn on again';

  @override
  String get settingsAccentTitle => 'Accent color';

  @override
  String get accentSheetHint =>
      'Used for selection highlights. The alert screen stays mint';

  @override
  String get accentMint => 'Mint';

  @override
  String get accentBlue => 'Blue';

  @override
  String get accentPurple => 'Purple';

  @override
  String get accentPink => 'Pink';

  @override
  String get accentOrange => 'Orange';

  @override
  String get proRowRingsOnce => 'Ring only once';

  @override
  String get proRowAccent => 'Accent color';

  @override
  String get proValueDefaultAccent => 'Mint';

  @override
  String proValueColorCount(int count) {
    return '$count colors';
  }

  @override
  String get btDeviceQuestionTitle => 'Is this your earphone?';

  @override
  String get btDeviceQuestionBody =>
      'Earphones play the alert sound; speakers only vibrate.';

  @override
  String get btDeviceEarphone => 'My earphone';

  @override
  String get btDeviceSpeaker => 'A speaker';

  @override
  String get btDeviceSilentUnknown =>
      'No sound: we don’t know if this is an earphone';

  @override
  String get btDeviceSilentSpeaker =>
      'No sound: this device is marked as a speaker';

  @override
  String get btDeviceRegister => 'Mark as my earphone';

  @override
  String get btDevicesTitle => 'Bluetooth audio devices';

  @override
  String get btDevicesEmpty =>
      'Connect a Bluetooth device and open the app to see it here';

  @override
  String get btDeviceUnnamed => 'Unnamed device';

  @override
  String snoozeButton(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes min',
      one: '1 minute',
    );
    return 'Wake me again in $_temp0';
  }

  @override
  String snoozeButtonLast(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes min',
      one: '1 minute',
    );
    return 'Wake me again in $_temp0 (last)';
  }

  @override
  String snoozeCountdown(String time) {
    return 'Waking you again in $time';
  }

  @override
  String snoozeWaitingBody(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes min',
      one: '1 minute',
    );
    return 'Waking you again in $_temp0';
  }

  @override
  String get snoozeMissed => 'You missed the second alarm';

  @override
  String get snoozeMayMiss =>
      'If the app is closed you get one notification and may miss it';

  @override
  String get snoozeSettingTitle => 'Wake-again time';

  @override
  String get snoozeSettingHint => 'Used by the button on arrival alerts';

  @override
  String snoozeMinutesOption(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes min',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get snoozeFailed => 'Couldn\'t set the wake-again alarm';

  @override
  String get snoozeDelivered => 'Time to wake up again';

  @override
  String get settingsShareAppTitle => 'Tell a friend';

  @override
  String get shareAppIntroduction =>
      'This app wakes you through your earphones or vibration when you reach your stop.';
}
