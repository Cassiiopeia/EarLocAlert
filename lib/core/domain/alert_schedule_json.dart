import 'alert_schedule.dart';

/// [AlertSchedule] <-> JSON 맵 (단일 원본: DB 변환기·알람 스냅샷 공용, #430)
///
/// 형식: `{"days": [1, 3], "start": 480, "end": 600}` (요일 1=월, 분 단위)
abstract final class AlertScheduleJson {
  /// JSON 맵 > 일정. 필드가 깨져 있으면 null (호출부가 건너뜀)
  static AlertSchedule? fromJson(Map<String, dynamic> json) {
    final days = json['days'];
    final start = json['start'];
    final end = json['end'];
    if (days is! List || start is! int || end is! int) return null;
    return AlertSchedule(
      daysOfWeek: days.whereType<int>().toSet(),
      startMinuteOfDay: start,
      endMinuteOfDay: end,
    );
  }

  /// 일정 > JSON 맵 (요일 정렬: 같은 값이 같은 문자열로 저장되게)
  static Map<String, dynamic> toJson(AlertSchedule schedule) {
    final days = schedule.daysOfWeek.toList()..sort();
    return {
      'days': days,
      'start': schedule.startMinuteOfDay,
      'end': schedule.endMinuteOfDay,
    };
  }

  /// JSON 목록 > 일정 목록 (깨진 항목은 건너뜀)
  static List<AlertSchedule> listFromJson(Object? decoded) {
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(fromJson)
        .whereType<AlertSchedule>()
        .toList(growable: false);
  }
}
