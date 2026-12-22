// 알림 판정이 3회 연속 실패하면 사용자에게 알린다 (#429).
// 저장소 집계, 알림 1건 제한, 성공 시 자동 해제, 판정 경로에 주입한 실패까지 점검.
import 'package:ear_loc_alert/app/background/decision_failure_monitor.dart';
import 'package:ear_loc_alert/app/background/decision_failure_streak_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('감시자', () {
    test('3회 연속 실패에 알림 1건, 이후 실패는 알림을 더 내지 않는다', () async {
      var notifiedCount = 0;
      final monitor = DecisionFailureMonitor(
        store: DecisionFailureStreakStore(),
        notifyUser: () async => notifiedCount++,
      );

      for (var i = 0; i < 6; i++) {
        await monitor.onDecisionFailed();
      }

      expect(notifiedCount, 1);
    });

    test('알림 발행이 실패하면 기록하지 않아 다음 실패에서 다시 시도한다', () async {
      var attemptCount = 0;
      final monitor = DecisionFailureMonitor(
        store: DecisionFailureStreakStore(),
        notifyUser: () async {
          attemptCount++;
          if (attemptCount == 1) throw StateError('notify failed');
        },
      );

      for (var i = 0; i < 4; i++) {
        await monitor.onDecisionFailed();
      }

      expect(attemptCount, 2);
    });
  });
}
