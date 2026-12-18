// 알림 판정이 3회 연속 실패하면 사용자에게 알린다 (#429).
// 저장소 집계, 알림 1건 제한, 성공 시 자동 해제, 판정 경로에 주입한 실패까지 점검.
import 'package:ear_loc_alert/app/background/decision_failure_monitor.dart';
import 'package:ear_loc_alert/app/background/decision_failure_status.dart';
import 'package:ear_loc_alert/app/background/decision_failure_streak_store.dart';
import 'package:ear_loc_alert/app/background/geofence_background_processor.dart';
import 'package:ear_loc_alert/app/background/pending_alert.dart';
import 'package:ear_loc_alert/app/background/pending_alert_store.dart';
import 'package:ear_loc_alert/app/background/watch_engine_host.dart';
import 'package:ear_loc_alert/features/geofence/domain/geofence_event.dart';
import 'package:ear_loc_alert/features/geofence/domain/position_sample.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 판정이 항상 예외로 끝나는 처리기 (DB·파일 어디서든 실패한 상황을 대신함)
class _AlwaysFailingProcessor implements GeofenceBackgroundProcessor {
  bool shouldFail = true;

  @override
  Future<PendingAlert?> handlePosition({required PositionSample sample}) async {
    if (shouldFail) throw StateError('forced failure');
    return null;
  }

  @override
  Future<PendingAlert?> handleTransition({
    required String placeId,
    required GeofenceEventType eventType,
    double? latitude,
    double? longitude,
  }) async {
    if (shouldFail) throw StateError('forced failure');
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('저장소', () {
    test('연속 실패가 3회에 닿아야 동작 안 함으로 본다', () async {
      final store = DecisionFailureStreakStore();

      await store.recordFailure();
      final second = await store.recordFailure();
      expect(second.isFailing, isFalse);
      final third = await store.recordFailure();

      expect(third.consecutiveFailureCount, decisionFailureThreshold);
      expect(third.isFailing, isTrue);
    });

    test('성공하면 실패·알림·다시 켠 기록이 모두 지워진다', () async {
      final store = DecisionFailureStreakStore();
      await store.recordFailure();
      await store.markNotified();
      await store.recordRestart();

      await store.recordSuccess();

      expect(await store.read(), DecisionFailureStatus.none);
    });

    test('다시 켠 뒤 실패가 3회 이어지면 문제 신고를 보여준다', () async {
      final store = DecisionFailureStreakStore();
      for (var i = 0; i < 3; i++) {
        await store.recordFailure();
      }
      final restarted = await store.recordRestart();
      expect(restarted.consecutiveFailureCount, 0);
      expect(restarted.isFailing, isFalse);
      expect(restarted.shouldOfferProblemReport, isFalse);

      for (var i = 0; i < 3; i++) {
        await store.recordFailure();
      }

      final status = await store.read();
      expect(status.isFailing, isTrue);
      expect(status.shouldOfferProblemReport, isTrue);
    });

    test('다시 켜기는 알림 이력을 지우지 않는다 (같은 구간에서 알림 중복 방지)', () async {
      final store = DecisionFailureStreakStore();
      await store.markNotified();

      final status = await store.recordRestart();

      expect(status.hasNotifiedUser, isTrue);
    });
  });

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

    test('2회 실패 뒤 성공하면 연속이 끊겨 알림이 없다', () async {
      var notifiedCount = 0;
      final store = DecisionFailureStreakStore();
      final monitor = DecisionFailureMonitor(
        store: store,
        notifyUser: () async => notifiedCount++,
      );

      await monitor.onDecisionFailed();
      await monitor.onDecisionFailed();
      await monitor.onDecisionSucceeded();
      await monitor.onDecisionFailed();
      await monitor.onDecisionFailed();

      expect(notifiedCount, 0);
      expect((await store.read()).consecutiveFailureCount, 2);
    });

    test('성공으로 지워진 뒤 다시 3회 실패하면 알림이 다시 나간다', () async {
      var notifiedCount = 0;
      final monitor = DecisionFailureMonitor(
        store: DecisionFailureStreakStore(),
        notifyUser: () async => notifiedCount++,
      );

      for (var i = 0; i < 3; i++) {
        await monitor.onDecisionFailed();
      }
      await monitor.onDecisionSucceeded();
      for (var i = 0; i < 3; i++) {
        await monitor.onDecisionFailed();
      }

      expect(notifiedCount, 2);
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

  group('판정 경로 실패 주입', () {
    test('판정이 3번 실패하면 알림 요청 1건, 판정 결과는 알림 없음', () async {
      var notifiedCount = 0;
      final store = DecisionFailureStreakStore();
      final host = WatchEngineHost(
        processor: _AlwaysFailingProcessor(),
        store: PendingAlertStore(),
        failureMonitor: DecisionFailureMonitor(
          store: store,
          notifyUser: () async => notifiedCount++,
        ),
      );

      for (var i = 0; i < 3; i++) {
        final decision = await host.onOsTransition(
          placeId: 'station',
          entered: true,
        );
        expect(decision.shouldAlert, isFalse);
      }
      await _settle();

      expect(notifiedCount, 1);
      expect((await store.read()).isFailing, isTrue);
    });

    test('디버그 주입 스위치가 켜지면 정상 처리기도 실패로 센다', () async {
      var isForced = true;
      final store = DecisionFailureStreakStore();
      final host = WatchEngineHost(
        processor: _AlwaysFailingProcessor()..shouldFail = false,
        store: PendingAlertStore(),
        failureMonitor: DecisionFailureMonitor(
          store: store,
          notifyUser: () async {},
        ),
        isFailureForcedForDebug: () async => isForced,
      );

      for (var i = 0; i < 3; i++) {
        await host.onOsTransition(placeId: 'station', entered: true);
      }
      await _settle();
      expect((await store.read()).isFailing, isTrue);

      // 스위치를 끄면 다음 성공 판정이 기록을 지운다
      isForced = false;
      await host.onOsTransition(placeId: 'station', entered: true);
      await _settle();
      expect(await store.read(), DecisionFailureStatus.none);
    });
  });
}
