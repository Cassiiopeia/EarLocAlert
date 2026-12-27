import 'package:flutter/services.dart';

import 'alert_watch_service.dart';
import '../../core/diagnostics/diagnostics.dart';
import '../../core/platform/channel_names.dart';

/// [AlertWatchService] 의 네이티브 구현 (이슈 #74)
///
/// **어떤 호출도 예외를 올리지 않는다.** 서비스를 못 띄우는 것은 알림이
/// 약해지는 일이지 앱이 멈출 일이 아니다 — 지오펜스 등록과 포그라운드
/// 알림 세션은 이것 없이도 그대로 동작한다.
class AlertWatchChannel implements AlertWatchService {
  const AlertWatchChannel();

  static const _channel = MethodChannel(ChannelNames.alertWindow);

  @override
  Future<void> startWatching() => _invoke('startWatch');

  @override
  Future<void> stopWatching() => _invoke('stopWatch');

  @override
  Future<void> stopNativeAlert() => _invoke('stopAlert');

  /// 네이티브가 지금 알림을 울리고 있는가 (이슈 #130).
  ///
  /// **앱이 죽었다 살아나면 Dart 세션은 사라지지만 감시 서비스는 살아
  /// 있다.** 그 상태를 모르면 진동이 계속되는데 끌 화면이 없다.
  ///
  /// 확인에 실패하면 `false` 로 본다 — 울리지 않는데 정리를 시도하는 것은
  /// 무해하지만, 그 반대로 틀리면 멀쩡한 알림을 꺼버린다.
  @override
  Future<bool> isAlerting() async {
    try {
      return await _channel.invokeMethod<bool>('isAlerting') ?? false;
    } on MissingPluginException {
      return false;
    } on Object catch (error) {
      Diagnostics.log('watch', 'is alerting check failed error=$error');
      return false;
    }
  }

  /// 지오펜스에 필요한 위치 권한 상태 (BackgroundLocationGuard.Access 이름, 못 읽으면 null)
  Future<String?> readLocationAccess() async {
    try {
      return await _channel.invokeMethod<String>('locationAccess');
    } on MissingPluginException {
      return null;
    } on Object catch (error) {
      Diagnostics.log('watch', 'location access read failed error=$error');
      return null;
    }
  }

  @override
  Future<void> syncGeofences(List<Map<String, Object?>> geofences) =>
      _invoke('syncGeofences', {'geofences': geofences});

  Future<void> _invoke(String method, [Object? arguments]) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // iOS 에는 채널 자체가 없다 — 정상 경로라 기록하지 않음
    } on Object catch (error) {
      // Android 서비스 승격 실패도 여기로 온다
      Diagnostics.log(
        'watch',
        'channel call failed method=$method error=$error',
      );
    }
  }
}
