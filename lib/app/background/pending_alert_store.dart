import 'package:shared_preferences/shared_preferences.dart';

import '../../core/diagnostics/diagnostics.dart';
import '../../core/diagnostics/log_format.dart';

import '../../core/domain/alert_direction.dart';
import '../../core/domain/alert_sound.dart';
import '../../core/domain/vibration_pattern.dart';
import 'pending_alert.dart';

/// PendingAlert 의 isolate 간 전달 저장소 (이슈 #63)
///
/// 쓰는 쪽은 백그라운드 isolate, 읽는 쪽은 메인 isolate 다.
/// SharedPreferences 는 isolate 별로 캐시를 가지므로 **읽기 전
/// reload() 가 필수다** — 없으면 메인 isolate 는 백그라운드가 쓴 값을
/// 영영 못 본다.
///
/// 도메인 데이터가 아니라 일회성 전달 값이라 SharedPreferences 를 쓴다
/// (docs/02-ARCHITECTURE.md 저장소 표 — "단순 설정값").
class PendingAlertStore {
  static const _keyPlaceId = 'pending_alert.place_id';
  static const _keyPlaceName = 'pending_alert.place_name';
  static const _keyDirection = 'pending_alert.direction';
  static const _keySoundEnabled = 'pending_alert.sound_enabled';
  static const _keyOccurredAt = 'pending_alert.occurred_at';
  static const _keySound = 'pending_alert.sound';
  // 장소 진동 패턴 이름 (#311). 없으면 기본 패턴 설정을 따름
  static const _keyVibrationPattern = 'pending_alert.vibration_pattern';
  static const _keyLatitude = 'pending_alert.latitude';
  static const _keyLongitude = 'pending_alert.longitude';
  static const _keyRadius = 'pending_alert.radius_meters';

  // 아직 꺼내지 않은 알림과 이름을 합치는 한도: 승격 유효시간과 같음
  static const _joinWindow = Duration(minutes: 10);

  /// 저장하고 저장한 값을 돌려줌. 꺼내기 전의 다른 장소 알림이 있으면 이름을 함께 담음 (#516)
  Future<PendingAlert> save(PendingAlert incoming) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final alert = _joinUnread(prefs, incoming);
    await prefs.setString(_keyPlaceId, alert.placeId);
    await prefs.setString(_keyPlaceName, alert.placeName);
    await prefs.setString(_keyDirection, alert.direction.name);
    await prefs.setBool(_keySoundEnabled, alert.soundEnabled);
    await prefs.setString(
      _keyOccurredAt,
      alert.occurredAt.toUtc().toIso8601String(),
    );
    await prefs.setString(_keySound, alert.sound.storageValue);
    final vibrationPattern = alert.vibrationPattern;
    if (vibrationPattern == null) {
      await prefs.remove(_keyVibrationPattern);
    } else {
      await prefs.setString(_keyVibrationPattern, vibrationPattern.name);
    }

    // 좌표는 없을 수 있다 (이슈 #142). 없는 값을 0 으로 저장하면
    // 아프리카 앞바다 지도가 뜨므로, 아예 지워 "없음"으로 남긴다.
    await _putOrRemoveDouble(prefs, _keyLatitude, alert.latitude);
    await _putOrRemoveDouble(prefs, _keyLongitude, alert.longitude);
    await _putOrRemoveInt(prefs, _keyRadius, alert.radiusMeters);

    // **isolate 경계를 남긴다** (이슈 #127). 이슈 #125 에서 값이
    // 저장과 재생 사이에서 사라졌는데, 이 기록이 없어 코드를 읽어야만
    // 어디서 빠졌는지 알 수 있었다.
    Diagnostics.log(
      'pending',
      'saved place=${shortId(alert.placeId)} name=${alert.placeName} '
          'direction=${alert.direction.name} sound=${alert.soundEnabled} '
          'tone=${alert.sound.storageValue} '
          'pattern=${alert.vibrationPattern?.name ?? "default"} '
          'coords=${_formatLocation(alert.latitude, alert.longitude, alert.radiusMeters)}',
    );
    return alert;
  }

  /// 방향이 같을 때만 합침 — 다르면 문구("도착"·"출발")가 한쪽에 틀려 새 것만 담음
  PendingAlert _joinUnread(SharedPreferences prefs, PendingAlert incoming) {
    final placeId = prefs.getString(_keyPlaceId);
    final placeName = prefs.getString(_keyPlaceName);
    final occurredAt = DateTime.tryParse(
      prefs.getString(_keyOccurredAt) ?? '',
    );
    if (placeId == null || placeName == null || occurredAt == null) {
      return incoming;
    }
    final age = incoming.occurredAt.difference(occurredAt);
    if (placeId == incoming.placeId ||
        prefs.getString(_keyDirection) != incoming.direction.name ||
        age.isNegative ||
        age > _joinWindow) {
      return incoming;
    }
    Diagnostics.log(
      'pending',
      'joined with unread place=${shortId(placeId)} '
          'new=${shortId(incoming.placeId)}',
    );
    return incoming.copyWith(
      placeName: '${incoming.placeName}, $placeName',
      soundEnabled:
          incoming.soundEnabled || (prefs.getBool(_keySoundEnabled) ?? false),
    );
  }

  Future<void> _putOrRemoveDouble(
    SharedPreferences prefs,
    String key,
    double? value,
  ) async {
    if (value == null) {
      await prefs.remove(key);
      return;
    }
    await prefs.setDouble(key, value);
  }

  Future<void> _putOrRemoveInt(
    SharedPreferences prefs,
    String key,
    int? value,
  ) async {
    if (value == null) {
      await prefs.remove(key);
      return;
    }
    await prefs.setInt(key, value);
  }

  /// 로그용 좌표 표기. 없으면 없다고 남긴다 — 빈칸이면 "안 실었나
  /// 못 읽었나"를 나중에 구분할 수 없다 (이슈 #127).
  static String _formatLocation(double? lat, double? lng, int? radius) {
    if (lat == null || lng == null || radius == null) return 'none';
    return '${lat.toStringAsFixed(5)},${lng.toStringAsFixed(5)}/${radius}m';
  }

  /// 꺼낼 알림이 있는지만 본다 — 지우지 않는다.
  ///
  /// "세션 없이 울리는 알림"(#130)을 정리하기 직전에 부른다. 네이티브는
  /// 이 값을 **저장한 뒤에** 진동을 시작하므로, 울리는 것을 확인한 다음
  /// 이것을 보면 방금 도착한 알림과 진짜 고아를 가를 수 있다.
  Future<bool> hasPending() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return prefs.getString(_keyPlaceId) != null ||
        prefs.getString(_keyOccurredAt) != null;
  }

  /// 저장된 알림을 꺼내고 지운다.
  ///
  /// [hadStored] 는 **꺼낼 것이 있었는지**다. 값이 깨져 있어 [alert] 가
  /// null 이어도 true 다 — 네이티브는 그 알림 때문에 진동하고 있으므로,
  /// 읽지 못했다는 이유로 진동을 남겨두면 끌 방법이 없어진다 (이슈 #83).
  Future<({PendingAlert? alert, bool hadStored})> take() async {
    final prefs = await SharedPreferences.getInstance();
    // 백그라운드 isolate 가 쓴 값을 보려면 디스크에서 다시 읽어야 한다
    await prefs.reload();

    final placeId = prefs.getString(_keyPlaceId);
    final placeName = prefs.getString(_keyPlaceName);
    final directionName = prefs.getString(_keyDirection);
    final soundEnabled = prefs.getBool(_keySoundEnabled);
    final occurredAtRaw = prefs.getString(_keyOccurredAt);
    // **_clear 앞에서 읽는다** (이슈 #125). 뒤에서 읽으면 이미 지워진
    // 값을 보게 되고, 파서가 규약대로 기본음으로 흡수해 **예외도 로그도
    // 없이** 장소별 알림음이 통째로 사라진다.
    final soundRaw = prefs.getString(_keySound);
    // 진동 패턴도 _clear 앞에서 읽음 (#125 와 같은 자리, #311)
    final vibrationPatternRaw = prefs.getString(_keyVibrationPattern);
    // 좌표도 **반드시 여기서** 읽는다 (이슈 #142). 아래 _clear 뒤로
    // 옮기는 순간 #125 가 그대로 재현된다 — 지도가 예외도 로그도 없이
    // 사라지고, 코드를 읽기 전에는 아무도 이유를 모른다.
    final latitude = prefs.getDouble(_keyLatitude);
    final longitude = prefs.getDouble(_keyLongitude);
    final radiusMeters = prefs.getInt(_keyRadius);

    // 아무것도 없으면 지울 것도 없다. 앱이 떠 있는 동안 주기적으로
    // 확인하므로(#74), 빈 상태에서 매번 쓰기를 일으키면 안 된다.
    if (placeId == null && occurredAtRaw == null) {
      return (alert: null, hadStored: false);
    }

    await _clear(prefs);

    if (placeId == null ||
        placeName == null ||
        directionName == null ||
        soundEnabled == null ||
        occurredAtRaw == null) {
      Diagnostics.log('pending', 'discarded reason=missing_field');
      return (alert: null, hadStored: true);
    }

    final direction = AlertDirection.values.asNameMap()[directionName];
    final occurredAt = DateTime.tryParse(occurredAtRaw);
    if (direction == null || occurredAt == null) {
      Diagnostics.log(
        'pending',
        'discarded reason=invalid_value place=${shortId(placeId)} '
            'direction=$directionName occurredAt=$occurredAtRaw',
      );
      return (alert: null, hadStored: true);
    }

    // 셋 중 하나라도 없으면 전부 버린다 — 반쪽짜리 좌표로는
    // 지도를 그릴 수 없고, 억지로 그리면 엉뚱한 곳이 뜬다
    final hasFullCoordinates =
        latitude != null && longitude != null && radiusMeters != null;
    final hasAnyCoordinate =
        latitude != null || longitude != null || radiusMeters != null;
    if (hasAnyCoordinate && !hasFullCoordinates) {
      Diagnostics.log(
        'pending',
        'coordinates dropped reason=partial place=${shortId(placeId)}',
      );
    }

    final restored = PendingAlert(
      placeId: placeId,
      placeName: placeName,
      direction: direction,
      soundEnabled: soundEnabled,
      occurredAt: occurredAt.toUtc(),
      // 값이 없거나 깨졌으면 기본음이다 — 알림음 하나 때문에
      // 알림 전체를 버리지 않는다 (이슈 #121).
      // 이 필드가 없던 버전에서 저장된 값을 읽는 경우도 여기로 온다.
      sound: AlertSound.parse(soundRaw ?? ''),
      vibrationPattern: VibrationPattern.tryParse(vibrationPatternRaw),
      latitude: hasFullCoordinates ? latitude : null,
      longitude: hasFullCoordinates ? longitude : null,
      radiusMeters: hasFullCoordinates ? radiusMeters : null,
    );
    _logRestored(restored, DateTime.now().toUtc());
    return (alert: restored, hadStored: true);
  }

  /// 복원 결과를 남긴다 (이슈 #127).
  ///
  /// 저장과 짝을 이룬다 — 두 줄을 나란히 놓으면 **무엇이 살아 돌아왔고
  /// 무엇이 사라졌는지**가 한눈에 보인다.
  void _logRestored(PendingAlert alert, DateTime now) {
    final age = now.difference(alert.occurredAt);
    Diagnostics.log(
      'pending',
      'restored place=${shortId(alert.placeId)} name=${alert.placeName} '
          'tone=${alert.sound.storageValue} '
          'pattern=${alert.vibrationPattern?.name ?? "default"} '
          'coords=${_formatLocation(alert.latitude, alert.longitude, alert.radiusMeters)} '
          'age=${age.inSeconds}s',
    );
  }

  Future<void> _clear(SharedPreferences prefs) async {
    await prefs.remove(_keyPlaceId);
    await prefs.remove(_keyPlaceName);
    await prefs.remove(_keyDirection);
    await prefs.remove(_keySoundEnabled);
    await prefs.remove(_keyOccurredAt);
    await prefs.remove(_keySound);
    await prefs.remove(_keyVibrationPattern);
    await prefs.remove(_keyLatitude);
    await prefs.remove(_keyLongitude);
    await prefs.remove(_keyRadius);
  }
}
