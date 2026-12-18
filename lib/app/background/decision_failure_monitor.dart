import '../../core/diagnostics/diagnostics.dart';
import 'decision_failure_streak_store.dart';

/// 판정 성공·실패를 세어 연속 실패가 임계에 닿으면 사용자에게 알린다 (#429)
///
/// 실패 3회 연속 > 시스템 알림 1건 (성공으로 지워질 때까지 다시 내지 않음).
/// 어떤 예외도 밖으로 던지지 않는다 — 판정 경로를 막으면 안 된다.
class DecisionFailureMonitor {
  DecisionFailureMonitor({
    required DecisionFailureStreakStore store,
    required Future<void> Function() notifyUser,
  }) : _store = store,
       _notifyUser = notifyUser;

  final DecisionFailureStreakStore _store;
  final Future<void> Function() _notifyUser;

  // 실패 기록이 없다고 확인된 상태 > 성공마다 저장소를 건드리지 않음
  bool _isRecordKnownEmpty = false;

  // 기록은 도착한 순서대로 하나씩 (읽고 쓰는 사이에 다른 기록이 끼면 횟수가 유실됨)
  Future<void> _lastOperation = Future<void>.value();

  Future<void> _enqueue(Future<void> Function() operation) {
    final next = _lastOperation.then((_) => operation());
    _lastOperation = next.catchError((Object _) {});
    return next;
  }

  /// 판정이 예외 없이 끝남: 남은 실패 기록을 지운다
  Future<void> onDecisionSucceeded() => _enqueue(_clearRecord);

  /// 판정이 예외로 끝남: 연속 실패를 늘리고 임계에 닿으면 알림 1건
  Future<void> onDecisionFailed() => _enqueue(_recordFailure);

  Future<void> _clearRecord() async {
    if (_isRecordKnownEmpty) return;
    try {
      final before = await _store.read();
      if (before.hasAnyRecord) {
        await _store.recordSuccess();
        Diagnostics.log(
          'engine',
          'decision failure cleared streak=${before.consecutiveFailureCount} '
              'restarts=${before.restartAttemptCount}',
        );
      }
      _isRecordKnownEmpty = true;
    } on Object catch (error) {
      Diagnostics.log('engine', 'decision failure clear failed error=$error');
    }
  }

  Future<void> _recordFailure() async {
    _isRecordKnownEmpty = false;
    try {
      final status = await _store.recordFailure();
      Diagnostics.log(
        'engine',
        'decision failure streak=${status.consecutiveFailureCount}',
      );
      if (!status.isFailing || status.hasNotifiedUser) return;
      // 알림이 나간 뒤에 기록한다 — 알림이 실패하면 다음 실패에서 다시 시도
      await _notifyUser();
      await _store.markNotified();
      Diagnostics.log(
        'engine',
        'decision failure notified streak=${status.consecutiveFailureCount}',
      );
    } on Object catch (error) {
      Diagnostics.log('engine', 'decision failure record failed error=$error');
    }
  }
}
