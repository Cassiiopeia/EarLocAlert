import 'package:flutter/services.dart';

import '../core/diagnostics/diagnostics.dart';
import '../core/platform/channel_names.dart';
import 'background/decision_failure_streak_store.dart';

/// 알림 판정이 연속 실패했을 때 감시를 다시 켠다 (#429)
///
/// 다시 켜기: 감시 서비스 정지 > 잠시 대기 > 시작 (엔진과 DB 연결이 새로 만들어짐)
/// > 실패 기록에 다시 켠 횟수 +1. 알림을 눌러 앱이 열린 경우도 같은 길을 쓴다.
class DecisionFailureRecovery {
  DecisionFailureRecovery({
    DecisionFailureStreakStore? store,
    MethodChannel channel = const MethodChannel(ChannelNames.alertWindow),
  }) : _store = store ?? DecisionFailureStreakStore(),
       _channel = channel;

  final DecisionFailureStreakStore _store;
  final MethodChannel _channel;

  // 서비스가 내려간 뒤 다시 올리기까지 대기 (정지 신호가 시작보다 먼저 처리되게)
  static const _stopToStartGapMilliseconds = 600;

  /// 감시를 다시 켠다 > 성공 여부 (채널 호출이 예외 없이 끝났는가)
  Future<bool> restartWatching({required String reason}) async {
    Diagnostics.log('watch', 'restart requested reason=$reason');
    try {
      await _channel.invokeMethod<void>('stopWatch');
      await Future<void>.delayed(
        const Duration(milliseconds: _stopToStartGapMilliseconds),
      );
      await _channel.invokeMethod<void>('startWatch');
      final status = await _store.recordRestart();
      Diagnostics.log(
        'watch',
        'restart done reason=$reason restarts=${status.restartAttemptCount}',
      );
      return true;
    } on Object catch (error) {
      Diagnostics.log('watch', 'restart failed reason=$reason error=$error');
      return false;
    }
  }

  /// 알림을 눌러 열렸다면 실려 온 동작 이름 (한 번 읽으면 비워짐)
  Future<String?> consumeLaunchAction() async {
    try {
      return await _channel.invokeMethod<String>('consumeLaunchAction');
    } on MissingPluginException {
      // iOS 에는 이 채널이 없다 — 정상 경로
      return null;
    } on Object catch (error) {
      Diagnostics.log('watch', 'launch action read failed error=$error');
      return null;
    }
  }
}

/// 알림이 실어 보내는 동작 이름 (AlertWatchService.LAUNCH_ACTION_RESTART_WATCH 와 같은 값)
const launchActionRestartWatch = 'restart_watch';
