import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/diagnostics/diagnostics.dart';
import '../features/alert/domain/vibration_check.dart';
import '../features/alert/presentation/vibration_check_provider.dart';
import '../features/permission/domain/ios_notification_settings.dart';
import '../features/permission/data/ios_notification_settings_provider.dart';
import 'arrival_alarm_providers.dart';
import 'background/arrival_alarm_channel.dart';
import 'background/ios_watch_channel.dart';
import 'reliability_gap.dart';

part 'ios_alert_readiness.g.dart';

/// iOS 에서 도착을 놓치게 만드는 설정을 고른다 (이슈 #237).
///
/// **막는 것만 고른다.** 사용자가 바로 고칠 수 있고, 고치지 않으면 도착이 그냥
/// 지나가는 것만 홈 경고에 올린다:
/// - 알림이 허용되지 않았다
/// - 잠금 화면 표시가 꺼졌다 (알림이 막혔으면 그쪽이 먼저라 겹쳐 올리지 않는다)
/// - 잠금 화면 알람을 거부했다 (iOS 26+ 에서만 있다)
/// - 진동 시험에서 느껴지지 않았다고 답했다
/// - **진동 시험을 아직 한 번도 안 했다** (이슈 #250)
/// - 위치가 "항상"이 아니거나 "정확한 위치"가 꺼졌다 (#516)
///
/// 시간 민감 알림이 꺼진 것은 올리지 않는다 — 앱에 그 권한(entitlement)이 아직 없어
/// 사용자가 켤 수도 없다. 기록만 남긴다.
///
/// **모르는 값은 막힌 것이 아니다** — 읽지 못했다고 경고부터 띄우지 않는다 (#142 QA).
/// 다만 **진동은 예외다.** iPhone 의 진동 설정(햅틱, 손쉬운 사용, 집중 모드)은 앱이
/// 읽을 수 없고, 이 앱은 진동이 곧 알림이다. 도착해도 아무 느낌이 없었던 사용자가
/// 실기기에서 나왔는데 홈은 "감시 중"으로만 보였다 — 시험 전까지는 확인을 권한다.
List<ReliabilityGap> iosAlertGaps({
  required IosNotificationSettings? notifications,
  required ArrivalAlarmStatus? alarm,
  required VibrationCheckResult? vibration,
  ({String? authorization, String? accuracy})? location,
}) {
  final notificationsBlocked = notifications?.isBlocked ?? false;
  final authorization = location?.authorization;
  return [
    // 위치가 먼저: 이것이 빠지면 도착 자체를 모른다
    if (location?.accuracy == 'reduced') ReliabilityGap.preciseLocation,
    if (authorization == 'when_in_use' ||
        authorization == 'denied' ||
        authorization == 'restricted')
      ReliabilityGap.alwaysLocation,
    if (notificationsBlocked) ReliabilityGap.notifications,
    if (!notificationsBlocked &&
        notifications?.lockScreen == IosNotificationSetting.disabled)
      ReliabilityGap.lockScreen,
    if (alarm != null &&
        alarm.supported &&
        alarm.authorization == ArrivalAlarmAuthorization.denied)
      ReliabilityGap.lockScreenAlarm,
    // 시험 안 함(null)과 "느껴지지 않음"을 같은 항목으로 올린다 — 해야 할 일이 같다
    if (vibration == null || !vibration.felt) ReliabilityGap.vibration,
  ];
}

/// 마지막으로 남긴 iOS 알림 설정 줄 — 바뀐 경우에만 남긴다 (#146 과 같은 이유)
String? _lastLoggedSettings;

/// iOS 에서 도착을 놓치게 만드는 항목들 (이슈 #237). iOS 가 아니면 늘 비어 있다.
///
/// 앱이 전면으로 돌아올 때 [iosNotificationSettingsProvider] 와
/// [arrivalAlarmStatusProvider] 를 무효화하면 다시 계산된다.
@riverpod
Future<List<ReliabilityGap>> iosAlertReadiness(Ref ref) async {
  if (!Platform.isIOS) return const [];

  final notifications = await ref.watch(iosNotificationSettingsProvider.future);
  ArrivalAlarmStatus? alarm;
  try {
    alarm = await ref.watch(arrivalAlarmStatusProvider.future);
  } on Object catch (error) {
    Diagnostics.log('readiness', 'alarm status read failed error=$error');
    alarm = null;
  }
  VibrationCheckResult? vibration;
  try {
    vibration = await ref.watch(vibrationCheckProvider.future);
  } on Object catch (error) {
    Diagnostics.log('readiness', 'vibration check read failed error=$error');
    vibration = null;
  }

  // 알림 설정과 함께 다시 읽힘 (설정에서 돌아오면 위 provider 를 무효화)
  final location = await const IosWatchChannel().readAccess();

  // 읽을 수 있는 값을 한 줄에 전부 남긴다 — "왜 잠금 화면에 아무것도 안 떴나"는
  // 이 줄 없이는 가릴 수 없다
  final line =
      'ios notification settings '
      'auth=${notifications?.authorization.name ?? "none"} '
      'lock_screen=${notifications?.lockScreen.name ?? "none"} '
      'alert=${notifications?.alert.name ?? "none"} '
      'notification_center=${notifications?.notificationCenter.name ?? "none"} '
      'sound=${notifications?.sound.name ?? "none"} '
      'time_sensitive=${notifications?.timeSensitive.name ?? "none"} '
      'alarm=${alarm?.authorization.name ?? "none"} '
      'vibration_felt=${vibration?.felt.toString() ?? "untested"} '
      'location_auth=${location.authorization ?? "none"} '
      'location_accuracy=${location.accuracy ?? "none"}';
  if (line != _lastLoggedSettings) {
    _lastLoggedSettings = line;
    Diagnostics.log('permission', line);
  }

  return iosAlertGaps(
    notifications: notifications,
    alarm: alarm,
    vibration: vibration,
    location: location,
  );
}
