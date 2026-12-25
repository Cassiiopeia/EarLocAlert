import '../../../core/domain/alert_direction.dart';
import 'alert_effects.dart';
import 'vibration_waveform.dart';

/// 알림 발화 요청 — feature 간 값 전달 (docs/02-ARCHITECTURE.md 규칙 1)
///
/// `alert` 는 `places` 를 import 하지 않는다. 필요한 값만 받는다.
class AlertRequest {
  const AlertRequest({
    required this.placeId,
    required this.placeName,
    required this.direction,
    required this.soundEnabled,
    required this.occurredAt,
    this.soundSource,
    this.vibrationPattern,
    this.latitude,
    this.longitude,
    this.radiusMeters,
  });

  final String placeId;
  final String placeName;

  /// 진입인지 이탈인지 — 화면 표시에 쓴다
  final AlertDirection direction;

  final bool soundEnabled;
  final DateTime occurredAt;

  /// 이 장소에 지정된 음원 (이슈 #121).
  ///
  /// **`app` 이 해석해서 넣는다** — 프리셋인지 사용자 파일인지, 파일이
  /// 실제로 있는지를 여기서 판단하지 않는다 (규칙 1).
  /// `null` 이면 기본 음원이다.
  final AlertSoundSource? soundSource;

  /// 이 장소에 지정된 진동 패턴 (#311). null 이면 기본 패턴 설정을 따름
  final VibrationPattern? vibrationPattern;

  /// 장소 좌표와 반경 — 알림 화면이 지도를 그리는 데 쓴다 (이슈 #142).
  ///
  /// **`app` 이 넣는다.** alert 는 places 를 모르므로 값으로 받는다
  /// (규칙 1). 없으면 지도 없이 울린다.
  final double? latitude;
  final double? longitude;
  final int? radiusMeters;

  /// 울리던 [previous] 를 함께 보이는 요청 (#516): 지도·음원은 새 장소, 이름은 새 것부터
  AlertRequest joinedWith(AlertRequest previous) => AlertRequest(
    placeId: placeId,
    placeName: '$placeName, ${previous.placeName}',
    direction: direction,
    soundEnabled: soundEnabled || previous.soundEnabled,
    occurredAt: occurredAt,
    soundSource: soundSource,
    vibrationPattern: vibrationPattern,
    latitude: latitude,
    longitude: longitude,
    radiusMeters: radiusMeters,
  );
}
