import 'dart:async';

import '../../core/diagnostics/diagnostics.dart';
import '../../core/domain/alert_direction.dart';
import '../../core/domain/alert_schedule.dart';
import '../../features/geofence/domain/alert_suppression.dart';
import '../../features/geofence/domain/geofence_evaluation.dart';
import '../../features/geofence/domain/geofence_evaluator.dart';
import '../../features/geofence/domain/geofence_event.dart';
import '../../features/geofence/domain/geofence_event_repository.dart';
import '../../features/geofence/domain/geofence_state.dart';
import '../../features/geofence/domain/geofence_state_repository.dart';
import '../../features/geofence/domain/geofence_target.dart';
import '../../features/geofence/domain/position_plausibility.dart';
import '../../features/geofence/domain/position_sample.dart';
import '../../features/places/domain/alert_place.dart';
import '../../features/places/domain/place_repository.dart';
import '../alert_place_geofence_target.dart';
import 'background_alert_port.dart';
import 'pending_alert.dart';

/// 백그라운드 지오펜스 이벤트 조율 (이슈 #63, #93)
///
/// feature 간 협력은 app 계층이 조율한다 (docs/02-ARCHITECTURE.md 규칙 1) —
/// geofence 판정 결과를 places 정보와 합쳐 알림 여부를 정하는 것이 이
/// 클래스다. 플랫폼 API 를 직접 부르지 않아 전체 흐름이 실기기 없이
/// 테스트된다.
///
/// **진입점이 셋이고 그 뒤는 하나다** (이슈 #93):
///
/// | 진입점 | 입력 | 알림 발행 | 쓰는 곳 |
/// |---|---|---|---|
/// | [handle] | OS 전이 | 한다 | 기존 백그라운드 콜백 (iOS) |
/// | [handleTransition] | OS 전이 | 안 한다 | 감시 서비스 폴백 경로 |
/// | [handlePosition] | 좌표 측정 | 안 한다 | 감시 서비스 정밀 모드 |
///
/// 판정 이후(알림 판단·이력 기록)는 [_decide]·[_commit] 으로
/// 모인다. 이 부분을 복제하면 경로마다 규칙이 어긋나 한쪽에서만 울리거나
/// 두 번 울린다.
class GeofenceBackgroundProcessor {
  GeofenceBackgroundProcessor({
    required PlaceRepository places,
    required GeofenceStateRepository states,
    required GeofenceEventRepository events,
    required GeofenceEvaluator evaluator,
    required BackgroundAlertPort alertPort,
    required String Function() idGenerator,
    required DateTime Function() clock,
    Future<void> Function(String placeId)? markRung,
  }) : _markRung = markRung,
       _places = places,
       _states = states,
       _events = events,
       _evaluator = evaluator,
       _alertPort = alertPort,
       _idGenerator = idGenerator,
       _clock = clock;

  final PlaceRepository _places;
  final GeofenceStateRepository _states;
  final GeofenceEventRepository _events;
  final GeofenceEvaluator _evaluator;
  final BackgroundAlertPort _alertPort;
  final String Function() _idGenerator;

  /// 한 번만 장소를 끄는 쓰기 출구 (#328). 판정 저장소는 읽기 전용이라 따로 받음
  final Future<void> Function(String placeId)? _markRung;

  /// 판정을 직렬화한다 (이슈 #131).
  ///
  /// **OS 전이와 정밀 측정이 같은 순간에 도착한다.** 실기기 로그에서
  /// 0.5ms 차이로 둘 다 `outside → inside` 를 봤고, 각각 알림을 냈다 —
  /// 앞엣것이 상태를 저장하기 전에 뒤엣것이 읽었기 때문이다.
  ///
  /// 로거가 쓰는 것과 같은 방식이다. 판정은 "직전 상태"에 의존하므로
  /// 겹쳐 돌면 그 전제가 깨진다.
  Future<void> _queue = Future.value();

  /// 마지막 정밀 측정 (이슈 #131).
  ///
  /// **OS 전이가 튄 좌표인지 가릴 유일한 기준이다.** 감시 엔진이 살아
  /// 있는 동안만 유지되며, 프로세스가 새로 뜨면 비어 있다 — 그때는
  /// 검증을 건너뛴다. 근거 없이 막으면 진짜 도착을 놓친다.
  PositionSample? _lastSample;

  /// 거부된 측정이 이어진 구간의 시작과 마지막 (#448)
  PositionSample? _rejectedRunStart;
  PositionSample? _lastRejected;

  /// 거부된 측정을 새 기준으로 받아들이기까지의 시간
  static const Duration _baselineRecoveryAfter = Duration(seconds: 30);
  final DateTime Function() _clock;

  /// OS 지오펜스 이벤트 하나를 처리하고 **알림까지 발행한다.**
  ///
  /// [latitude]/[longitude] 는 이벤트 시점 기기 좌표 — Android 만 주고
  /// 그마저 null 일 수 있다. 없으면 이력에 장소 중심 좌표를 대신 남긴다.
  Future<void> handle({
    required String placeId,
    required GeofenceEventType eventType,
    double? latitude,
    double? longitude,
  }) async {
    final alert = await handleTransition(
      placeId: placeId,
      eventType: eventType,
      latitude: latitude,
      longitude: longitude,
    );
    if (alert == null) return;
    await _alertPort.notify(alert);
  }

  /// OS 지오펜스 전이를 판정하고 알림 후보를 돌려준다 (이슈 #93).
  ///
  /// [handle] 과 달리 **알림을 발행하지 않는다** — 발행 주체가 네이티브
  /// 감시 서비스이기 때문이다. 판정 규칙은 완전히 같다.
  Future<PendingAlert?> handleTransition({
    required String placeId,
    required GeofenceEventType eventType,
    double? latitude,
    double? longitude,
    double? accuracyMeters,
    double? confirmedLatitude,
    double? confirmedLongitude,
    double? confirmedAccuracyMeters,
  }) {
    return _serialize(
      () => _handleTransitionLocked(
        placeId: placeId,
        eventType: eventType,
        latitude: latitude,
        longitude: longitude,
        accuracyMeters: accuracyMeters,
        confirmedLatitude: confirmedLatitude,
        confirmedLongitude: confirmedLongitude,
        confirmedAccuracyMeters: confirmedAccuracyMeters,
      ),
    );
  }

  Future<PendingAlert?> _handleTransitionLocked({
    required String placeId,
    required GeofenceEventType eventType,
    double? latitude,
    double? longitude,
    double? accuracyMeters,
    double? confirmedLatitude,
    double? confirmedLongitude,
    double? confirmedAccuracyMeters,
  }) async {
    final place = await _places.findById(placeId);
    if (place == null) {
      // 삭제된 장소의 이벤트가 뒤늦게 도착했다 — 상태만 정리하고 끝낸다.
      // OS 등록 해제는 다음 포그라운드 동기화가 처리한다.
      await _states.remove(placeId);
      Diagnostics.log(
        'engine',
        'decision place=$placeId -> no_alert '
            '(reason=${AlertSuppression.placeNotFound.label})',
      );
      return null;
    }

    // 거친 진입 좌표 (#516): 추가 측정이 있으면 그 위치로, 없으면 오차 원이 반경에 닿고
    // 직전 측정에서 갈 수 있는 거리일 때만 받음. 상태는 바꾸지 않고 버림
    if (eventType == GeofenceEventType.entered &&
        latitude != null &&
        longitude != null &&
        accuracyMeters != null &&
        accuracyMeters > place.radiusMeters) {
      final isConfirmed =
          confirmedLatitude != null &&
          confirmedLongitude != null &&
          confirmedAccuracyMeters != null &&
          confirmedAccuracyMeters <= place.radiusMeters;
      if (isConfirmed) {
        latitude = confirmedLatitude;
        longitude = confirmedLongitude;
        accuracyMeters = confirmedAccuracyMeters;
      }
      final isTouching = isErrorCircleTouching(
        latitude: latitude,
        longitude: longitude,
        accuracyMeters: accuracyMeters,
        centerLatitude: place.latitude,
        centerLongitude: place.longitude,
        radiusMeters: place.radiusMeters,
      );
      final isReachable =
          isConfirmed ||
          isPlausibleMove(
            from: _lastSample,
            latitude: place.latitude,
            longitude: place.longitude,
            at: _clock().toUtc(),
            accuracyMeters: place.radiusMeters.toDouble(),
          );
      if (!isTouching || !isReachable) {
        Diagnostics.log(
          'engine',
          'decision place=$placeId -> no_alert (reason=coarse_enter '
              'confirmed=$isConfirmed touching=$isTouching reachable=$isReachable)',
        );
        return null;
      }
    }

    // **좌표가 튀었는지 먼저 본다** (이슈 #131).
    //
    // 정밀 경로는 정확도가 나쁘면 판정을 미루는데 OS 전이 경로에는 그
    // 검증이 없었다. 그래서 1km 떨어진 가짜 좌표로 도착 알림이 나갔다 —
    // 정확도(44m)는 멀쩡했고 좌표 자체가 순간이동했다.
    if (latitude != null && longitude != null) {
      final speed = speedKmhFrom(
        from: _lastSample,
        latitude: latitude,
        longitude: longitude,
        at: _clock().toUtc(),
        // 거친 좌표는 그 오차만큼 이동으로 치지 않음: 진짜 도착을 버리면 OS 가 다시 안 보냄 (#516)
        accuracyMeters: accuracyMeters,
      );
      if (speed != null && speed > maxPlausibleSpeedKmh) {
        Diagnostics.log(
          'engine',
          'decision place=$placeId -> no_alert '
              '(reason=${AlertSuppression.implausibleJump.label} '
              '${speed.toStringAsFixed(0)}km/h)',
        );
        // **상태도 바꾸지 않는다.** 가짜 좌표로 inside 가 되면 다음 진짜
        // 진입이 "이미 안에 있음"으로 걸러진다
        return null;
      }
    } else {
      // iOS 전이는 좌표 없이 온다 — 위치 튐 판정을 할 수 없고 CoreLocation 의
      // 영역 판정에 맡긴다. 건너뛴 사실을 남겨야 오알림을 추적할 수 있다 (이슈 #219)
      Diagnostics.log(
        'engine',
        'jump check skipped place=$placeId reason=no_coordinates',
      );
    }

    final current = await _states.stateOf(placeId);
    final evaluation = _evaluator.evaluateOsTransition(
      current: current,
      eventType: eventType,
    );

    // 상태 저장이 먼저다 — 이후 단계가 실패해도 다음 판정의 기준은 맞아야
    // 하고, 재부팅 후에도 살아 있어야 한다 (docs/03-DOMAIN.md)
    // 비활성 장소는 제외 (정밀 경로와 같은 규칙) — 끈 직후 늦게 온 이벤트로
    // 상태가 잡히면 다시 켤 때 initialTrigger 와 만나 가짜 알림
    if (place.enabled) {
      await _states.updateState(placeId, evaluation.state);
      _logTransitionIfChanged(
        place: place,
        from: current,
        to: evaluation.state,
        latitude: latitude,
        longitude: longitude,
      );
    }

    final decision = _decide(
      place: place,
      target: place.toGeofenceTarget(),
      transition: evaluation.transition,
      latitude: latitude,
      longitude: longitude,
      // OS 이벤트는 드물게 온다 — 변화가 없어도 남길 값어치가 있다
      logQuietDecision: true,
    );
    if (decision == null) return null;
    await _commit(decision, isRung: decision.alert != null);
    return decision.alert;
  }

  /// 정밀 측정 하나로 모든 활성 장소를 판정한다 (이슈 #93).
  ///
  /// OS 전이 판정과 달리 **좌표가 입력이다.** 근접 반경 안에서 감시
  /// 서비스가 위치를 직접 받을 때 쓴다.
  ///
  /// 여러 장소가 동시에 전이할 수 있지만 **알림은 하나만 돌려준다** —
  /// 진동과 화면은 하나뿐이다. 장소 이름은 합쳐 보인다 ([_mergeSimultaneousAlerts]).
  Future<PendingAlert?> handlePosition({required PositionSample sample}) {
    return _serialize(() => _handlePositionLocked(sample: sample));
  }

  Future<PendingAlert?> _handlePositionLocked({
    required PositionSample sample,
  }) async {
    final places = await _places.findAll();
    final decisions = <_PlaceDecision>[];
    var inspected = 0;

    // **정밀 측정도 튈 수 있다** (이슈 #131). 실기기 로그에서 네이티브가
    // 같은 튄 좌표를 정밀 감시에도 넣었고, 두 경로가 함께 가짜 알림을 냈다.
    if (!isPlausibleMove(
          from: _lastSample,
          latitude: sample.latitude,
          longitude: sample.longitude,
          at: sample.timestamp,
          accuracyMeters: sample.accuracyMeters,
        ) &&
        !_isBaselineRecovered(sample)) {
      Diagnostics.log(
        'engine',
        'precise decision lat=${sample.latitude} lng=${sample.longitude} '
            'acc=${sample.accuracyMeters.toStringAsFixed(0)}m -> ignored '
            '(reason=${AlertSuppression.implausibleJump.label})',
      );
      // **기준을 갱신하지 않는다.** 튄 좌표를 기준으로 삼으면 다음
      // 진짜 좌표가 도리어 튐으로 걸린다
      return null;
    }
    _lastSample = sample;
    _rejectedRunStart = null;
    _lastRejected = null;

    for (final place in places) {
      // 비활성 장소는 상태도 건드리지 않는다 — 다시 켤 때 묵은 상태와
      // initialTrigger 가 만나 가짜 알림이 터지는 것을 막는다
      if (!place.enabled) continue;
      inspected++;

      final target = place.toGeofenceTarget();
      final current = await _states.stateOf(place.id);
      final evaluation = _evaluator.evaluate(
        target: target,
        current: current,
        sample: sample,
      );

      await _states.updateState(place.id, evaluation.state);
      _logTransitionIfChanged(
        place: place,
        from: current,
        to: evaluation.state,
        latitude: sample.latitude,
        longitude: sample.longitude,
        accuracyMeters: sample.accuracyMeters,
      );

      final decision = _decide(
        place: place,
        target: target,
        transition: evaluation.transition,
        latitude: sample.latitude,
        longitude: sample.longitude,
        accuracyMeters: sample.accuracyMeters,
        // **정밀 측정은 몇 초마다 온다.** 장소마다 "전이없음"을 남기면
        // 그것만으로 로그가 가득 차 정작 필요한 기록을 밀어낸다.
        // 변화가 없는 판정은 호출부가 한 줄로 요약한다 (이슈 #127).
        logQuietDecision: false,
      );
      if (decision != null) decisions.add(decision);
    }
    final alerts = [for (final decision in decisions) ?decision.alert];
    final firstAlert = _mergeSimultaneousAlerts(alerts);
    // 알림에 실린 장소만 "울림" 처리 (안 실린 장소는 켜 둠, #466)
    for (final decision in decisions) {
      await _commit(
        decision,
        isRung:
            decision.alert != null &&
            decision.alert!.direction == firstAlert?.direction,
      );
    }

    // **두 줄을 한 줄로 합친다** (이슈 #127). 예전에는 좌표(`위치 측정`)와
    // 결과(`판정 결과 알림 없음`)가 따로 나와, 정보는 적은데 자리는 두 배로
    // 먹었다. 알림이 났으면 그쪽 로그가 상세하므로 여기서는 생략한다.
    if (firstAlert == null) {
      Diagnostics.log(
        'engine',
        'precise decision lat=${sample.latitude} lng=${sample.longitude} '
            'acc=${sample.accuracyMeters.toStringAsFixed(0)}m '
            '-> no_alert (inspected $inspected places)',
      );
    }

    return firstAlert;
  }

  /// 튄 첫 측정이 기준이 된 경우의 복구 (#448)
  ///
  /// 거부된 측정끼리 서로 이어지며 [_baselineRecoveryAfter] 이상 계속되면 기준을 바꾼다.
  /// 몇 초 만에 되돌아가는 튐(#131)은 그대로 거부
  bool _isBaselineRecovered(PositionSample sample) {
    final previous = _lastRejected;
    _lastRejected = sample;
    final isSameRun =
        previous != null &&
        isPlausibleMove(
          from: previous,
          latitude: sample.latitude,
          longitude: sample.longitude,
          at: sample.timestamp,
          accuracyMeters: sample.accuracyMeters,
        );
    final runStart = isSameRun ? _rejectedRunStart : null;
    if (runStart == null) {
      _rejectedRunStart = sample;
      return false;
    }
    return sample.timestamp.difference(runStart.timestamp) >=
        _baselineRecoveryAfter;
  }

  /// 한 측정에서 여러 장소가 함께 전이한 경우: 진동·화면은 하나라 이름을 합침 (#448)
  ///
  /// 대표는 도착 알림 우선 (목록 순서), 같은 방향의 이름만 합침.
  /// 다른 방향은 울리지 않음: 이력 "알림" 제외, 한 번만 장소도 켜 둠 (#466)
  PendingAlert? _mergeSimultaneousAlerts(List<PendingAlert> alerts) {
    if (alerts.isEmpty) return null;
    final primary = alerts.firstWhere(
      (alert) => alert.direction == AlertDirection.enter,
      orElse: () => alerts.first,
    );
    final merged = alerts
        .where((alert) => alert.direction == primary.direction)
        .toList();
    if (merged.length == 1) return primary;
    Diagnostics.log(
      'engine',
      'alerts merged places=${merged.map((alert) => alert.placeId).join(",")}',
    );
    return primary.copyWith(
      placeName: merged.map((alert) => alert.placeName).join(', '),
      soundEnabled: merged.any((alert) => alert.soundEnabled),
    );
  }

  /// 전이 1건의 알림 필요 여부 판단 (저장은 [_commit])
  ///
  /// **세 진입점이 공유한다** — 여기를 복제하면 OS 경로와 정밀 경로의
  /// 규칙이 반드시 어긋난다.
  ///
  /// [accuracyMeters] 가 null 이면 OS 이벤트다. GPS 정확도가 없으므로
  /// 0(완벽)으로 오독되지 않게 -1 을 "정보 없음" 센티널로 쓴다.
  _PlaceDecision? _decide({
    required AlertPlace place,
    required GeofenceTarget target,
    required GeofenceTransition transition,
    double? latitude,
    double? longitude,
    double? accuracyMeters,

    /// 변화 없는 판정도 남길 것인가 (이슈 #127).
    ///
    /// OS 이벤트는 드물어서 남길 값어치가 있지만, 정밀 측정은 몇 초마다
    /// 오므로 "전이없음"까지 남기면 로그가 그것만으로 가득 찬다.
    required bool logQuietDecision,
  }) {
    // 같은 시계에서 갈린다 — **이력은 UTC, 스케줄 판정은 로컬.**
    // 스케줄은 "그곳의 아침 8시"라는 벽시계 규칙이라 UTC 로 판정하면
    // 시간대·서머타임에서 어긋난다 (이슈 #81).
    final now = _clock();

    // **왜 안 울렸는지가 이 앱에서 가장 자주 묻는 질문이다** (이슈 #127).
    // 여섯 가지 사유를 갈라 남긴다 — 특히 정확도 부족(deferred)은
    // "움직이지 않아서"와 구분되어야 한다.
    final suppression = suppressionOf(
      target: target,
      transition: transition,
      scheduleActive: isScheduleActive(target.schedules, now.toLocal()),
    );

    if (logQuietDecision || suppression != AlertSuppression.noTransition) {
      Diagnostics.log(
        'engine',
        formatDecision(
          placeId: place.id,
          placeName: place.name,
          transition: transition,
          suppression: suppression,
          direction: place.direction,
          accuracyMeters: accuracyMeters,
        ),
      );
    }

    if (transition != GeofenceTransition.entered &&
        transition != GeofenceTransition.exited) {
      return null;
    }

    final occurredAt = now.toUtc();
    final isEntered = transition == GeofenceTransition.entered;
    return _PlaceDecision(
      place: place,
      eventType: isEntered
          ? GeofenceEventType.entered
          : GeofenceEventType.exited,
      occurredAt: occurredAt,
      latitude: latitude ?? place.latitude,
      longitude: longitude ?? place.longitude,
      accuracyMeters: accuracyMeters ?? -1,
      alert: suppression != null
          ? null
          : PendingAlert(
              placeId: place.id,
              placeName: place.name,
              direction: isEntered ? AlertDirection.enter : AlertDirection.exit,
              soundEnabled: place.soundEnabled,
              occurredAt: occurredAt,
              sound: place.sound,
              vibrationPattern: place.vibrationPattern,
              // 알림 화면이 지도를 그리는 데 쓴다 (이슈 #142).
              // **측정된 내 좌표가 아니라 장소 좌표다** — 보여줄 것은
              // "어디에 도착했는가"이지 "내가 정확히 어디 서 있는가"가 아니다.
              latitude: place.latitude,
              longitude: place.longitude,
              radiusMeters: place.radiusMeters,
            ),
    );
  }

  /// 판단 결과 저장: 이력 기록 > 울린 한 번만 장소 끄기
  Future<void> _commit(_PlaceDecision decision, {required bool isRung}) async {
    // 이력 저장 (실패해도 알림은 그대로: 상태를 이미 갱신해 재판정이 없음, #446)
    try {
      await _events.record(
        GeofenceEvent(
          id: _idGenerator(),
          placeId: decision.place.id,
          type: decision.eventType,
          occurredAt: decision.occurredAt,
          latitude: decision.latitude,
          longitude: decision.longitude,
          accuracyMeters: decision.accuracyMeters,
          notified: isRung,
        ),
      );
    } on Object catch (error) {
      Diagnostics.log('engine', 'event record failed error=$error');
    }

    if (isRung && decision.place.ringsOnce) {
      await _disableRungPlace(decision.place.id);
    }
  }

  /// 한 번만 장소 끄기 (#328): 실패·지연해도 알림은 그대로
  Future<void> _disableRungPlace(String placeId) async {
    try {
      await _markRung?.call(placeId).timeout(const Duration(seconds: 2));
      Diagnostics.log('engine', 'once place disabled place=$placeId');
    } on Object catch (error) {
      Diagnostics.log('engine', 'once place disable failed error=$error');
    }
  }

  /// 상태가 실제로 바뀐 경우에만 남긴다 (이슈 #127).
  ///
  /// **전이는 사실이고 알림은 설정이다** (docs/03-DOMAIN.md). 알림이
  /// 안 나가도 전이는 일어났을 수 있으므로 판정과 따로 기록한다 —
  /// "반경에 들어온 것은 맞는데 왜 조용했나"를 가르는 단서다.
  void _logTransitionIfChanged({
    required AlertPlace place,
    required GeofenceState from,
    required GeofenceState to,
    double? latitude,
    double? longitude,
    double? accuracyMeters,
  }) {
    if (from == to) return;
    Diagnostics.log(
      'geofence',
      formatTransition(
        placeId: place.id,
        placeName: place.name,
        from: from,
        to: to,
        latitude: latitude,
        longitude: longitude,
        accuracyMeters: accuracyMeters,
      ),
    );
  }

  /// 앞선 판정이 끝난 뒤에 실행한다 (이슈 #131).
  ///
  /// 실패해도 큐가 끊기지 않는다 — 한 번의 판정 실패가 이후 모든 알림을
  /// 막으면 안 된다.
  Future<T> _serialize<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        completer.complete(await action());
      } on Object catch (error, stack) {
        completer.completeError(error, stack);
      }
    });
    return completer.future;
  }
}

/// 장소 1곳의 전이 판단 결과. [alert] 가 null 이면 억제된 전이
class _PlaceDecision {
  const _PlaceDecision({
    required this.place,
    required this.eventType,
    required this.occurredAt,
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.alert,
  });

  final AlertPlace place;
  final GeofenceEventType eventType;
  final DateTime occurredAt;
  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final PendingAlert? alert;
}
