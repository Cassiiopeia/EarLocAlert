import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_color_palette.dart';

/// 강조 색 선택지 (#329): 금색은 출발·경고 전용이라 제외
///
/// 라이트 값은 연회색 바탕에서 글자 대비 4.5:1 이상, 다크 값은 검정 바탕 기준
enum AppAccentPreference {
  mint('mint', dark: Color(0xFF6FE3D3), light: Color(0xFF0A7A6D)),
  blue('blue', dark: Color(0xFF7CC0FF), light: Color(0xFF0B5FC4)),
  purple('purple', dark: Color(0xFFC3A6FF), light: Color(0xFF6B3FD4)),
  pink('pink', dark: Color(0xFFFF9EC4), light: Color(0xFFB8236A)),
  orange('orange', dark: Color(0xFFFF8F66), light: Color(0xFFB0461A));

  const AppAccentPreference(
    this.storageValue, {
    required this.dark,
    required this.light,
  });

  final String storageValue;
  final Color dark;
  final Color light;

  Color colorFor(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  AppColorPalette applyTo(AppColorPalette palette, Brightness brightness) =>
      palette.copyWith(accent: colorFor(brightness));

  /// 모르는 값·빈 값은 민트
  static AppAccentPreference parse(String? raw) => values.firstWhere(
    (value) => value.storageValue == raw,
    orElse: () => AppAccentPreference.mint,
  );
}

/// 강조 색 저장소 — SharedPreferences
class AppAccentStore {
  const AppAccentStore();

  static const key = 'app.accent_color';

  Future<AppAccentPreference> read() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return AppAccentPreference.parse(prefs.getString(key));
    } on Object {
      // 읽기 실패는 민트 — 앱 시작을 막지 않는다
      return AppAccentPreference.mint;
    }
  }

  Future<void> write(AppAccentPreference preference) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, preference.storageValue);
  }
}
