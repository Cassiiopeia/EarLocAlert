import 'dart:async';

import '../../../core/diagnostics/diagnostics.dart';
import '../../../core/domain/alert_direction.dart';
import 'alert_effects.dart';
import 'alert_request.dart';
import 'alert_strings.dart';
import 'alert_session.dart';
import 'audio_route.dart';
import 'vibration_intensity.dart';
import 'vibration_waveform.dart';

// 요청 값은 alert_request.dart 에 있음 — 이 파일을 import 하던 곳이 그대로 쓰게 다시 내보냄
export 'alert_request.dart';

/// 알림 발화·해제 조율 (docs/03-DOMAIN.md 규칙 4·5)
///
/// **플랫폼 API 를 직접 부르지 않는다.** 전부 인터페이스 뒤에 있어
/// 실기기 없이 흐름 전체를 테스트할 수 있다.
class AlertController {
  AlertController({
    required VibrationService vibration,
    required AlertSoundService sound,
    required AlertNotifier notifier,
    required AudioRouteDecider routeDecider,
    required AlertVolumeStore volumeStore,
    required SystemVolumeService systemVolume,
    VibrationIntensityStore? vibrationStore,
    VibrationPatternStore? vibrationPatternStore,
    bool Function()? needsSilentKeepAlive,
  }) : _needsSilentKeepAlive = needsSilentKeepAlive ?? (() => false),
       _vibration = vibration,
       _sound = sound,
       _notifier = notifier,
       _routeDecider = routeDecider,
       _volumeStore = volumeStore,
       _systemVolume = systemVolume,
       _vibrationStore = vibrationStore,
       _vibrationPatternStore = vibrationPatternStore;

  final VibrationService _vibration;

  /// 소리 없이 울리는 세션이 무음 재생으로 오디오 세션을 붙들어야 하는가
  /// (이슈 #241). iOS 백그라운드에서만 true — 그래야 진동 요청이 무시되지 않는다
  final bool Function() _needsSilentKeepAlive;
  final AlertSoundService _sound;
  final AlertNotifier _notifier;
  final AudioRouteDecider _routeDecider;
  final AlertVolumeStore _volumeStore;
  final SystemVolumeService _systemVolume;

  /// 진동 세기 설정 (이슈 #103).
  ///
  /// 없으면 기본 세기로 돈다 — 설정 하나를 못 읽었다고 알림이 멎으면 안
  /// 된다. 기존 테스트가 이 인자 없이 컨트롤러를 만들 수 있게도 한다.
  final VibrationIntensityStore? _vibrationStore;

  /// 기본 진동 패턴 설정 (#311). 없거나 못 읽으면 기본 진동
  final VibrationPatternStore? _vibrationPatternStore;

  AlertSession? _current;
  final List<AlertRequest> _queue = [];

  // 지금 세션의 요청과 거기에 실린 장소들 (#516)
  AlertRequest? _currentRequest;
  final Set<String> _ringingPlaceIds = {};
  final _sessionChanges = StreamController<AlertSession?>.broadcast();

  /// 세션 토큰. 재생 결과가 늦게 도착했을 때 이미 해제된 세션을
  /// 되살리지 않도록 구분한다.
  int _sessionToken = 0;

  /// 지금 울리고 있는 알림. 없으면 null
  AlertSession? get current => _current;

  /// 세션 변화 스트림.
  ///
  /// 오디오 경로는 발화 직후 확정되지 않을 수 있어(재생이 늦게 실패)
  /// 화면이 이것을 구독해 표시를 갱신한다.
  Stream<AlertSession?> get sessionChanges => _sessionChanges.stream;

  /// 마지막 발화에서 소리 재생이 실패했는가
  bool get lastSoundFailed => _lastSoundFailed;
  bool _lastSoundFailed = false;

  /// 해제를 기다리는 다른 장소의 알림 수
  int get queuedCount => _queue.length;

  /// 지금 세션의 오디오 판정 결과 (이슈 #233).
  ///
  /// 앱이 화면 없이 세션을 시작했을 때 "이어폰으로 울렸는가"를 한 줄로 남기려고
  /// 연다. 판정 전에 해제됐거나 세션이 없으면 null 이다. **실패하지 않는다.**
  Future<AudioRoute?> get audioDecision => _audioDecision ?? Future.value();
  Future<AudioRoute?>? _audioDecision;

  /// 알림을 발화한다.
  ///
  /// 규칙 4 — 이미 울리고 있으면:
  /// - **같은 장소**의 이벤트는 무시한다
  /// - **다른 장소**는 그 장소로 바꿔 다시 울린다 (#516). 지금 있는 곳이 새 장소다
  ///   - 방향이 같으면 이름을 함께 보인다
  ///   - 방향이 다르면 앞 알림은 대기열에 넣고 해제 뒤에 다시 보인다
  ///
  /// 알림 두 개가 동시에 진동·소리를 내지는 않는다 — 앞의 것을 멈추고 새로 건다.
  Future<AlertSession?> fire(
    AlertRequest request, {
    required Duration vibrationInterval,
  }) async {
    final active = _current;
    if (active != null) {
      final isAlreadyShown =
          _ringingPlaceIds.contains(request.placeId) ||
          _queue.any((queued) => queued.placeId == request.placeId);
      if (isAlreadyShown) {
        Diagnostics.log(
          'alert',
          'duplicate fire for the same place ignored place=${request.placeName}',
        );
        return null;
      }
      return _switchTo(request, vibrationInterval: vibrationInterval);
    }
    _ringingPlaceIds
      ..clear()
      ..add(request.placeId);
    return _start(request, vibrationInterval: vibrationInterval);
  }

  /// 울리는 중에 다른 장소에 닿음: 앞의 진동·소리를 멈추고 새 장소로 다시 울림 (#516)
  Future<AlertSession> _switchTo(
    AlertRequest request, {
    required Duration vibrationInterval,
  }) async {
    final previous = _currentRequest!;
    final isSameDirection = previous.direction == request.direction;
    final next = isSameDirection ? request.joinedWith(previous) : request;
    if (!isSameDirection) {
      _queue.add(previous);
      _ringingPlaceIds.clear();
    }
    _ringingPlaceIds.add(request.placeId);
    _currentRequest = next;
    Diagnostics.log(
      'alert',
      'already ringing, switched to place=${request.placeName} '
          '(previous=${previous.placeName}, same_direction=$isSameDirection)',
    );
    _sessionToken++;
    _audioDecision = null;
    await _silence();
    return _start(next, vibrationInterval: vibrationInterval);
  }

  /// 설정된 진동 세기를 읽는다 (이슈 #103).
  ///
  /// **실패해도 진동은 돈다.** 설정을 못 읽는 것은 세기가 기본값이 되는
  /// 일이지 알림이 멎을 일이 아니다.
  Future<VibrationIntensity> _readIntensity() async {
    final store = _vibrationStore;
    if (store == null) return VibrationIntensity.normal;
    try {
      return await store.intensity();
    } on Object catch (error) {
      Diagnostics.log('alert', 'vibration intensity read failed error=$error');
      return VibrationIntensity.normal;
    }
  }

  /// 이번 세션 패턴: 장소 지정 > 기본 패턴 설정 > 기본 진동 (#311). 실패해도 진동은 돈다
  Future<VibrationPattern> _resolvePattern(AlertRequest request) async {
    final placePattern = request.vibrationPattern;
    if (placePattern != null) return placePattern;
    final store = _vibrationPatternStore;
    if (store == null) return VibrationPattern.standard;
    try {
      return await store.pattern();
    } on Object catch (error) {
      Diagnostics.log('alert', 'vibration pattern read failed error=$error');
      return VibrationPattern.standard;
    }
  }

  Future<AlertSession> _start(
    AlertRequest request, {
    required Duration vibrationInterval,
  }) async {
    _currentRequest = request;
    final intensity = await _readIntensity();
    final pattern = await _resolvePattern(request);
    Diagnostics.log(
      'alert',
      'session start place=${request.placeName} '
          'direction=${request.direction.name} '
          'sound=${request.soundEnabled} vibration=${intensity.name} '
          'pattern=${pattern.name} '
          'pattern_source=${request.vibrationPattern == null ? "default" : "place"} '
          // 발화 시점의 음원을 남긴다 (이슈 #127) — 오디오 판정 로그만
          // 있으면 이어폰이 없을 때 무엇으로 울리려 했는지 알 수 없다
          'source=${_describeSource(request.soundSource)}',
    );

    // 진동이 먼저다 — 소리 판정이 오래 걸려도 알림은 이미 전달된다
    await _vibration.startRepeating(
      interval: vibrationInterval,
      intensity: intensity,
      waveform: VibrationWaveform.build(pattern, intensity),
    );
    // 문구 조회는 던지지 않는다 — 실패해도 알림은 나가야 한다
    final strings = await resolveAlertStrings();
    await _notifier.show(
      placeName: request.placeName,
      body: request.direction == AlertDirection.exit
          ? strings.alertScreenLeft
          : strings.alertScreenArrived,
    );

    // **세션을 오디오 판정 전에 만든다.**
    //
    // 진동이 시작된 순간부터 해제가 가능해야 한다. 오디오 재생을
    // 기다렸다가 세션을 만들면, 재생이 지연되는 동안 사용자가 해제를 눌러도
    // 아무 일도 일어나지 않아 진동이 계속된다 (docs/02-ARCHITECTURE.md 규칙 4).
    final token = ++_sessionToken;
    final session = AlertSession(
      placeId: request.placeId,
      placeName: request.placeName,
      direction: request.direction,
      startedAt: request.occurredAt,
      // 판정 전이므로 보수적으로 무음에서 시작한다 —
      // 실제로 이어폰 재생이 확정되면 갱신한다
      audioRoute: AudioRoute.silent,
      latitude: request.latitude,
      longitude: request.longitude,
      radiusMeters: request.radiusMeters,
    );
    _current = session;
    _lastSoundFailed = false;
    _sessionChanges.add(session);

    // 오디오는 알림 전달을 막지 않는다. 결과가 늦게 와도
    // 이미 해제됐으면 무시한다. 결과는 [audioDecision] 으로만 읽는다
    _audioDecision = _resolveAudio(request, token).catchError((Object error) {
      // 판정 중 예상 밖 실패 — 세션은 무음 그대로, 사유는 남김
      Diagnostics.log('alert', 'audio decision failed error=$error');
      return null;
    });
    unawaited(_audioDecision);

    return session;
  }

  /// 지금 울리는 장소가 소리를 켜 뒀는가 (알림 화면이 기기 질문을 보일지 정함)
  bool get currentSoundEnabled =>
      _current != null && (_currentRequest?.soundEnabled ?? false);

  /// 울리는 중에 출력 기기에 대한 답이 바뀜 (#516): 그 자리에서 다시 판정
  Future<void> recheckAudio() async {
    final request = _currentRequest;
    if (_current == null || request == null) return;
    final token = ++_sessionToken;
    try {
      await _sound.stop();
      await _systemVolume.restore();
    } on Object catch (error) {
      Diagnostics.log('alert', 'sound stop before recheck failed error=$error');
    }
    if (_sessionToken != token) return;
    _updateRoute(AudioRoute.silent, soundFailed: false);
    _audioDecision = _resolveAudio(request, token).catchError((Object error) {
      Diagnostics.log('alert', 'audio decision failed error=$error');
      return null;
    });
    await _audioDecision;
  }

  /// 규칙 5 — 오디오 경로는 **발화 시점에** 결정한다.
  ///
  /// 어떤 분기로도 스피커 출력이 없다 (F3.7).
  ///
  /// 확정된 경로를 돌려준다. 판정 중에 해제됐으면 null 이다.
  Future<AudioRoute?> _resolveAudio(AlertRequest request, int token) async {
    var connected = false;
    try {
      connected = await _sound.isHeadphoneConnected();
    } on Object catch (error) {
      // 연결 확인이 실패하면 연결되지 않은 것으로 본다.
      // 확인 못 한 상태로 재생하면 스피커로 샐 수 있다.
      // "미연결"과 "확인 실패"는 로그에서 갈려야 한다 (아키텍처 검수 #276)
      Diagnostics.log(
        'alert',
        'headphone check failed reason=check_failed error=$error',
      );
      connected = false;
    }

    if (_sessionToken != token) return null; // 이미 해제됐다

    final route = _routeDecider.decide(
      isHeadphoneConnected: connected,
      soundEnabled: request.soundEnabled,
    );

    // **소리가 났는지 안 났는지가 이 앱에서 가장 자주 묻는 질문이다**
    // (이슈 #106). 이어폰 연결과 장소 설정 중 무엇 때문에 조용했는지
    // 로그 없이는 가릴 수 없다
    Diagnostics.log(
      'alert',
      'audio decision headphones=$connected place_sound=${request.soundEnabled} '
          'result=${route.name} source=${_describeSource(request.soundSource)}',
    );

    if (route == AudioRoute.silent) {
      await _keepAliveIfNeeded(token);
      return route; // 세션은 이미 silent 다
    }

    try {
      // 설정 읽기 실패가 알림음을 없애면 안 된다 — 기본값으로 간다
      var volume = AlertVolumeStore.defaultVolume;
      try {
        volume = await _volumeStore.volume();
      } on Object catch (error) {
        // 기본값 유지
        Diagnostics.log('alert', 'volume read failed error=$error');
      }

      // 시스템 볼륨이 0 이면 앱 볼륨을 아무리 올려도 무음이다 (이슈 #86).
      // 설정값 수준까지 끌어올린다 — 이어폰 경로가 확정된 뒤라 스피커로
      // 새지 않고, 해제 시 _silence() 가 되돌린다. iOS 는 no-op 이다.
      await _systemVolume.raiseTo(volume);
      if (_sessionToken != token) {
        // 올리는 사이 해제됐다 — 원복은 _silence() 가 이미 했을 수도,
        // 아직일 수도 있다. 한 번 더 되돌려도 해가 없다(원복은 멱등이다).
        await _systemVolume.restore();
        return null;
      }

      await _sound.play(volume: volume, source: request.soundSource);
      if (_sessionToken != token) return null;
      _updateRoute(AudioRoute.headphones, soundFailed: false);
      return AudioRoute.headphones;
    } on Object catch (error) {
      // 재시도하지 않는다 — 재시도 중 라우팅이 바뀌어 스피커로 새는 것이
      // 최악이다 (docs/10-DECISIONS.md 007)
      if (_sessionToken != token) return null;
      Diagnostics.log(
        'alert',
        'alert tone playback failed, falling back to vibration $error',
      );
      final fallback = _routeDecider.onPlaybackFailure();
      _updateRoute(fallback, soundFailed: true);
      return fallback;
    }
  }

  /// 소리 없는 iOS 백그라운드 세션에서 진동이 살도록 무음 재생을 건다 (이슈 #241).
  /// **던지지 않는다** — 실패해도 알림 발행과 반복 알림은 그대로 간다.
  Future<void> _keepAliveIfNeeded(int token) async {
    if (!_needsSilentKeepAlive()) return;
    try {
      await _sound.keepAliveSilently();
      // 거는 사이 해제됐다 — 무음이라도 남겨 두면 세션이 계속 살아 배터리를 쓴다
      if (_sessionToken != token) await _sound.stop();
    } on Object catch (error) {
      Diagnostics.log('alert', 'silent keepalive failed error=$error');
    }
  }

  /// 어떤 음원으로 울렸는지를 로그에 남긴다 (이슈 #121).
  ///
  /// "왜 다른 소리가 났는가"는 기록 없이는 추적할 수 없다.
  static String _describeSource(AlertSoundSource? source) => switch (source) {
    AssetSound(:final assetPath) => assetPath,
    FileSound(:final filePath) => 'file:$filePath',
    null => 'default',
  };

  void _updateRoute(AudioRoute route, {required bool soundFailed}) {
    final session = _current;
    if (session == null) return;
    _lastSoundFailed = soundFailed;
    _current = session.copyWith(audioRoute: route);
    _sessionChanges.add(_current);
  }

  /// 알림을 해제한다.
  ///
  /// **이 메서드는 어떤 이유로도 지연되지 않는다** (docs/02-ARCHITECTURE.md
  /// 규칙 4). 진동·소리·알림 중단이 개별적으로 실패해도 나머지는 계속 진행하고,
  /// 세션은 반드시 정리된다.
  ///
  /// 해제된 세션을 반환한다. 울리고 있지 않았으면 null.
  Future<AlertSession?> dismiss({
    Duration vibrationInterval = const Duration(seconds: 3),
  }) async {
    final session = _current;
    if (session == null) return null;

    Diagnostics.log(
      'alert',
      'session dismissed place=${session.placeName} queued=${_queue.length}',
    );

    // 토큰을 먼저 무효화한다 — 진행 중인 오디오 판정 결과가
    // 뒤늦게 도착해도 해제된 세션을 되살리지 못한다
    _sessionToken++;
    _current = null;
    _audioDecision = null;

    // 하나가 실패해도 나머지를 멈추지 않는다
    await _silence();
    _sessionChanges.add(null);

    // 대기 중이던 다른 장소의 알림을 이어서 처리한다
    if (_queue.isNotEmpty) {
      final next = _queue.removeAt(0);
      _ringingPlaceIds
        ..clear()
        ..add(next.placeId);
      Diagnostics.log(
        'alert',
        'firing next queued alert place=${next.placeName}',
      );
      await _start(next, vibrationInterval: vibrationInterval);
    }

    return session;
  }

  Future<void> _silence() async {
    // 시스템 볼륨 원복이 여기 있다 (이슈 #86) — 올린 채로 두면 사용자의
    // 기기 설정을 앱이 영구히 바꾼 것이 된다. 올린 적이 없으면 no-op 이다.
    for (final (step, stop) in [
      ('vibration', _vibration.stop),
      ('sound', _sound.stop),
      ('volume_restore', _systemVolume.restore),
      ('notification', _notifier.dismiss),
    ]) {
      try {
        await stop();
      } on Object catch (error) {
        // 개별 실패를 삼킨다 — 해제는 무슨 일이 있어도 완료되어야 한다
        Diagnostics.log('alert', 'silence step failed step=$step error=$error');
      }
    }
  }

  void dispose() => _sessionChanges.close();
}
