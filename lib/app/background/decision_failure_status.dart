/// 연속 판정 실패가 이 횟수에 닿으면 "알림이 동작하지 않음"으로 본다 (#429)
const int decisionFailureThreshold = 3;

/// 판정 실패 상태: 연속 실패 횟수, 사용자에게 알린 이력, 다시 켠 횟수
///
/// 감시 엔진(백그라운드)이 쓰고 홈 화면이 읽는다 — 두 isolate 사이의 값이다.
class DecisionFailureStatus {
  const DecisionFailureStatus({
    this.consecutiveFailureCount = 0,
    this.hasNotifiedUser = false,
    this.restartAttemptCount = 0,
  });

  /// 실패 기록 없음
  static const none = DecisionFailureStatus();

  /// 성공 없이 이어진 판정 실패 횟수
  final int consecutiveFailureCount;

  /// 이번 실패 구간에서 시스템 알림을 이미 냈는가 (성공하면 지워짐)
  final bool hasNotifiedUser;

  /// 실패 구간에서 사용자가 "다시 켜기"를 누른 횟수 (성공하면 지워짐)
  final int restartAttemptCount;

  /// 알림이 동작하지 않는 상태인가
  bool get isFailing => consecutiveFailureCount >= decisionFailureThreshold;

  /// 다시 켰는데도 실패가 이어져 "문제 신고"를 보여줄 상태인가
  bool get shouldOfferProblemReport => isFailing && restartAttemptCount > 0;

  /// 지울 기록이 하나라도 있는가
  bool get hasAnyRecord =>
      consecutiveFailureCount > 0 || hasNotifiedUser || restartAttemptCount > 0;

  @override
  bool operator ==(Object other) =>
      other is DecisionFailureStatus &&
      other.consecutiveFailureCount == consecutiveFailureCount &&
      other.hasNotifiedUser == hasNotifiedUser &&
      other.restartAttemptCount == restartAttemptCount;

  @override
  int get hashCode => Object.hash(
    consecutiveFailureCount,
    hasNotifiedUser,
    restartAttemptCount,
  );
}
