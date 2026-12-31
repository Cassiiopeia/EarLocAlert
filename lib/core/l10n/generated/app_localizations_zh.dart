// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => '耳机位置提醒';

  @override
  String get settingsLanguageTitle => '语言';

  @override
  String get languageSheetHint => '选择后立即生效';

  @override
  String get languageFollowDevice => '跟随设备设置';

  @override
  String languageFollowDeviceHint(String language) {
    return '当前：$language';
  }

  @override
  String get languageChanged => '语言已切换';

  @override
  String get languageUndo => '撤销';

  @override
  String get permissionLocalOnlyFootnote => '位置信息仅保存在本设备上，不会发送到任何地方。';

  @override
  String get onboardingErrorTitle => '无法确认权限状态';

  @override
  String get onboardingErrorHint => '请稍后重试。';

  @override
  String get onboardingRetry => '重试';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsSectionAlert => '提醒';

  @override
  String get settingsVibrationTitle => '振动强度';

  @override
  String get settingsVolumeTitle => '提示音音量';

  @override
  String get settingsSectionReach => '确保提醒送达的权限';

  @override
  String get settingsSectionGeneral => '通用';

  @override
  String get settingsSectionTroubleshoot => '问题排查';

  @override
  String get settingsDiagnosticsTitle => '运行日志';

  @override
  String get settingsPermissionGranted => '已允许';

  @override
  String get settingsPermNotifyTitle => '允许通知';

  @override
  String get settingsPermNotifyDesc => '没有此权限，到达时不会显示提醒';

  @override
  String get settingsPermBatteryTitle => '忽略电池优化';

  @override
  String get settingsPermBatteryDesc => '没有此权限，省电时提醒可能延迟或收不到';

  @override
  String get settingsPermOverlayTitle => '显示在其他应用的上层';

  @override
  String get settingsPermOverlayDesc => '没有此权限，使用应用时不会弹出提醒界面';

  @override
  String get settingsPermFullScreenTitle => '全屏通知';

  @override
  String get settingsPermFullScreenDesc => '没有此权限，屏幕关闭时不会弹出提醒界面';

  @override
  String get diagnosticsTitle => '运行日志';

  @override
  String get diagnosticsRefresh => '刷新';

  @override
  String get diagnosticsClear => '清除';

  @override
  String get diagnosticsCancel => '取消';

  @override
  String get diagnosticsExport => '导出';

  @override
  String get diagnosticsExportSubject => '耳机位置提醒 运行日志';

  @override
  String get diagnosticsCopied => '已复制到剪贴板';

  @override
  String get diagnosticsClearTitle => '要清除记录吗？';

  @override
  String get diagnosticsClearBody => '清除后的记录无法恢复。';

  @override
  String diagnosticsHeader(int lineCount, String size, String maxSize) {
    return '$lineCount 条 · $size / 最大 $maxSize\n仅保存在本设备上，不会发送。存满后会从最旧的记录开始删除。';
  }

  @override
  String get diagnosticsReadFailed => '无法读取记录。';

  @override
  String get diagnosticsEmpty => '暂无记录';

  @override
  String get diagnosticsCopyAll => '全部复制';

  @override
  String get diagnosticsAppState => '应用状态';

  @override
  String get diagnosticsAppStateHint => '权限、地点、设置和设备状态。导出时会一并包含';

  @override
  String get diagnosticsSearchHint => '搜索标签、地点或内容';

  @override
  String diagnosticsProblemsOnly(int count) {
    return '仅问题 $count';
  }

  @override
  String get diagnosticsAllSources => '全部';

  @override
  String get diagnosticsSourceApp => '应用';

  @override
  String get diagnosticsSourceBackground => '后台';

  @override
  String get diagnosticsSourceNative => '原生';

  @override
  String get diagnosticsSourceIos => 'iOS';

  @override
  String diagnosticsShownCount(int shown) {
    return '显示 $shown 条';
  }

  @override
  String diagnosticsPeriod(String from, String to) {
    return '时间 $from ~ $to';
  }

  @override
  String get diagnosticsNoMatch => '没有符合条件的记录。';

  @override
  String get routeDeletedSound => '音源已删除（将使用默认提示音）';

  @override
  String get notificationChannelName => '到达·离开提醒';

  @override
  String get notificationChannelDescription => '在您到达或离开已保存的地点时提醒您';

  @override
  String get notificationArrived => '已到达';

  @override
  String get notificationLeft => '已离开';

  @override
  String get alertScreenLeft => '已离开';

  @override
  String get alertScreenArrived => '已到达';

  @override
  String alertScreenTimeAm(String hour, String minute) {
    return '上午 $hour:$minute';
  }

  @override
  String alertScreenTimePm(String hour, String minute) {
    return '下午 $hour:$minute';
  }

  @override
  String get alertScreenRouteHeadphones => '正在通过耳机提醒';

  @override
  String get alertScreenRouteSoundFailed => '无法播放声音，正在通过振动提醒';

  @override
  String get alertScreenRouteVibrationOnly => '仅通过振动提醒';

  @override
  String get alertScreenDismiss => '关闭提醒';

  @override
  String get alertAlarmOpenApp => '打开应用';

  @override
  String alertScreenRadius(int meters) {
    return '半径 $meters 米';
  }

  @override
  String get alertNotificationChannelName => '提醒进行中';

  @override
  String get alertNotificationChannelDescription => '离开提醒界面后用于返回的通知';

  @override
  String get alertDismissedTitle => '提醒已关闭';

  @override
  String get volumeTitle => '提示音音量';

  @override
  String get volumeDescription => '提醒响起时，若系统音量低于此值，会先调高到此音量，解除后恢复原状。';

  @override
  String get volumePreviewStop => '停止试听';

  @override
  String get volumePreviewNoHeadphones => '未连接耳机，无法试听。';

  @override
  String get volumePreviewFailed => '播放失败。';

  @override
  String get vibrationTitle => '振动强度';

  @override
  String get vibrationDescription => '未连接耳机时仅通过振动提醒。选择后会以该强度振动一次。';

  @override
  String get vibrationWeak => '弱';

  @override
  String get vibrationNormal => '标准';

  @override
  String get vibrationStrong => '强';

  @override
  String get vibrationWeakHint => '在安静的地方不打扰周围';

  @override
  String get vibrationNormalHint => '默认';

  @override
  String get vibrationStrongHint => '放在口袋或包里也能感觉到';

  @override
  String get soundPreview => '试听';

  @override
  String get soundCancel => '取消';

  @override
  String get soundDelete => '删除';

  @override
  String get soundDone => '完成';

  @override
  String get soundPickerTitle => '提示音';

  @override
  String get soundPickerPresetHeader => '内置提示音';

  @override
  String soundPickerCustomHeader(int count, int max) {
    return '我的音频  $count/$max';
  }

  @override
  String get soundPickerCustomEmpty => '可以添加设备上的音频文件。';

  @override
  String get soundPickerAdd => '添加音频';

  @override
  String get soundPickerChecking => '检查中…';

  @override
  String get soundPickerHeadphoneNotice => '连接耳机后即可试听。提示音仅在连接耳机时播放。';

  @override
  String get soundPreviewFailed => '无法播放此音频';

  @override
  String get soundSaveFailed => '无法保存音频，请稍后重试。';

  @override
  String get soundDeleteTitle => '删除此音频？';

  @override
  String soundDeleteBody(String name) {
    return '$name\n\n使用此音频的地点将改用默认提示音。';
  }

  @override
  String soundDurationMinutesSeconds(int minutes, int seconds) {
    return '$minutes分$seconds秒';
  }

  @override
  String soundImportLimitReached(int max) {
    return '最多可添加 $max 个音频。请删除不用的音频后重试。';
  }

  @override
  String soundImportNoExtension(String allowed) {
    return '此文件没有扩展名。仅支持 $allowed 格式。';
  }

  @override
  String soundImportUnsupported(String extension, String allowed) {
    return '不支持 $extension 格式。仅支持 $allowed。';
  }

  @override
  String soundImportTooLarge(String size, String max) {
    return '文件过大（$size / 最大 $max）。';
  }

  @override
  String soundImportTooLong(String duration, String max) {
    return '时间过长（$duration / 最长 $max）。提示音会循环播放，短一些即可。';
  }

  @override
  String get soundImportNotPlayable => '无法播放此文件，请选择其他文件。';

  @override
  String get soundPresetDefault => '默认音';

  @override
  String get soundPresetBell => '铃声';

  @override
  String get soundPresetElectronic => '电子音';

  @override
  String get soundPresetSiren => '警报声';

  @override
  String get soundPresetChime => '风铃声';

  @override
  String get placeSearchUnnamed => '未命名地点';

  @override
  String get placePickerTitle => '在地图上选择';

  @override
  String get placeMyLocation => '我的位置';

  @override
  String get placeSearchHint => '搜索地点或地址';

  @override
  String get placeSearchUnavailable => '无法使用搜索，请移动地图来确定位置';

  @override
  String get placePickerPinHint => '移动地图来放置图钉';

  @override
  String get placePickerConfirm => '选择此位置';

  @override
  String get placeDirectionEnter => '到达提醒';

  @override
  String get placeDirectionExit => '离开提醒';

  @override
  String get placeDirectionBoth => '到达·离开';

  @override
  String placeRadiusInfo(String direction, int meters) {
    return '$direction · 半径 $meters 米';
  }

  @override
  String placeDeleted(String name) {
    return '已删除“$name”';
  }

  @override
  String get placeUndo => '撤销';

  @override
  String get placeSwipeDeleteLabel => '删除';

  @override
  String get placeFormDelete => '删除此地点';

  @override
  String get placeFormDeleteTitle => '要删除此地点吗？';

  @override
  String placeFormDeleteBody(String name) {
    return '“$name”将从列表中移除。删除后可立即撤销。';
  }

  @override
  String get placeDeleteCancel => '取消';

  @override
  String get placeFormLeaveTitle => '不保存就离开吗？';

  @override
  String get placeFormLeaveBody => '已修改的内容将会丢失。';

  @override
  String get placeFormKeepEditing => '继续编辑';

  @override
  String get placeFormLeave => '离开';

  @override
  String get placeFormTitleNew => '添加地点';

  @override
  String get placeFormTitleEdit => '编辑地点';

  @override
  String get placeFormNameLabel => '名称';

  @override
  String get placeFormNameHint => '例如：下车站、约定地点';

  @override
  String get placeFormLocationLabel => '位置';

  @override
  String get placeFormPickOnMap => '在地图上选择';

  @override
  String get placeFormRepickOnMap => '重新在地图上选择';

  @override
  String get placeFormNoLocation => '尚未选择位置';

  @override
  String placeFormCoordinates(String value) {
    return '坐标  $value';
  }

  @override
  String get placeFormCoordinatesManual => '手动输入坐标';

  @override
  String get placeFormLatitude => '纬度';

  @override
  String get placeFormLongitude => '经度';

  @override
  String get placeFormRadiusLabel => '提醒半径';

  @override
  String placeFormRadiusValue(int meters) {
    return '$meters 米';
  }

  @override
  String get placeFormTimingLabel => '提醒时机';

  @override
  String get placeFormTimingEnter => '到达';

  @override
  String get placeFormTimingExit => '离开';

  @override
  String get placeFormTimingBoth => '两者';

  @override
  String get placeFormSoundTitle => '耳机声音';

  @override
  String get placeFormSoundDescription => '仅在连接耳机时响起，不会通过扬声器播放';

  @override
  String get placeFormSoundLabel => '提示音';

  @override
  String get placeFormCustomSound => '我的音频';

  @override
  String get placeFormSubmitNew => '添加';

  @override
  String get placeFormSubmitSave => '保存';

  @override
  String get placeErrorEmptyName => '请输入名称';

  @override
  String placeErrorRadius(int min, int max) {
    return '半径必须在 $min 米到 $max 米之间';
  }

  @override
  String get placeErrorCoordinates => '位置坐标无效';

  @override
  String placeErrorLimit(int max) {
    return '最多可添加 $max 个地点';
  }

  @override
  String get placeErrorEmptyWindow => '时段的开始和结束相同。若要全天提醒，请删除该时段';

  @override
  String get placeErrorNoDays => '请至少为时段选择一天';

  @override
  String get placeEmptyTitle => '添加你的第一个地点';

  @override
  String get placeEmptyAction => '添加地点';

  @override
  String get placeHomeLocationUnavailable => '无法获取当前位置，请检查位置权限';

  @override
  String get placeLocationSlow => '正在获取当前位置，需要一些时间。请稍后再试';

  @override
  String get placeHomeStatusWatching => '监测中';

  @override
  String get placeHomeStatusOff => '监测已关闭';

  @override
  String get placeHomeStatusChecking => '检查中';

  @override
  String get placeHomeStatusIdle => '待机中';

  @override
  String get placeHomeAudioHeadphones => '耳机';

  @override
  String get placeHomeAudioVibrationOnly => '仅振动';

  @override
  String get placeHomeWeakTitle => '提醒可能不会响';

  @override
  String get placeHomeWeakChip => '提醒较弱';

  @override
  String get decisionFailureTitle => '提醒无法正常工作';

  @override
  String get decisionFailureChip => '未工作';

  @override
  String get decisionFailureNotificationBody => '到站提醒目前无法工作。点按重新开启';

  @override
  String get decisionFailureRestartButton => '重新开启';

  @override
  String get decisionFailureReportButton => '报告问题';

  @override
  String get decisionFailureRestartDone => '已重新开启';

  @override
  String get decisionFailureRestartFailed => '未能重新开启';

  @override
  String get placeHomeWeakFixButton => '开启';

  @override
  String get placeHomeWeakPowerSaving => '省电模式或使用其他应用时，提醒会变弱';

  @override
  String placeHomeWeakMissing(String items) {
    return '$items 已关闭 · 点按开启';
  }

  @override
  String get placeHomeAddPlace => '添加地点';

  @override
  String get placeHomeLoadFailed => '无法加载地点';

  @override
  String get placeHomeSettings => '设置';

  @override
  String get placeHomeSheetExpand => '展开地点列表';

  @override
  String get placeHomeSheetCollapse => '收起地点列表';

  @override
  String get scheduleTitle => '提醒时段';

  @override
  String get scheduleAlways => '始终提醒';

  @override
  String get scheduleAlwaysHint => '始终提醒，添加时段后仅在该时段响起';

  @override
  String get scheduleAdd => '添加时段';

  @override
  String get scheduleRemove => '删除此时段';

  @override
  String get scheduleSheetAddTitle => '添加时段';

  @override
  String get scheduleSheetEditTitle => '编辑时段';

  @override
  String get scheduleDaysLabel => '星期';

  @override
  String get scheduleEveryday => '每天';

  @override
  String get scheduleWeekdays => '工作日';

  @override
  String get scheduleWeekends => '周末';

  @override
  String get scheduleDayMon => '周一';

  @override
  String get scheduleDayTue => '周二';

  @override
  String get scheduleDayWed => '周三';

  @override
  String get scheduleDayThu => '周四';

  @override
  String get scheduleDayFri => '周五';

  @override
  String get scheduleDaySat => '周六';

  @override
  String get scheduleDaySun => '周日';

  @override
  String get scheduleStart => '开始';

  @override
  String get scheduleEnd => '结束';

  @override
  String scheduleCrossesMidnight(String window) {
    return '结束早于开始，因此视为跨过午夜（$window）';
  }

  @override
  String get scheduleSameStartEnd => '开始和结束相同。若要全天提醒，不设置时段即可。';

  @override
  String get scheduleSave => '保存';

  @override
  String get scheduleAddButton => '添加';

  @override
  String get settingsWatchTitle => '在手表上接收提醒';

  @override
  String get watchGuideIntro => '如果您佩戴智能手表，也可以在手表上收到提醒。请在手表一侧打开一次相关设置。';

  @override
  String get watchGuideAndroidStep1 => '在手机上打开 Galaxy Wearable 等手表应用';

  @override
  String get watchGuideAndroidStep2 => '进入手表设置 → 通知 → 应用通知';

  @override
  String watchGuideAndroidStep3(String appName) {
    return '在列表中打开“$appName”';
  }

  @override
  String get watchGuideIosStep1 => '在 iPhone 上打开 Watch 应用';

  @override
  String get watchGuideIosStep2 => '进入“通知”';

  @override
  String watchGuideIosStep3(String appName) {
    return '如果看到“$appName”，请将其打开。iPhone 锁屏时提醒会发送到手表';
  }

  @override
  String get watchGuideNote => '手表的振动方式可能因手表设置而异。';

  @override
  String get watchGuideConfirm => '知道了';

  @override
  String get settingsThemeTitle => '显示模式';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get themeSheetHint => '提醒界面始终保持深色，避免刺眼。';

  @override
  String get themeChanged => '已更改显示模式';

  @override
  String get themeUndo => '撤销';

  @override
  String get placeFormSaveFailed => '保存失败，请稍后重试。';

  @override
  String get scheduleCancel => '取消';

  @override
  String scheduleWindow(String days, String start, String end) {
    return '$days $start ~ $end';
  }

  @override
  String scheduleWindowNextDay(String days, String start, String end) {
    return '$days $start ~ $end（次日）';
  }

  @override
  String scheduleTimeRange(String start, String end) {
    return '$start ~ $end';
  }

  @override
  String scheduleTimeRangeNextDay(String start, String end) {
    return '$start ~ $end（次日）';
  }

  @override
  String scheduleMore(String first, int count) {
    return '$first 等 $count 项';
  }

  @override
  String get appUpdateReady => '已下载新版本';

  @override
  String get appUpdateRestart => '重启';

  @override
  String get settingsVersionTitle => '应用版本';

  @override
  String get settingsVersionCheck => '检查更新';

  @override
  String get appUpdateNone => '目前没有可用的更新';

  @override
  String get settingsSectionAbout => '关于';

  @override
  String get settingsTermsTitle => '服务条款';

  @override
  String get settingsPrivacyTitle => '隐私政策';

  @override
  String get settingsLicensesTitle => '开源许可';

  @override
  String get settingsAdPrivacyTitle => '广告隐私设置';

  @override
  String get settingsOpenLinkFailed => '无法打开链接，请确认已安装浏览器';

  @override
  String get settingsLockAlarmTitle => '锁屏闹钟';

  @override
  String get settingsLockAlarmOn => '屏幕关闭时，闹钟会占满整个锁定屏幕';

  @override
  String get settingsLockAlarmNotDetermined => '允许后，屏幕关闭时会在整个锁定屏幕上显示闹钟';

  @override
  String get settingsLockAlarmDenied => '已关闭。在设置中允许闹钟后，会在整个锁定屏幕上显示闹钟';

  @override
  String get settingsLockAlarmNeedsNewerOs =>
      '全屏闹钟需要 iOS 26 或更高版本。目前会通过通知和振动提醒您。';

  @override
  String get settingsLockAlarmAllow => '允许';

  @override
  String get settingsLockAlarmOpenSettings => '打开设置';

  @override
  String get settingsVibrationTestTitle => '振动测试';

  @override
  String get vibrationCheckTitle => '确认屏幕关闭时\n也能收到振动';

  @override
  String get vibrationCheckDescription => '没有耳机时,振动是唯一的提醒。iPhone 的设置可能会阻止振动。';

  @override
  String get vibrationCheckItemNotifications => '允许通知';

  @override
  String get vibrationCheckItemLockScreen => '在锁定屏幕上显示';

  @override
  String get vibrationCheckItemSound => '通知声音';

  @override
  String get vibrationCheckItemHaptics => '触感 · 振动';

  @override
  String get vibrationCheckStatusOn => '开启';

  @override
  String get vibrationCheckStatusOff => '关闭';

  @override
  String get vibrationCheckStatusByTest => '通过测试确认';

  @override
  String get vibrationCheckBlockedHint =>
      '请先打开已关闭的项目。通知声音关闭时振动也会一起关闭。提示音本身是无声的。';

  @override
  String get vibrationCheckOpenNotificationSettings => '打开通知设置';

  @override
  String get vibrationCheckSendTest => '发送测试通知';

  @override
  String get vibrationCheckLater => '稍后';

  @override
  String get vibrationCheckScheduleFailed => '无法发送测试通知。请再点一次。';

  @override
  String get vibrationCheckNotificationTitle => '振动检查';

  @override
  String get vibrationCheckNotificationBody => '振动了吗?请回到应用告诉我们';

  @override
  String get vibrationCheckWaitingTitle => '请立即锁定屏幕';

  @override
  String vibrationCheckWaitingBody(int seconds) {
    return '$seconds 秒后会收到与到达提醒相同的通知。请感受是否振动。';
  }

  @override
  String get vibrationCheckCancel => '取消';

  @override
  String get vibrationCheckNotLockedTitle => '屏幕没有锁定';

  @override
  String get vibrationCheckNotLockedBody => '应用开着时与实际到达不同,测试无效。请在点按按钮后立即锁定屏幕。';

  @override
  String get vibrationCheckTryAgain => '再次测试';

  @override
  String get vibrationCheckAskTitle => '通知到来时\n你感觉到振动了吗?';

  @override
  String get vibrationCheckAskBody => '没有声音是正常的。只需确认是否振动。';

  @override
  String get vibrationCheckAnswerFelt => '感觉到了';

  @override
  String get vibrationCheckAnswerNotFelt => '没感觉到';

  @override
  String get vibrationCheckAnswerNoNotification => '没有收到通知';

  @override
  String get vibrationCheckGuideHapticsEyebrow => '最常见的原因';

  @override
  String get vibrationCheckGuideHapticsTitle => '将触感设为“始终播放”';

  @override
  String get vibrationCheckGuideAccessibilityEyebrow => '全机振动开关';

  @override
  String get vibrationCheckGuideAccessibilityTitle => '打开振动';

  @override
  String get vibrationCheckGuideAccessibilityHint => '此开关关闭时,来电和通知振动都会被阻止。';

  @override
  String get vibrationCheckGuideFocusEyebrow => '最后确认';

  @override
  String get vibrationCheckGuideFocusTitle => '在专注模式中允许此应用';

  @override
  String get vibrationCheckGuideFocusHint => '开启“时效性通知”也可以收到到达提醒。不使用专注模式可以跳过。';

  @override
  String get vibrationCheckGuideOpenSettingsHint =>
      '“打开设置”会打开此应用的设置页面。请用左上角的返回按钮回到设置首页。';

  @override
  String get vibrationCheckOpenSettings => '打开设置';

  @override
  String get vibrationCheckGuideChanged => '已更改';

  @override
  String get vibrationCheckGuideStillNot => '仍然不行';

  @override
  String get vibrationCheckSuccessTitle => '准备就绪';

  @override
  String get vibrationCheckSuccessBody => '即使没有耳机,到达时\n屏幕关闭也会振动。';

  @override
  String get vibrationCheckDone => '确定';

  @override
  String get vibrationCheckStillTitle => '其他应用的通知会振动吗?';

  @override
  String get vibrationCheckStillBody => '如果信息也不振动,那是设备设置的问题。请确认电话铃声的触感模式不是“无”。';

  @override
  String get vibrationCheckClose => '关闭';

  @override
  String get iosSettingsRoot => '设置';

  @override
  String get iosSettingsSoundsAndHaptics => '声音与触感';

  @override
  String get iosSettingsHaptics => '触感';

  @override
  String get iosSettingsHapticsAlways => '始终播放';

  @override
  String get iosSettingsHapticsSilentOnly => '静音模式下播放';

  @override
  String get iosSettingsHapticsNotInSilent => '静音模式下不播放';

  @override
  String get iosSettingsHapticsNever => '永不播放';

  @override
  String get iosSettingsAccessibility => '辅助功能';

  @override
  String get iosSettingsTouch => '触控';

  @override
  String get iosSettingsTapToWake => '轻点唤醒';

  @override
  String get iosSettingsShakeToUndo => '摇动以撤销';

  @override
  String get iosSettingsVibration => '振动';

  @override
  String get iosSettingsFocus => '专注模式';

  @override
  String get iosSettingsFocusMode => '正在使用的模式';

  @override
  String get iosSettingsFocusAllowApp => '允许的通知 › 添加应用';

  @override
  String get iosSettingsRingtone => '电话铃声';

  @override
  String get iosSettingsRingtoneHapticsNotNone => '触感 ≠ 无';

  @override
  String get settingsVibrationCheckTitle => '提醒不振动时';

  @override
  String get settingsVibrationCheckSubtitle => '振动检查与 iPhone 设置指南';

  @override
  String get onboardingVibrationCardTitle => '确认一下能否感觉到振动';

  @override
  String get onboardingVibrationCardBody => '如果 iPhone 的振动已关闭，到达时您将毫无感觉。';

  @override
  String get homeGapNotifications => '通知权限';

  @override
  String get homeGapLockScreen => '锁定屏幕通知';

  @override
  String get homeGapVibration => '振动';

  @override
  String get homeGapPreciseLocation => '定位 > 精确位置';

  @override
  String get homeGapAlwaysLocation => '定位 > 始终';

  @override
  String get locationAccessWarningTitle => '到达提醒可能不会响起';

  @override
  String get locationAccessWarningBody =>
      '请在 iPhone 设置 > 本应用 > 定位中选择“始终”并开启“精确位置”。';

  @override
  String get settingsLockScreenNotifyTitle => '在锁定屏幕上显示';

  @override
  String get settingsLockScreenNotifyDesc => '关闭时，若到达时屏幕处于关闭状态，将什么都不显示';

  @override
  String get settingsTimeSensitiveTitle => '时效性通知';

  @override
  String get settingsTimeSensitiveDesc => '专注模式开启时，请允许此应用，或在该模式中开启“时效性通知”';

  @override
  String get notificationActionDismiss => '关闭提醒';

  @override
  String get settingsReportTitle => '反馈问题';

  @override
  String get reportSheetTitle => '反馈问题';

  @override
  String get reportSheetHint => '将打开邮件应用。请描述问题并自行发送。';

  @override
  String get reportAttachLog => '同时发送运行记录';

  @override
  String get reportAttachLogNote => '将附上设置和运行记录。可在邮件中查看，只有您自己发送时才会传出。';

  @override
  String get reportIncludeLocation => '同时发送地点位置';

  @override
  String get reportIncludeLocationNote => '附件将包含已保存地点的名称和坐标，以及记录中的位置坐标。';

  @override
  String get reportOpenMail => '打开邮件应用';

  @override
  String get reportMailSubject => '[EarLocAlert] 问题反馈';

  @override
  String get reportMailPrompt => '请描述遇到的问题。';

  @override
  String get reportMailInfoHeader => '以下设备信息有助于排查，请保留。';

  @override
  String reportFallbackNotice(String address) {
    return '未设置邮件账户，已打开分享面板。收件人为 $address。';
  }

  @override
  String get reportFailed => '无法打开邮件。已复制收件人地址。';

  @override
  String get settingsSectionBackup => '备份';

  @override
  String get settingsBackupExportTitle => '导出地点';

  @override
  String get settingsBackupImportTitle => '导入地点';

  @override
  String get backupExportEmpty => '没有可导出的地点';

  @override
  String get backupExportSubject => 'EarLocAlert 地点备份';

  @override
  String backupExportCustomSound(int count) {
    return '使用自定义音源的 $count 个地点已改用默认提示音保存';
  }

  @override
  String get backupImportTitle => '要导入地点吗?';

  @override
  String backupImportBody(int count, int existing) {
    return '文件中找到 $count 个地点，当前已登记 $existing 个。已有的地点将被跳过。';
  }

  @override
  String get backupImportAdd => '添加';

  @override
  String get backupImportReplace => '全部替换';

  @override
  String get backupCancel => '取消';

  @override
  String get backupReplaceTitle => '要删除当前所有地点吗?';

  @override
  String backupReplaceBody(int existing) {
    return '当前已登记的 $existing 个地点将被删除，并替换为文件中的地点。此操作无法撤销。';
  }

  @override
  String get backupReplaceConfirm => '替换';

  @override
  String backupImportResult(int added, int skipped) {
    return '已导入 $added 个地点，跳过 $skipped 个';
  }

  @override
  String get backupImportNone => '没有可导入的新地点';

  @override
  String backupImportBodyWithRoutines(int count, int routines, int existing) {
    return '文件中找到 $count 个地点和 $routines 个例程，当前已登记 $existing 个地点。已有的地点将被跳过，同名例程会合并地点。';
  }

  @override
  String backupImportResultWithRoutines(int added, int routines, int skipped) {
    return '已导入 $added 个地点和 $routines 个例程，跳过 $skipped 个';
  }

  @override
  String backupReplaceBodyWithRoutines(int existing) {
    return '当前已登记的 $existing 个地点和例程将被删除，并替换为文件中的内容。此操作无法撤销。';
  }

  @override
  String get backupImportInvalid => '这不是由本应用导出的地点文件';

  @override
  String get backupImportNewer => '该文件由更新版本的应用创建。请更新应用后重试';

  @override
  String get backupImportReadFailed => '无法读取文件';

  @override
  String get proSheetTitle => '终身版';

  @override
  String proSheetBuy(String price) {
    return '终身版 $price';
  }

  @override
  String get proSheetRestore => '已购买？恢复购买';

  @override
  String get proSheetColumnFree => '免费';

  @override
  String get proSheetColumnPro => '专业版';

  @override
  String get proRowPlaces => '地点';

  @override
  String get proRowSound => '耳机提示音';

  @override
  String get proRowBackup => '地点备份';

  @override
  String get proRowAds => '关闭提醒后的广告';

  @override
  String get proValueOnePlace => '1个';

  @override
  String get proValueDefaultSound => '仅默认';

  @override
  String get proValueAllSounds => '全部 + 自定义';

  @override
  String get proValueAdsOn => '有';

  @override
  String get proValueAdsOff => '无';

  @override
  String get proUnlockAction => '用专业版解锁';

  @override
  String get proLockedSounds => '全部提示音 · 自定义音频';

  @override
  String get proLockedBackup => '备份 · 导入地点';

  @override
  String get proLockedExamplePlaceHome => '家';

  @override
  String get proLockedExamplePlaceStation => '车站';

  @override
  String get proCardTitle => '更多地点，没有广告';

  @override
  String get proCardSubtitle => '提示音、振动模式、例程、记录、备份全部解锁';

  @override
  String proCardUsage(int count, int limit) {
    return '已用 $count/$limit 个地点';
  }

  @override
  String get proRowLifetime => '终身版';

  @override
  String proDeviceLimitReached(int max) {
    return '最多可添加 $max 个地点';
  }

  @override
  String get proPriceLoading => '正在获取价格…';

  @override
  String get proProductUnavailable => '暂时无法购买，请稍后再试';

  @override
  String get proPurchasePending => '付款确认后即可解锁';

  @override
  String get proPurchaseDone => '专业版已解锁';

  @override
  String get proPurchaseFailed => '付款未完成';

  @override
  String get proRestoreNone => '没有可恢复的购买';

  @override
  String get proRestoreDone => '已恢复购买';

  @override
  String get proRestoreChecking => '仍在确认中，请稍后再试';

  @override
  String get proChipFree => 'FREE';

  @override
  String get proChipPro => 'PRO';

  @override
  String get proInfoTitle => '终身版信息';

  @override
  String get proInfoStatus => '状态';

  @override
  String get proInfoStatusActive => '使用中';

  @override
  String get proInfoSource => '解锁方式';

  @override
  String get proSourcePurchase => '购买';

  @override
  String get proInfoPurchasedAt => '购买日期';

  @override
  String get proInfoOrderId => '订单号';

  @override
  String get proInfoUnknown => '确认中';

  @override
  String get proInfoNotePurchase =>
      '已通过此设备的 Google Play 账号购买。更换设备后，使用同一账号可通过“恢复购买”重新解锁。';

  @override
  String get proInfoNotePurchaseAppStore =>
      '已通过此设备的 Apple 账户购买。更换设备后，使用同一 Apple 账户可通过“恢复购买”重新解锁。';

  @override
  String get proInfoBenefitsTitle => '专业版权益';

  @override
  String get proInfoRestore => '恢复购买';

  @override
  String get proSheetRedeem => '使用兑换码';

  @override
  String get proSheetSubtitleGoogle => '非订阅。付款一次，同一 Google 账号可一直使用';

  @override
  String get proSheetSubtitleApple => '非订阅。付款一次，同一 Apple 账户可一直使用';

  @override
  String proValueMaxPlaces(int count) {
    return '最多 $count 个';
  }

  @override
  String get proRowBasics => '基础提醒';

  @override
  String proLockedPlacesAfterAlerts(int count) {
    return '已经响了 $count 次。再添加几个地点吧';
  }

  @override
  String get proSheetRedeemAppStore => '使用优惠码';

  @override
  String get proHeadlineGeneral => '一次付款，全部解锁';

  @override
  String get proHeadlinePlaces => '家和公司都能收到提醒';

  @override
  String get proHeadlineSounds => '用喜欢的声音提醒';

  @override
  String get proHeadlineVibrationPatterns => '每个地点用不同振动区分';

  @override
  String get proHeadlineHistory => '一眼看清过往提醒';

  @override
  String get proHeadlineRoutines => '通勤地点一键开关';

  @override
  String get proHeadlineBackup => '换手机地点也不丢';

  @override
  String get homeStatusSheetTitle => '当前状态';

  @override
  String get homeStatusWatchingDescription => '到达或离开已开启的地点时会提醒你';

  @override
  String get homeStatusOffDescription => '已有开启的地点但监控已停止。请检查位置权限';

  @override
  String get homeStatusCheckingDescription => '正在确认监控状态';

  @override
  String get homeStatusIdleDescription => '没有开启的地点。开启地点后监控会开始';

  @override
  String get homeAudioHeadphonesDescription => '声音和振动会通过耳机传来';

  @override
  String get homeAudioVibrationOnlyDescription => '未连接耳机,仅通过振动提醒';

  @override
  String get homeStatusFixButton => '去检查权限';

  @override
  String get settingsVibrationPatternTitle => '振动模式';

  @override
  String get vibrationPatternTitle => '振动模式';

  @override
  String get vibrationPatternDescription =>
      '选择后会像真实提醒一样重复振动以便确认。选择其他项或关闭后会停止。振动强度设置也会一起生效。';

  @override
  String get vibrationPatternIosNote => '受 iOS 限制,应用不在前台时可能不会振动。';

  @override
  String get vibrationPatternFollowDefault => '跟随默认设置';

  @override
  String get vibrationPatternFollowDefaultHint => '使用设置中选择的振动模式';

  @override
  String get vibrationPatternStandard => '默认';

  @override
  String get vibrationPatternDoubleTap => '嗒嗒';

  @override
  String get vibrationPatternTripleTap => '嗒嗒嗒';

  @override
  String get vibrationPatternHeartbeat => '心跳';

  @override
  String get vibrationPatternLongShort => '长、短';

  @override
  String get vibrationPatternShortLong => '短、长';

  @override
  String get vibrationPatternSos => 'SOS';

  @override
  String get vibrationPatternRapid => '连击';

  @override
  String get vibrationPatternWave => '波浪';

  @override
  String get vibrationPatternCrescendo => '渐强';

  @override
  String get vibrationPatternKnock => '敲门';

  @override
  String get vibrationPatternWaltz => '华尔兹';

  @override
  String get vibrationPatternSiren => '警笛';

  @override
  String get vibrationPatternLongPulse => '长振一次';

  @override
  String get placeFormVibrationTitle => '振动';

  @override
  String get placeFormVibrationPatternLabel => '振动模式';

  @override
  String get proRowVibrationPattern => '振动模式';

  @override
  String proValueAllPatterns(int count) {
    return '$count 种';
  }

  @override
  String get proLockedVibrationPatterns => '全部振动模式';

  @override
  String get vibrationPatternDone => '完成';

  @override
  String get proValueDefaultPattern => '仅默认';

  @override
  String get settingsHistoryTitle => '提醒记录';

  @override
  String get historyTitle => '提醒记录';

  @override
  String get historyEmpty => '还没有响过的提醒';

  @override
  String get historyRetentionNote => '本机只保存最近 90 天的记录';

  @override
  String get historyArrived => '到达';

  @override
  String get historyDeparted => '出发';

  @override
  String get historyDeletedPlace => '已删除的地点';

  @override
  String get historyToday => '今天';

  @override
  String get historyYesterday => '昨天';

  @override
  String historyDate(int month, int day) {
    return '$month月$day日';
  }

  @override
  String get historyAllPlaces => '全部';

  @override
  String historySummaryTitle(int days) {
    return '最近 $days 天';
  }

  @override
  String get historyArrivalCountTitle => '到达提醒';

  @override
  String get historyDepartureCountTitle => '出发提醒';

  @override
  String get historyTopPlaceTitle => '最常响的地点';

  @override
  String historyCount(int count) {
    return '$count 次';
  }

  @override
  String get proRowHistory => '提醒记录';

  @override
  String get proValueRecentHistory => '最近 3 条';

  @override
  String get proValueFullHistory => '90 天 + 摘要';

  @override
  String get proLockedHistory => '全部记录和摘要';

  @override
  String get autoBackupTitle => '自动备份';

  @override
  String get autoBackupDescription =>
      '每次更改地点时，都会在所选文件夹中重新写入备份文件。选择 iCloud 云盘等位置，删除应用后也会保留。';

  @override
  String get autoBackupDescriptionAndroid =>
      '在所选文件夹中创建 EarLocAlert 文件夹，每次更改地点时都会重新写入其中的备份文件。推荐选择“Documents”文件夹。删除应用后也会保留。';

  @override
  String get autoBackupOff => '关闭 · 选择文件夹即可开启';

  @override
  String autoBackupOnNever(String folder) {
    return '$folder · 尚未备份';
  }

  @override
  String autoBackupOnLast(String folder, String time) {
    return '$folder · 上次 $time';
  }

  @override
  String get autoBackupFolderTitle => '备份文件夹';

  @override
  String get autoBackupNoFolder => '未选择';

  @override
  String get autoBackupLastTitle => '上次备份';

  @override
  String get autoBackupNever => '暂无';

  @override
  String get autoBackupRestoreHint =>
      '恢复时，在“导入地点”中选择 earlocalert-places-auto.json 文件即可。';

  @override
  String get autoBackupChooseFolder => '选择文件夹';

  @override
  String get autoBackupNow => '立即备份';

  @override
  String get autoBackupTurnOff => '关闭自动备份';

  @override
  String get autoBackupDone => '已备份';

  @override
  String get autoBackupFailed => '备份失败，请重新选择文件夹';

  @override
  String get routineTitle => '例程';

  @override
  String get routineDescription => '把一起使用的地点（如通勤路线）分成一组，就能在主屏幕一次开启或关闭。';

  @override
  String get routineAdd => '新建例程';

  @override
  String get routineManage => '管理';

  @override
  String get routineHomeHint => '把地点分成一组，一次开关';

  @override
  String get routineNoPlaces => '无地点';

  @override
  String routinePlaceCount(int count) {
    return '$count 个地点';
  }

  @override
  String get routineExclusiveShort => '关闭其他';

  @override
  String get routineExampleCommute => '通勤';

  @override
  String get routineExampleHome => '回家路';

  @override
  String get routineNewTitle => '新建例程';

  @override
  String get routineEditTitle => '编辑例程';

  @override
  String get routineNameLabel => '名称';

  @override
  String get routineNameRequired => '请输入名称';

  @override
  String get routinePlacesRequired => '请至少选择一个地点';

  @override
  String get routineSaveFailed => '保存失败，请重试';

  @override
  String get routineExclusiveTitle => '开启时关闭其他地点';

  @override
  String get routineExclusiveSubtitle => '像通勤模式一样，只让此例程的地点提醒';

  @override
  String routinePlacesHeader(int count) {
    return '选择地点（已选 $count 个）';
  }

  @override
  String get routineNoPlacesYet => '还没有添加地点，请先添加地点。';

  @override
  String get routineSave => '保存';

  @override
  String get routineDelete => '删除例程';

  @override
  String get routineDeleteTitle => '要删除此例程吗？';

  @override
  String get routineDeleteBody => '其中的地点不会被删除。';

  @override
  String get routineCancel => '取消';

  @override
  String get proRowRoutines => '例程';

  @override
  String get proLockedRoutines => '用例程分组地点';

  @override
  String get coachMarkStatusTitle => '查看是否正在监测';

  @override
  String get coachMarkStatusBody => '图标显示是否正在监测、耳机是否已连接。点按可查看详情';

  @override
  String get coachMarkAddTitle => '添加地点';

  @override
  String get coachMarkAddBody => '在地图上选好位置,再设置半径和提醒时机(到达或离开)';

  @override
  String get coachMarkSheetTitle => '管理已添加的地点';

  @override
  String get coachMarkSheetBody => '用开关启用或关闭地点,点按即可编辑。向上拖动可查看完整列表';

  @override
  String get coachMarkNext => '下一步';

  @override
  String get coachMarkDone => '开始使用';

  @override
  String get coachMarkSkip => '跳过';

  @override
  String coachMarkStepCounter(int current, int total) {
    return '$current / $total';
  }

  @override
  String get settingsCoachMarkTitle => '重新查看使用指南';

  @override
  String get cloudSyncTitle => 'Google 云端硬盘同步';

  @override
  String get cloudSyncDescription =>
      '将地点保存到您的 Google 账号。重新安装应用，或在其他手机（包括 iPhone）上连接同一账号，地点就会恢复。';

  @override
  String get cloudSyncPrivacyNote => '仅保存在您云端硬盘中本应用的专用空间，不会查看您的其他文件。';

  @override
  String get cloudSyncOff => '已关闭 · 连接 Google 账号即可开启';

  @override
  String cloudSyncOnNever(String account) {
    return '$account · 尚未同步';
  }

  @override
  String cloudSyncOnLast(String account, String time) {
    return '$account · 上次 $time';
  }

  @override
  String get cloudSyncAccountTitle => '账号';

  @override
  String get cloudSyncLastTitle => '上次同步';

  @override
  String get cloudSyncNever => '暂无';

  @override
  String get cloudSyncConnect => '连接 Google 账号';

  @override
  String get cloudSyncNow => '立即同步';

  @override
  String get cloudSyncDisconnect => '断开连接';

  @override
  String get cloudSyncDisconnectDeleteTitle => '也要删除云端硬盘中保存的地点吗？';

  @override
  String get cloudSyncDisconnectKeep => '保留';

  @override
  String get cloudSyncDisconnectDelete => '删除';

  @override
  String get cloudSyncDeleteFailedTitle => '无法删除云端硬盘中的数据';

  @override
  String get cloudSyncDeleteFailedMessage => '连接仍然保留。请检查网络连接后重试';

  @override
  String get cloudSyncDeleteClose => '关闭';

  @override
  String get cloudSyncDone => '已同步';

  @override
  String get cloudSyncFailed => '无法同步，请检查网络连接';

  @override
  String get cloudSyncConnectFailed => '无法连接 Google 账号';

  @override
  String get cloudSyncNewerVersion => '更新应用后即可同步';

  @override
  String get cloudSyncImportTitle => '要恢复地点吗？';

  @override
  String cloudSyncImportMessage(int count, String device, String date) {
    return '云端硬盘中有 $count 个地点（$device，$date 保存）';
  }

  @override
  String get cloudSyncImportConfirm => '恢复';

  @override
  String get cloudSyncImportLater => '稍后';

  @override
  String get devToolsTitle => '开发者工具';

  @override
  String get devToolsDescription => '仅限测试版本。强制值会在重启应用后关闭';

  @override
  String get devToolsOpen => '打开开发者工具';

  @override
  String get devToolsTabPlan => '等级';

  @override
  String get devToolsTabSituation => '场景';

  @override
  String get devToolsTabDiagnostics => '诊断';

  @override
  String get devToolsProSection => '强制等级';

  @override
  String get devToolsProActual => '跟随实际值';

  @override
  String get devToolsProForceFree => '以免费版查看';

  @override
  String get devToolsProForcePro => '以Pro版查看';

  @override
  String get devToolsProStored => '已保存的等级';

  @override
  String get devToolsProShown => '当前画面等级';

  @override
  String get devToolsProFree => '免费';

  @override
  String get devToolsProPro => 'Pro';

  @override
  String get devToolsPlaceLimit => '地点上限';

  @override
  String get devToolsPurchaseOrder => '购买订单号';

  @override
  String get devToolsNone => '无';

  @override
  String get devToolsAlertSection => '提醒测试';

  @override
  String get devToolsAlertArrive => '立即响起到达提醒';

  @override
  String get devToolsAlertLeave => '立即响起离开提醒';

  @override
  String get devToolsAlertSubtitle => '使用第一个地点走真实提醒流程';

  @override
  String get devToolsAlertQueued => '提醒将在3秒内响起';

  @override
  String get devToolsAlertNoPlace => '请先添加地点';

  @override
  String get devToolsAdSection => '广告';

  @override
  String get devToolsAdShowNow => '立即显示插页广告';

  @override
  String get devToolsAdNotReady => '广告尚未加载';

  @override
  String get devToolsAdReset => '重置广告频率记录';

  @override
  String get devToolsReviewSection => '评价请求';

  @override
  String get devToolsReviewReset => '重置评价请求条件';

  @override
  String get devToolsReviewRequest => '立即请求评价窗口';

  @override
  String get devToolsReviewRequestFailed => '无法显示评价窗口。可能仅在从商店安装的应用中显示';

  @override
  String get devToolsOnboardingSection => '初始状态';

  @override
  String get devToolsOnboardingReplay => '重新查看引导';

  @override
  String get devToolsDone => '已完成';

  @override
  String get devToolsBuildSection => '构建';

  @override
  String get devToolsBuildFlavor => '构建类型';

  @override
  String get devToolsBuildVersion => '版本';

  @override
  String get devToolsAdUnit => '广告单元';

  @override
  String get devToolsAdUnitTest => '测试';

  @override
  String get devToolsAdUnitLive => '正式';

  @override
  String get devToolsWatchSection => '监控·同步';

  @override
  String get devToolsGeofenceResync => '重新注册地理围栏';

  @override
  String get devToolsCloudSyncNow => '立即同步云端硬盘';

  @override
  String devToolsCloudSyncResult(String outcome) {
    return '同步结果: $outcome';
  }

  @override
  String get devToolsCopyState => '复制全部状态';

  @override
  String get devToolsCopied => '已复制';

  @override
  String get devToolsOpenDiagnostics => '打开诊断记录';

  @override
  String devToolsFailed(String error) {
    return '失败: $error';
  }

  @override
  String get onboardingChecklistTitle => '为了到站时叫醒你\n请开启以下权限';

  @override
  String get onboardingChecklistSubtitle => '即使关闭应用，到达下车地点时也会振动提醒。';

  @override
  String get onboardingRowLocation => '位置';

  @override
  String get onboardingRowLocationWhy => '在地图上选择下车地点并显示当前位置。';

  @override
  String get onboardingRowBackground => '位置 · 始终允许';

  @override
  String get onboardingRowBackgroundWhy => '关闭应用时也要察觉到站，需要此权限。';

  @override
  String get onboardingRowNotification => '通知';

  @override
  String get onboardingRowNotificationWhy => '到达或离开时显示提醒。';

  @override
  String get onboardingRowBattery => '省电时也准时提醒';

  @override
  String get onboardingRowBatteryWhy => '手机省电时也不会让提醒延迟。';

  @override
  String get onboardingRowOverlay => '使用其他应用时也能';

  @override
  String get onboardingRowOverlayWhy => '看视频时也会显示提醒画面。';

  @override
  String get onboardingRowFullScreen => '屏幕关闭时也能';

  @override
  String get onboardingRowFullScreenWhy => '用覆盖锁屏的提醒叫醒你。';

  @override
  String get onboardingOptionalHeader => '更可靠地接收 · 可选';

  @override
  String get onboardingAllow => '允许';

  @override
  String get onboardingAllowed => '已允许';

  @override
  String get onboardingOpenSettings => '打开设置';

  @override
  String get onboardingTagSettings => '在设置中';

  @override
  String get onboardingNext => '下一步';

  @override
  String get onboardingGuideLocation => '请先允许位置权限，在地图上选择下车地点时会用到。';

  @override
  String get onboardingGuideBackgroundAndroid =>
      '接下来是始终允许。在设置中选择“始终允许”后返回，会自动确认。';

  @override
  String get onboardingGuideBackgroundIos => '接下来是始终允许。弹出提示时请点按“更改为始终允许”。';

  @override
  String get onboardingGuideNotification => '接下来是通知，到站时用来提醒你。';

  @override
  String get onboardingGuideBlocked => '有权限已关闭，请点按“打开设置”手动开启。';

  @override
  String get onboardingGuideDone => '必需权限已全部开启，请点按“下一步”。';

  @override
  String get onboardingSceneLocation => '在地图上标记下车地点';

  @override
  String get onboardingSceneBackground => '手机放在口袋里，到站也会振动';

  @override
  String get onboardingSceneNotification => '到站时会这样提醒你';

  @override
  String get onboardingReadyTitle => '准备好了';

  @override
  String get onboardingReadyBody => '现在只要选一个下车地点，到达时就会振动叫醒你。';

  @override
  String get onboardingReadyAddPlace => '选择第一个地点';

  @override
  String get onboardingReadyLater => '稍后再说';

  @override
  String get onboardingGuideBattery => '最后是电池项目，弹出提示时请点按“允许”。';

  @override
  String get onboardingSceneBattery => '手机休眠时也会准时叫醒你';

  @override
  String get placeFormSoundToggle => '播放声音';

  @override
  String get historyEmptyDetail => '到达或离开地点后会记录在这里。';

  @override
  String get diagnosticsEmptyDetail => '重新打开应用或开始监测后就会出现记录。';

  @override
  String get routineEmptyTitle => '还没有例程';

  @override
  String get commonRetry => '重试';

  @override
  String get commonClearSearch => '清除搜索';

  @override
  String get placeFormRepeatTitle => '提醒次数';

  @override
  String get placeFormRepeatAlways => '每次';

  @override
  String get placeFormRepeatOnce => '仅一次';

  @override
  String get placeRingsOnceInfo => '仅提醒一次';

  @override
  String get placeRungDoneInfo => '已提醒 · 重新开启';

  @override
  String get settingsAccentTitle => '强调色';

  @override
  String get accentSheetHint => '用于选中状态。提醒界面始终为薄荷色';

  @override
  String get accentMint => '薄荷绿';

  @override
  String get accentBlue => '蓝色';

  @override
  String get accentPurple => '紫色';

  @override
  String get accentPink => '粉色';

  @override
  String get accentOrange => '橙色';

  @override
  String get proRowRingsOnce => '仅响一次';

  @override
  String get proRowAccent => '强调色';

  @override
  String get proValueDefaultAccent => '薄荷绿';

  @override
  String proValueColorCount(int count) {
    return '$count种';
  }

  @override
  String get btDeviceQuestionTitle => '这是你的耳机吗？';

  @override
  String get btDeviceQuestionBody => '耳机会播放提示音，音箱只会振动。';

  @override
  String get btDeviceEarphone => '是我的耳机';

  @override
  String get btDeviceSpeaker => '是音箱';

  @override
  String get btDeviceSilentUnknown => '不确定是否为耳机，因此没有播放声音';

  @override
  String get btDeviceSilentSpeaker => '该设备登记为音箱，因此没有播放声音';

  @override
  String get btDeviceRegister => '登记为我的耳机';

  @override
  String get btDevicesTitle => '蓝牙音频设备';

  @override
  String get btDevicesEmpty => '连接蓝牙设备后打开应用，就会显示在这里';

  @override
  String get btDeviceUnnamed => '未命名设备';

  @override
  String snoozeButton(int minutes) {
    return '$minutes分钟后再叫醒我';
  }

  @override
  String snoozeButtonLast(int minutes) {
    return '$minutes分钟后再叫醒我（最后一次）';
  }

  @override
  String snoozeCountdown(String time) {
    return '$time后再次叫醒您';
  }

  @override
  String snoozeWaitingBody(int minutes) {
    return '$minutes分钟后再次叫醒您';
  }

  @override
  String get snoozeMissed => '您错过了再次叫醒';

  @override
  String get snoozeMayMiss => '应用关闭后只会通知一次，可能会错过';

  @override
  String get snoozeSettingTitle => '再次叫醒时间';

  @override
  String get snoozeSettingHint => '用于到达提醒上的按钮';

  @override
  String snoozeMinutesOption(int minutes) {
    return '$minutes分钟';
  }

  @override
  String get snoozeFailed => '未能设置再次叫醒';

  @override
  String get snoozeDelivered => '到了再次叫醒的时间';

  @override
  String get settingsShareAppTitle => '推荐给朋友';

  @override
  String get shareAppIntroduction => '到达下车地点时，这款应用会通过耳机或振动提醒你。';
}
