import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../features/alert/domain/snooze_rules.dart';
import 'snooze_record.dart';

/// 다시 깨우기 설정(분)과 예약 한 건 저장 (#562)
///
/// 앱 isolate 와 감시 서비스 엔진이 함께 씀: 읽기 전 reload
class SnoozeStore {
  static const _minutesKey = 'snooze.minutes';
  static const _recordKey = 'snooze.record';

  Future<int> minutes() async {
    final stored = (await _prefs()).getInt(_minutesKey);
    return SnoozeRules.minuteOptions.contains(stored)
        ? stored!
        : SnoozeRules.defaultMinutes;
  }

  Future<void> saveMinutes(int minutes) async =>
      (await _prefs()).setInt(_minutesKey, minutes);

  Future<SnoozeRecord?> record() async {
    final raw = (await _prefs()).getString(_recordKey);
    if (raw == null) return null;
    try {
      return SnoozeRecord.fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  Future<void> saveRecord(SnoozeRecord record) async =>
      (await _prefs()).setString(_recordKey, jsonEncode(record.toJson()));

  Future<void> clearRecord() async => (await _prefs()).remove(_recordKey);

  Future<SharedPreferences> _prefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return prefs;
  }
}
