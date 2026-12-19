import 'package:shared_preferences/shared_preferences.dart';

import 'decision_failure_status.dart';

/// 판정 실패 상태 저장소 (#429)
///
/// 감시 엔진 isolate 와 앱 isolate 가 같은 값을 보므로 읽기 전에 항상
/// `reload()` 한다 — 캐시를 믿으면 다른 isolate 가 쓴 값이 안 보인다.
class DecisionFailureStreakStore {
  // 연속 실패 횟수
  static const _keyFailureCount = 'decision_failure.consecutive_count';
  // 이번 실패 구간에서 시스템 알림을 냈는가
  static const _keyHasNotified = 'decision_failure.has_notified';
  // 이번 실패 구간에서 다시 켠 횟수
  static const _keyRestartAttempts = 'decision_failure.restart_attempts';

  Future<SharedPreferences> _freshPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return prefs;
  }

  DecisionFailureStatus _statusOf(SharedPreferences prefs) =>
      DecisionFailureStatus(
        consecutiveFailureCount: prefs.getInt(_keyFailureCount) ?? 0,
        hasNotifiedUser: prefs.getBool(_keyHasNotified) ?? false,
        restartAttemptCount: prefs.getInt(_keyRestartAttempts) ?? 0,
      );

  Future<DecisionFailureStatus> read() async =>
      _statusOf(await _freshPreferences());

  /// 판정 실패 1건 기록 > 늘어난 상태
  Future<DecisionFailureStatus> recordFailure() async {
    final prefs = await _freshPreferences();
    final failureCount = (prefs.getInt(_keyFailureCount) ?? 0) + 1;
    await prefs.setInt(_keyFailureCount, failureCount);
    return _statusOf(prefs);
  }

  /// 판정 성공: 실패 구간 기록을 모두 지움
  Future<void> recordSuccess() async {
    final prefs = await _freshPreferences();
    await prefs.remove(_keyFailureCount);
    await prefs.remove(_keyHasNotified);
    await prefs.remove(_keyRestartAttempts);
  }

  /// 시스템 알림을 냈다고 기록 (성공 전까지 다시 내지 않음)
  Future<void> markNotified() async {
    final prefs = await _freshPreferences();
    await prefs.setBool(_keyHasNotified, true);
  }

  /// 다시 켜기 기록: 연속 실패는 0 으로, 시도 횟수는 +1 (알림 이력은 유지)
  Future<DecisionFailureStatus> recordRestart() async {
    final prefs = await _freshPreferences();
    await prefs.setInt(_keyFailureCount, 0);
    await prefs.setInt(
      _keyRestartAttempts,
      (prefs.getInt(_keyRestartAttempts) ?? 0) + 1,
    );
    return _statusOf(prefs);
  }
}
