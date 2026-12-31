/// 예약 결과
enum SnoozeOutcome { scheduled, failed, dismissedMeanwhile, unavailable }

/// 시각이 지난 iPhone 예약의 네이티브 상태 (Swift `snoozeState` 가 돌려주는 이름)
enum SnoozeNativeState {
  /// 아직 울리기 전
  pending,

  /// AlarmKit 알람이 울리는 중
  alerting,

  /// AlarmKit 알람이 울렸고 지금 없음 = 잠금 화면에서 끔
  stopped,

  /// 예약 알림이 전달돼 알림 센터에 있음
  delivered,

  /// 예약 알림이 전달된 뒤 눌렀거나 지움
  cleared,
  unknown,
}

/// 시각이 지난 예약 처리: 첫 알람처럼 울림 · 화면만 · 기록만 지움
enum SnoozeDueAction { ring, showOnly, forget }
