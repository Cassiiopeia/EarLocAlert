import 'dart:ui';

import 'app_color_palette.dart';

/// 다크 팔레트 값의 정적 사본 (docs/06-UX.md)
///
/// **화면에서 쓰지 않는다** (이슈 #272) — 화면은 `context.appColors` 로 지금
/// 테마의 색을 읽는다. 이 상수를 쓰면 라이트 모드에서도 다크 색이 박힌다.
/// `design_system_test` 가 화면 코드의 사용을 막는다. 테마 밖에서 색이
/// 필요한 드문 자리(네이티브 경계 등)를 위해서만 남긴다.
abstract final class AppColors {
  static const Color background = Color(0xFF151515);
  static const Color surface = Color(0xFF1F1F1F);
  static const Color elevated = Color(0xFF2A2A2A);
  static const Color separator = Color(0xFF2C2C2C);
  static const Color textPrimary = Color(0xFFF2F2F2);
  static const Color textSecondary = Color(0xFF969696);
  static const Color accent = Color(0xFF6FE3D3);
  static const Color onAccent = Color(0xFF000000);
  static const Color warning = Color(0xFFF2B85B);
  static const Color onWarning = Color(0xFF000000);
  static const Color danger = Color(0xFFFF453A);

  /// 네이티브 스플래시와 이어지는 판의 바탕. 네이티브 리소스가 검정이라 테마 바탕과 다름
  static const Color nativeSplashBackground = Color(0xFF000000);

  /// 다크 팔레트와 값이 어긋나지 않았는지 테스트가 비교한다
  static const AppColorPalette palette = AppColorPalette.dark;
}
