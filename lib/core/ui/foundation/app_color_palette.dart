import 'package:flutter/material.dart';

import 'app_typography.dart';

/// 라이트·다크 팔레트 (이슈 #272, docs/06-UX.md)
///
/// 화면은 색 상수가 아니라 이 팔레트를 `context.appColors` 로 읽는다. 상수를
/// 직접 쓰면 라이트 모드에서도 다크 색이 박혀 흰 바탕에 흰 글자가 된다.
/// 이름은 역할로 짓는다 — 색을 바꿔도 이름이 거짓말이 되지 않게.
@immutable
class AppColorPalette extends ThemeExtension<AppColorPalette> {
  const AppColorPalette({
    required this.background,
    required this.surface,
    required this.elevated,
    required this.separator,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.onAccent,
    required this.warning,
    required this.onWarning,
    required this.danger,
    required this.scrim,
    required this.outline,
    required this.highlight,
    required this.onHighlight,
  });

  /// 화면 바탕 (회색 층 1)
  final Color background;

  /// 카드·시트·목록 묶음
  final Color surface;

  /// 카드 위 요소, 선택 안 된 칸
  final Color elevated;

  /// 목록 행 사이 선
  final Color separator;

  final Color textPrimary;

  /// 보조 설명
  final Color textSecondary;

  /// 주색(민트): 감시 상태, 지도 원, 상태 점에만. 버튼·장식에는 쓰지 않음 (#491)
  final Color accent;
  final Color onAccent;

  /// 금색 — 출발, 감시 중지 경고
  final Color warning;
  final Color onWarning;

  /// 삭제처럼 되돌리기 어려운 동작에만 (이슈 #205)
  final Color danger;

  /// 안내·강조용 어두운 막 (코치마크 바깥). 라이트에서도 어둡게 깔아 대상만 떠 보이게
  final Color scrim;

  /// 떠 있는 조작부·선택 칸의 1px 테두리. 판 사이 선([separator])보다 한 단계 진함
  final Color outline;

  /// 금색 채움: 추가(+) 버튼, 켜진 스위치, 켜진 칩(옅게)에만 (#491)
  final Color highlight;
  final Color onHighlight;

  /// 무채색 4단(바탕 < 판 < 선택 < 선) + 민트·금색 (#491)
  static const dark = AppColorPalette(
    background: Color(0xFF151515),
    surface: Color(0xFF1F1F1F),
    elevated: Color(0xFF2A2A2A),
    separator: Color(0xFF2C2C2C),
    textPrimary: Color(0xFFF2F2F2),
    textSecondary: Color(0xFF969696),
    accent: Color(0xFF6FE3D3),
    onAccent: Color(0xFF000000),
    warning: Color(0xFFF2B85B),
    onWarning: Color(0xFF000000),
    danger: Color(0xFFFF453A),
    scrim: Color(0xCC000000),
    outline: Color(0xFF484848),
    highlight: Color(0xFFF2B85B),
    onHighlight: Color(0xFF151515),
  );

  /// 라이트의 무채색 층. 민트·금색 글자는 판·바탕에서 4.5:1 이상 (#272)
  static const light = AppColorPalette(
    background: Color(0xFFF5F5F5),
    surface: Color(0xFFFFFFFF),
    elevated: Color(0xFFEBEBEB),
    separator: Color(0xFFE2E2E2),
    textPrimary: Color(0xFF1C1C1E),
    textSecondary: Color(0xFF636366),
    accent: Color(0xFF0A7A6D),
    onAccent: Color(0xFFFFFFFF),
    warning: Color(0xFF8A580C),
    onWarning: Color(0xFFFFFFFF),
    danger: Color(0xFFB3261E),
    scrim: Color(0xB3000000),
    outline: Color(0xFFCCCCCC),
    highlight: Color(0xFFF2B85B),
    onHighlight: Color(0xFF1C1C1E),
  );

  @override
  AppColorPalette copyWith({
    Color? background,
    Color? surface,
    Color? elevated,
    Color? separator,
    Color? textPrimary,
    Color? textSecondary,
    Color? accent,
    Color? onAccent,
    Color? warning,
    Color? onWarning,
    Color? danger,
    Color? scrim,
    Color? outline,
    Color? highlight,
    Color? onHighlight,
  }) {
    return AppColorPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      elevated: elevated ?? this.elevated,
      separator: separator ?? this.separator,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      danger: danger ?? this.danger,
      scrim: scrim ?? this.scrim,
      outline: outline ?? this.outline,
      highlight: highlight ?? this.highlight,
      onHighlight: onHighlight ?? this.onHighlight,
    );
  }

  @override
  AppColorPalette lerp(ThemeExtension<AppColorPalette>? other, double t) {
    if (other is! AppColorPalette) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColorPalette(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      elevated: mix(elevated, other.elevated),
      separator: mix(separator, other.separator),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      warning: mix(warning, other.warning),
      onWarning: mix(onWarning, other.onWarning),
      danger: mix(danger, other.danger),
      scrim: mix(scrim, other.scrim),
      outline: mix(outline, other.outline),
      highlight: mix(highlight, other.highlight),
      onHighlight: mix(onHighlight, other.onHighlight),
    );
  }
}

/// 팔레트 색을 입힌 글자 스타일.
///
/// [AppTypography] 는 색이 없다 — 본문색은 테마의 기본 글자색을 물려받는다.
/// 보조 설명만 회색을 입혀야 하므로 여기서 입힌다.
class AppTextStyles {
  const AppTextStyles(this._palette);

  final AppColorPalette _palette;

  TextStyle get alertPlaceName => AppTypography.alertPlaceName;
  TextStyle get displayLarge => AppTypography.displayLarge;
  TextStyle get screenTitle => AppTypography.screenTitle;
  TextStyle get alertTime => AppTypography.alertTime;
  TextStyle get headline => AppTypography.headline;
  TextStyle get body => AppTypography.body;
  TextStyle get sectionLabel =>
      AppTypography.sectionLabel.copyWith(color: _palette.textSecondary);
  TextStyle get caption =>
      AppTypography.caption.copyWith(color: _palette.textSecondary);
  TextStyle get code => AppTypography.code;
}

extension AppColorsContext on BuildContext {
  /// 지금 테마의 팔레트. 테마에 없으면(테스트 등) 다크로 떨어진다
  AppColorPalette get appColors =>
      Theme.of(this).extension<AppColorPalette>() ?? AppColorPalette.dark;

  AppTextStyles get appTextStyles => AppTextStyles(appColors);
}
