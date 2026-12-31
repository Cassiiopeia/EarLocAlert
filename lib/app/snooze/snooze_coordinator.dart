import '../../core/diagnostics/diagnostics.dart';
import '../../core/diagnostics/log_format.dart';
import '../../features/alert/domain/snooze_rules.dart';
import '../background/pending_alert.dart';
import 'snooze_record.dart';
import 'snooze_state.dart';
import 'snooze_store.dart';

/// 다시 깨우기 판단 (#562): 예약 > (시각 도래) 첫 알람과 같은 PendingAlert 로 되돌림
///
/// 첫 알람 경로는 건드리지 않음. 플랫폼 예약은 부르는 쪽이 함께 함
class SnoozeCoordinator {
  SnoozeCoordinator({required SnoozeStore store, DateTime Function()? now})
    : _store = store,
      _now = now ?? (() => DateTime.now().toUtc());

  final SnoozeStore _store;
  final DateTime Function() _now;

  /// 늦게 살아났을 때(재부팅 등) 이 안이면 바로 울림, 넘으면 놓침
  static const lateLimit = Duration(minutes: 30);

  // 다시 울린 뒤 이 안에 누르면 같은 도착으로 셈
  static const _sameArrivalWindow = Duration(minutes: 10);

  /// 네이티브 예약 답을 기다리는 한도: 그동안 알람은 계속 울림
  static const nativeReplyLimit = Duration(seconds: 3);

  // 네이티브 타이머가 조금 일찍 부르는 오차
  static const _earlyTolerance = Duration(seconds: 5);

  /// 이 도착에서 지금까지 다시 깨운 횟수
  Future<int> countFor(String placeId) async {
    final record = await _store.record();
    final firedAt = record?.firedAt;
    if (record == null || firedAt == null) return 0;
    if (record.alert.placeId != placeId) return 0;
    return _now().difference(firedAt) <= _sameArrivalWindow ? record.count : 0;
  }

  /// 예약할 기록을 만듦 (저장 전). 횟수를 다 썼으면 null
  Future<SnoozeRecord?> prepare(PendingAlert alert) async {
    final count = await countFor(alert.placeId) + 1;
    if (count > SnoozeRules.maximumCount) return null;
    final minutes = await _store.minutes();
    return SnoozeRecord(
      alert: alert,
      count: count,
      dueAt: _now().add(Duration(minutes: minutes)),
    );
  }

  /// 네이티브 예약 성공 > 기록 저장 > 지금 알람 끄기. 실패하면 알람은 계속 울리고 기록은 그대로
  ///
  /// [isStillRinging] false = 기다리는 사이 사용자가 끔: 방금 건 예약을 걷음
  Future<SnoozeOutcome> commit(
    SnoozeRecord record, {
    required Future<bool> Function() scheduleNative,
    required Future<void> Function() cancelNative,
    required bool Function() isStillRinging,
    required Future<void> Function() silence,
  }) async {
    var isScheduled = false;
    try {
      isScheduled = await scheduleNative().timeout(nativeReplyLimit);
    } on Object catch (error) {
      Diagnostics.log('snooze', 'native schedule failed $error');
    }
    if (!isStillRinging()) {
      await cancelNative();
      return SnoozeOutcome.dismissedMeanwhile;
    }
    if (!isScheduled) {
      // 답이 늦게 온 성공이 남지 않게 걷음
      await cancelNative();
      return SnoozeOutcome.failed;
    }
    await _store.saveRecord(record);
    Diagnostics.log(
      'snooze',
      'scheduled place=${shortId(record.alert.placeId)} count=${record.count}',
    );
    await silence();
    return SnoozeOutcome.scheduled;
  }

  /// 시각이 지난 예약을 iPhone 에서 어떻게 할지: 앱이 죽은 사이 끈 것은 다시 울리지 않음
  static SnoozeDueAction judgeDue(
    SnoozeNativeState state, {
    required bool isForeground,
  }) => switch (state) {
    SnoozeNativeState.stopped => SnoozeDueAction.forget,
    // 예약 알림이 이미 전달됨: 앱을 열 때는 다시 진동하지 않고 화면만
    SnoozeNativeState.delivered =>
      isForeground ? SnoozeDueAction.showOnly : SnoozeDueAction.ring,
    SnoozeNativeState.cleared => SnoozeDueAction.showOnly,
    // 울리는 중이면 앱이 이어받음. 모르면 울리는 쪽
    SnoozeNativeState.alerting ||
    SnoozeNativeState.pending ||
    SnoozeNativeState.unknown => SnoozeDueAction.ring,
  };

  /// 기다리는 예약
  Future<SnoozeRecord?> waiting() async {
    final record = await _store.record();
    return record != null && record.isWaiting ? record : null;
  }

  /// 시각이 된 예약을 한 번만 꺼냄. 아직이거나 없거나 너무 늦었으면 null
  Future<PendingAlert?> takeDue() async {
    final record = await waiting();
    if (record == null) return null;
    final now = _now();
    if (now.isBefore(record.dueAt.subtract(_earlyTolerance))) return null;
    if (now.difference(record.dueAt) > lateLimit) {
      await _store.clearRecord();
      Diagnostics.log(
        'snooze',
        'missed place=${shortId(record.alert.placeId)} reason=too_late',
      );
      return null;
    }
    await _store.saveRecord(record.fired(now));
    Diagnostics.log(
      'snooze',
      'due place=${shortId(record.alert.placeId)} count=${record.count}',
    );
    return record.alert.copyWith(occurredAt: now);
  }

  /// 끄기: 예약과 횟수를 지움
  Future<void> clear() => _store.clearRecord();
}
