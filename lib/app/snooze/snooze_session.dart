import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/diagnostics/diagnostics.dart';
import '../../core/domain/alert_sound.dart';
import '../../core/domain/vibration_pattern.dart';
import '../../features/alert/data/alert_providers.dart';
import '../../features/alert/data/prefs_vibration_intensity_store.dart';
import '../../features/alert/data/prefs_vibration_pattern_store.dart';
import '../../features/alert/domain/alert_session.dart';
import '../../features/alert/presentation/alert_controller_provider.dart';
import '../../features/places/data/place_repository_provider.dart';
import '../../features/places/domain/alert_place.dart';
import '../arrival_alarm_providers.dart';
import '../background/pending_alert.dart';
import 'snooze_coordinator.dart';
import 'snooze_platform.dart';
import 'snooze_record.dart';
import 'snooze_state.dart';
import 'snooze_store.dart';

final snoozeStoreProvider = Provider<SnoozeStore>((ref) => SnoozeStore());

final snoozeSessionProvider = Provider<SnoozeSession>((ref) {
  final session = SnoozeSession(ref);
  ref.onDispose(session.dispose);
  return session;
});

/// 알림 화면이 읽는 문구 (앱 언어)
class SnoozeTexts {
  const SnoozeTexts({
    required this.arrivedLabel,
    required this.waitingText,
    required this.missedText,
    required this.stopLabel,
    required this.openLabel,
  });

  final String arrivedLabel;
  final String waitingText;
  final String missedText;
  final String stopLabel;
  final String openLabel;
}

/// 앱 isolate 의 다시 깨우기 (#562): 누름 > 예약, 끄기 > 취소, iPhone 은 시각 도래까지
class SnoozeSession {
  SnoozeSession(this._ref, {SnoozePlatform? platform})
    : _platform = platform ?? const ChannelSnoozePlatform();

  final Ref _ref;
  final SnoozePlatform _platform;

  /// 기다리는 예약 (화면이 읽음)
  final waiting = ValueNotifier<SnoozeRecord?>(null);

  /// 예약 알림으로 이미 알린 건 (iPhone): 진동 없이 화면만
  final delivered = ValueNotifier<SnoozeRecord?>(null);

  /// iPhone 에서 시각이 되면 부름: 첫 알람과 같은 전달 (app 이 넣음)
  Future<void> Function(PendingAlert alert)? deliver;

  Timer? _timer;
  StreamSubscription<List<AlertPlace>>? _placeChanges;

  static const _staleAfter = Duration(minutes: 1);
  // 장소 조회를 기다리는 한도: 그동안 알람이 계속 울림
  static const _placeLookupLimit = Duration(seconds: 1);
  // 두 번 누르면 횟수가 처음으로 돌아감
  bool _isScheduling = false;
  bool _isHandlingDue = false;

  late final _coordinator = SnoozeCoordinator(
    store: _ref.read(snoozeStoreProvider),
  );

  Future<int> countFor(String placeId) => _coordinator.countFor(placeId);

  /// N분 뒤를 예약하고 성공하면 지금 알람을 끔. 실패하면 알람은 계속 울림
  Future<SnoozeOutcome> snooze(
    AlertSession session,
    Future<SnoozeTexts> Function(int minutes) textsFor,
  ) async {
    if (_isScheduling) return SnoozeOutcome.unavailable;
    _isScheduling = true;
    try {
      return await _snooze(session, textsFor);
    } on Object catch (error) {
      // 값 읽기 실패: 아직 아무것도 끄지 않음
      Diagnostics.log('snooze', 'schedule failed $error');
      return SnoozeOutcome.failed;
    } finally {
      _isScheduling = false;
    }
  }

  Future<SnoozeOutcome> _snooze(
    AlertSession session,
    Future<SnoozeTexts> Function(int minutes) textsFor,
  ) async {
    // 필요한 값을 모두 읽은 뒤에 예약
    final place = await _findPlace(
      session.placeId,
    ).timeout(_placeLookupLimit, onTimeout: () => null);
    final record = await _coordinator.prepare(
      PendingAlert(
        placeId: session.placeId,
        placeName: session.placeName,
        direction: session.direction,
        soundEnabled: _ref.read(alertControllerProvider).currentSoundEnabled,
        occurredAt: DateTime.now().toUtc(),
        sound: place?.sound ?? AlertSound.fallback,
        vibrationPattern: place?.vibrationPattern,
        latitude: session.latitude,
        longitude: session.longitude,
        radiusMeters: session.radiusMeters,
      ),
    );
    if (record == null) return SnoozeOutcome.unavailable;
    final minutes = await _ref.read(snoozeStoreProvider).minutes();
    final texts = await textsFor(minutes);
    final request = SnoozePlatformRequest(
      title: record.alert.placeName,
      waitingText: texts.waitingText,
      missedText: texts.missedText,
      stopLabel: texts.stopLabel,
      openLabel: texts.openLabel,
      alarmTitle: '${record.alert.placeName} · ${texts.arrivedLabel}',
      intensity: await PrefsVibrationIntensityStore().intensity(),
      pattern: record.alert.vibrationPattern ?? await _defaultPattern(),
    );

    return _coordinator.commit(
      record,
      scheduleNative: () => _platform.schedule(record, request),
      cancelNative: _platform.cancel,
      isStillRinging: () =>
          _ref.read(alertControllerProvider).current?.placeId ==
          session.placeId,
      silence: () async {
        // 화면이 홈으로 넘어가지 않게 해제보다 먼저
        delivered.value = null;
        waiting.value = record;
        await _ref.read(activeAlertProvider.notifier).dismiss();
        _startTimer(record);
      },
    );
  }

  /// 끄기: 예약·횟수를 지움. 네이티브는 기다리는 예약이 있을 때만 건드림
  Future<void> cancel() async {
    final hadWaiting = await _coordinator.waiting() != null;
    _timer?.cancel();
    waiting.value = null;
    delivered.value = null;
    await _coordinator.clear();
    if (hadWaiting) await _platform.cancel();
  }

  /// 앱 시작·복귀: 저장된 예약을 다시 읽음. iPhone 은 지난 시각이면 바로 울림
  Future<void> restore() async {
    try {
      _watchPlaceRemoval();
      final record = await _coordinator.waiting();
      // Android 는 감시 서비스가 울림: 지난 예약은 화면에 남기지 않음 (저장 값은 둠)
      final isStale =
          record != null &&
          !Platform.isIOS &&
          DateTime.now().toUtc().difference(record.dueAt) > _staleAfter;
      waiting.value = isStale ? null : record;
      if (record == null) return;
      // iPhone: 지난 예약은 화면을 정하기 전에 바로 판단
      if (Platform.isIOS && !record.dueAt.isAfter(DateTime.now().toUtc())) {
        await _onDue();
      } else {
        _startTimer(record);
      }
    } on Object catch (error) {
      Diagnostics.log('snooze', 'restore failed $error');
    }
  }

  // 기다리는 장소가 지워지면 예약도 취소 (삭제 경로: 화면, 밀어 지우기, 클라우드 동기화)
  void _watchPlaceRemoval() {
    _placeChanges ??= _ref
        .read(placeRepositoryProvider)
        .watchAll()
        .listen(
          (places) => unawaited(_cancelIfPlaceRemoved(places)),
          onError: (Object error) =>
              Diagnostics.log('snooze', 'place watch failed $error'),
        );
  }

  Future<void> _cancelIfPlaceRemoved(List<AlertPlace> places) async {
    final record = await _coordinator.waiting();
    if (record == null) return;
    if (places.any((place) => place.id == record.alert.placeId)) return;
    Diagnostics.log('snooze', 'cancelled reason=place_removed');
    await cancel();
  }

  // Android 는 감시 서비스가 시각을 맡음
  void _startTimer(SnoozeRecord record) {
    if (!Platform.isIOS) return;
    _timer?.cancel();
    final delay = record.dueAt.difference(DateTime.now().toUtc());
    _timer = Timer(
      delay.isNegative ? Duration.zero : delay,
      () => unawaited(_onDue()),
    );
  }

  Future<void> _onDue() async {
    // 타이머와 앱 복귀가 함께 부를 수 있음
    if (_isHandlingDue) return;
    _isHandlingDue = true;
    try {
      await _handleDue();
    } finally {
      _isHandlingDue = false;
    }
  }

  Future<void> _handleDue() async {
    // 다른 알람이 울리는 중이면 이미 깨우는 중
    if (_ref.read(alertControllerProvider).current != null) {
      await cancel();
      return;
    }
    final record = await _coordinator.waiting();
    if (record == null) {
      waiting.value = null;
      return;
    }
    // 너무 늦게 살아남: 화면도 남기지 않음
    final late = DateTime.now().toUtc().difference(record.dueAt);
    if (late > SnoozeCoordinator.lateLimit) {
      await cancel();
      return;
    }
    final action = SnoozeCoordinator.judgeDue(
      await _platform.state(),
      // 아이콘으로 막 켠 앱은 Flutter 생명주기가 아직 resumed 가 아니라 네이티브에 물음
      isForeground: !await _platform.isInBackground(),
    );
    Diagnostics.log('snooze', 'due action=${action.name}');
    if (action != SnoozeDueAction.ring) {
      await cancel();
      if (action == SnoozeDueAction.showOnly) delivered.value = record;
      return;
    }
    final alert = await _coordinator.takeDue();
    waiting.value = null;
    // 예약 알람·알림을 걷고 앱 경로가 대신 울림
    await _platform.cancel();
    if (alert == null) return;
    try {
      await deliver?.call(alert);
    } on Object catch (error) {
      Diagnostics.log('snooze', 'deliver failed $error');
    }
  }

  /// iPhone 에서 앱이 죽으면 놓칠 수 있는가 (알람 권한 없음)
  Future<bool> mayMiss() async {
    if (!Platform.isIOS) return false;
    final status = await _ref.read(arrivalAlarmPlatformProvider).status();
    return !status.usable;
  }

  Future<AlertPlace?> _findPlace(String id) async {
    try {
      return await _ref.read(placeRepositoryProvider).findById(id);
    } on Object catch (error) {
      // 장소를 못 읽어도 기본음으로 예약
      Diagnostics.log('snooze', 'place lookup failed $error');
      return null;
    }
  }

  Future<VibrationPattern> _defaultPattern() async {
    try {
      return await PrefsVibrationPatternStore().pattern();
    } on Object catch (error) {
      Diagnostics.log('snooze', 'pattern lookup failed $error');
      return VibrationPattern.standard;
    }
  }

  void dispose() {
    _timer?.cancel();
    unawaited(_placeChanges?.cancel());
    waiting.dispose();
    delivered.dispose();
  }
}
