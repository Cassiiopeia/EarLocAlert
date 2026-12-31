/// 다시 깨우기 규칙 (#562)
abstract final class SnoozeRules {
  /// 고를 수 있는 시간 (분). 탄 채로 길게 두면 여러 정거장을 지남
  static const minuteOptions = [1, 2, 3, 5];
  static const defaultMinutes = 1;

  /// 한 번의 도착에 다시 깨우는 최대 횟수
  static const maximumCount = 3;
}
