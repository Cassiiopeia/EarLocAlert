import 'dart:convert';

import '../../../core/domain/alert_direction.dart';
import '../../../core/domain/alert_schedule_json.dart';
import '../../../core/domain/alert_sound.dart';
import '../../../core/domain/vibration_pattern.dart';
import '../domain/alert_place.dart';

/// 알람 스냅샷 JSON <-> 장소 목록 (#430)
///
/// 형식: `{"schemaVersion": 1, "writtenAt": "...Z", "places": [{...}]}`
/// 필수 값이 빠지거나 형식이 다르면 FormatException (호출부가 백업본으로 넘어감)
abstract final class AlarmSnapshotCodec {
  /// 스냅샷 형식 버전 (필드 뜻이 바뀌면 올림, 모르는 버전은 손상으로 취급)
  static const int schemaVersion = 1;

  /// 장소 목록 > 스냅샷 문자열 (writtenAt 은 진단용)
  static String encode(List<AlertPlace> places, {required DateTime writtenAt}) {
    return jsonEncode({
      'schemaVersion': schemaVersion,
      'writtenAt': writtenAt.toUtc().toIso8601String(),
      'places': [for (final place in places) _placeToJson(place)],
    });
  }

  /// 스냅샷 문자열 > 장소 목록
  static List<AlertPlace> decode(String encoded) {
    final decoded = jsonDecode(encoded);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('snapshot root is not an object');
    }
    final version = decoded['schemaVersion'];
    if (version != schemaVersion) {
      throw FormatException('unsupported snapshot schema $version');
    }
    final places = decoded['places'];
    if (places is! List) {
      throw const FormatException('snapshot places missing');
    }
    return [
      for (final place in places)
        if (place is Map<String, dynamic>)
          _placeFromJson(place)
        else
          throw const FormatException('snapshot place is not an object'),
    ];
  }

  static Map<String, dynamic> _placeToJson(AlertPlace place) => {
    'id': place.id,
    'name': place.name,
    'latitude': place.latitude,
    'longitude': place.longitude,
    'radiusMeters': place.radiusMeters,
    'direction': place.direction.name,
    'enabled': place.enabled,
    'soundEnabled': place.soundEnabled,
    'sound': place.sound.storageValue,
    'vibrationPattern': place.vibrationPattern?.name,
    'ringsOnce': place.ringsOnce,
    'hasRung': place.hasRung,
    'schedules': [
      for (final schedule in place.schedules)
        AlertScheduleJson.toJson(schedule),
    ],
    'createdAt': place.createdAt.toUtc().toIso8601String(),
  };

  static AlertPlace _placeFromJson(Map<String, dynamic> json) {
    return AlertPlace(
      id: _required<String>(json, 'id'),
      name: _required<String>(json, 'name'),
      latitude: _required<num>(json, 'latitude').toDouble(),
      longitude: _required<num>(json, 'longitude').toDouble(),
      radiusMeters: _required<num>(json, 'radiusMeters').toInt(),
      direction: AlertDirection.values.byName(
        _required<String>(json, 'direction'),
      ),
      enabled: _required<bool>(json, 'enabled'),
      soundEnabled: _required<bool>(json, 'soundEnabled'),
      sound: AlertSound.parse(_required<String>(json, 'sound')),
      vibrationPattern: VibrationPattern.tryParse(
        json['vibrationPattern'] as String?,
      ),
      // 옛 스냅샷에는 없음 (#328)
      ringsOnce: json['ringsOnce'] == true,
      hasRung: json['hasRung'] == true,
      schedules: AlertScheduleJson.listFromJson(json['schedules']),
      createdAt: DateTime.parse(_required<String>(json, 'createdAt')).toUtc(),
    );
  }

  /// 필수 값 읽기: 없거나 타입이 다르면 FormatException
  static T _required<T>(Map<String, dynamic> json, String key) {
    final fieldValue = json[key];
    if (fieldValue is! T) {
      throw FormatException('snapshot field $key missing or invalid');
    }
    return fieldValue;
  }
}
