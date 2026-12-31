import '../../core/domain/alert_direction.dart';
import '../../core/domain/alert_sound.dart';
import '../../core/domain/vibration_pattern.dart';
import '../background/pending_alert.dart';

/// 예약한 다시 깨우기 한 건 (#562): 첫 알람을 그대로 다시 만들 값 + 몇 번째 · 언제
class SnoozeRecord {
  const SnoozeRecord({
    required this.alert,
    required this.count,
    required this.dueAt,
    this.firedAt,
  });

  /// 다시 울릴 내용. occurredAt 은 다시 울릴 때 새로 적음
  final PendingAlert alert;

  /// 1부터. 이번이 몇 번째 다시 깨우기인지
  final int count;

  /// UTC
  final DateTime dueAt;

  /// 다시 울린 시각 (UTC). null 이면 아직 기다리는 중
  final DateTime? firedAt;

  bool get isWaiting => firedAt == null;

  SnoozeRecord fired(DateTime atUtc) =>
      SnoozeRecord(alert: alert, count: count, dueAt: dueAt, firedAt: atUtc);

  Map<String, Object?> toJson() => {
    'placeId': alert.placeId,
    'placeName': alert.placeName,
    'direction': alert.direction.name,
    'soundEnabled': alert.soundEnabled,
    'sound': alert.sound.storageValue,
    'vibrationPattern': alert.vibrationPattern?.name,
    'latitude': alert.latitude,
    'longitude': alert.longitude,
    'radiusMeters': alert.radiusMeters,
    'count': count,
    'dueAt': dueAt.toUtc().toIso8601String(),
    'firedAt': firedAt?.toUtc().toIso8601String(),
  };

  /// 깨진 값은 null (예약 없음)
  static SnoozeRecord? fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final placeId = json['placeId'];
    final placeName = json['placeName'];
    final dueAt = DateTime.tryParse('${json['dueAt']}')?.toUtc();
    final count = json['count'];
    if (placeId is! String || placeName is! String) return null;
    if (dueAt == null || count is! int) return null;
    final patternName = json['vibrationPattern'];
    return SnoozeRecord(
      alert: PendingAlert(
        placeId: placeId,
        placeName: placeName,
        direction: json['direction'] == AlertDirection.exit.name
            ? AlertDirection.exit
            : AlertDirection.enter,
        soundEnabled: json['soundEnabled'] == true,
        occurredAt: dueAt,
        sound: AlertSound.parse('${json['sound']}'),
        vibrationPattern: VibrationPattern.values.asNameMap()[patternName],
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        radiusMeters: (json['radiusMeters'] as num?)?.toInt(),
      ),
      count: count,
      dueAt: dueAt,
      firedAt: DateTime.tryParse('${json['firedAt']}')?.toUtc(),
    );
  }
}
