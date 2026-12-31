import 'dart:io';

import 'package:flutter/services.dart';

import '../../core/diagnostics/diagnostics.dart';
import '../../core/platform/channel_names.dart';
import '../../features/alert/domain/vibration_intensity.dart';
import '../../features/alert/domain/vibration_waveform.dart';
import 'snooze_record.dart';
import 'snooze_state.dart';

/// 앱이 죽어도 남는 예약 (#562). 어떤 호출도 던지지 않음
abstract interface class SnoozePlatform {
  /// 네이티브가 예약을 마쳤으면 true
  Future<bool> schedule(SnoozeRecord record, SnoozePlatformRequest request);

  Future<void> cancel();

  /// iPhone 예약의 지금 상태
  Future<SnoozeNativeState> state();

  /// iPhone 앱이 뒤에 있는가. 아이콘으로 막 켠 앱은 false
  Future<bool> isInBackground();
}

/// 네이티브에 함께 넘기는 값: 문구(앱 언어)와 진동(첫 알람과 같은 계산)
class SnoozePlatformRequest {
  const SnoozePlatformRequest({
    required this.title,
    required this.waitingText,
    required this.missedText,
    required this.stopLabel,
    required this.openLabel,
    required this.alarmTitle,
    required this.intensity,
    required this.pattern,
  });

  final String title;
  final String waitingText;
  final String missedText;
  final String stopLabel;
  final String openLabel;
  final String alarmTitle;
  final VibrationIntensity intensity;
  final VibrationPattern pattern;
}

/// Android: 감시 서비스 · iOS: AlarmKit 또는 예약 알림
class ChannelSnoozePlatform implements SnoozePlatform {
  const ChannelSnoozePlatform();

  static const _androidChannel = MethodChannel(ChannelNames.alertWindow);
  static const _iosChannel = MethodChannel(ChannelNames.arrivalAlarm);

  MethodChannel get _channel => Platform.isIOS ? _iosChannel : _androidChannel;

  @override
  Future<bool> schedule(
    SnoozeRecord record,
    SnoozePlatformRequest request,
  ) async {
    final waveform = VibrationWaveform.build(
      request.pattern,
      request.intensity,
    );
    return _invoke('scheduleSnooze', {
      'dueAtMs': record.dueAt.millisecondsSinceEpoch,
      'placeId': record.alert.placeId,
      'placeName': record.alert.placeName,
      'direction': record.alert.direction.name,
      'soundEnabled': record.alert.soundEnabled,
      'vibrationAmplitude': request.intensity.amplitude,
      'vibrationPulseMs': request.intensity.pulseMs,
      'vibrationTimings': waveform?.timingsMs ?? const <int>[],
      'vibrationAmplitudes': waveform?.amplitudes ?? const <int>[],
      'title': request.title,
      'waitingText': request.waitingText,
      'missedText': request.missedText,
      'stopLabel': request.stopLabel,
      'openLabel': request.openLabel,
      'alarmTitle': request.alarmTitle,
    });
  }

  @override
  Future<void> cancel() async {
    await _invoke('cancelSnooze');
  }

  @override
  Future<SnoozeNativeState> state() async {
    try {
      final name = await _iosChannel.invokeMethod<String>('snoozeState');
      return SnoozeNativeState.values.asNameMap()[name] ??
          SnoozeNativeState.unknown;
    } on Object catch (error) {
      Diagnostics.log('snooze', 'state read failed $error');
      return SnoozeNativeState.unknown;
    }
  }

  @override
  Future<bool> isInBackground() async {
    try {
      return await _iosChannel.invokeMethod<bool>('isInBackground') ?? true;
    } on Object catch (error) {
      // 모르면 뒤에 있는 것으로 보고 울림
      Diagnostics.log('snooze', 'app state read failed $error');
      return true;
    }
  }

  // 예약은 네이티브가 true 를 답해야 성공
  Future<bool> _invoke(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<bool>(method, arguments) ?? false;
    } on Object catch (error) {
      Diagnostics.log('snooze', 'channel failed method=$method error=$error');
      return false;
    }
  }
}
