import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_accent_preference.dart';
import 'app_color_palette.dart';
import 'app_semantic_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// 앱 테마 (docs/06-UX.md)
///
/// 라이트·다크 두 벌 (이슈 #272). 사용자가 설정에서 고르고, 기본은 기기를 따른다.
/// 알림 화면만은 항상 다크다 — 밤·대중교통에서 갑자기 흰 화면이 뜨면 눈부시다.
/// 그림자(elevation)를 쓰지 않는다. 층은 배경 명도 차이와 1px 선으로 구분한다 (#491).
abstract final class AppTheme {
  /// 앱 글꼴. 테마 한 곳에서만 정한다 — 스타일을 통째로 덮어쓰는 테마
  /// (스낵바 등)는 이 값을 직접 받아야 글꼴이 빠지지 않는다
  static const _fontFamily = AppTypography.fontFamily;

  /// 켜진 칩 바탕의 금색 비율 (판 색 위), 테두리 두께 (논리 픽셀)
  static const _selectedChipTint = 0.22;
  static const _selectedChipLineWidth = 1.5;

  /// [accent] 는 강조 색 (#329). 알림 화면은 인자 없이 불러 늘 민트
  static ThemeData dark({
    AppAccentPreference accent = AppAccentPreference.mint,
  }) => _build(
    accent.applyTo(AppColorPalette.dark, Brightness.dark),
    Brightness.dark,
  );

  static ThemeData light({
    AppAccentPreference accent = AppAccentPreference.mint,
  }) => _build(
    accent.applyTo(AppColorPalette.light, Brightness.light),
    Brightness.light,
  );

  static ThemeData _build(AppColorPalette p, Brightness brightness) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      // 버튼·라디오·슬라이더·진행 표시는 무채색. 민트는 상태 표시 전용 (#491)
      primary: p.textPrimary,
      onPrimary: p.background,
      secondary: p.warning,
      onSecondary: p.onWarning,
      error: p.danger,
      onError: p.surface,
      surface: p.surface,
      onSurface: p.textPrimary,
      onSurfaceVariant: p.textSecondary,
      surfaceContainerHighest: p.elevated,
      // 선택된 칩·세그먼트 바탕과 글자
      secondaryContainer: p.elevated,
      onSecondaryContainer: p.textPrimary,
      outline: p.outline,
      outlineVariant: p.separator,
    );

    final line = BorderSide(color: p.separator, width: AppStroke.line);
    final controlLine = BorderSide(color: p.outline, width: AppStroke.line);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,

      // Pretendard (이슈 #145). 한글 화면비에 맞게 만들어진 글꼴이라
      // 시스템 기본보다 자간·높이가 고르게 잡힌다.
      //
      // **여기서 한 번만 지정한다** — AppTypography 의 개별 스타일에
      // fontFamily 를 적으면 한 곳을 빠뜨렸을 때 그 화면만 다른 글꼴이
      // 되고, 눈에 잘 띄지 않는다.
      fontFamily: _fontFamily,
      scaffoldBackgroundColor: p.background,
      extensions: [p, AppSemanticColors.fromPalette(p)],

      // 그림자 금지. 층은 배경 명도와 1px 선으로
      cardTheme: CardThemeData(
        elevation: 0,
        color: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: line,
        ),
        margin: EdgeInsets.zero,
      ),

      // 버튼 textStyle 은 ThemeData.fontFamily 를 물려받지 않아 글꼴을 직접 지정 (#396)
      // 보조 버튼도 전체 폭 (디자인 리뷰 #155). 화면마다 감싸지 않고 여기서
      // 정해야 새로 만드는 버튼도 따라온다. 높이는 떠 있는 보조 요소와 같은 48.
      // 바탕 없이 1px 선만 둔다 (#491)
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppControlSize.floating),
          foregroundColor: p.textPrimary,
          side: controlLine,
          shape: const StadiumBorder(),
          textStyle: AppTypography.body.copyWith(
            fontFamily: _fontFamily,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      // 주요 버튼 — 하단 전체 폭 캡슐 (docs/06-UX.md)
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.textPrimary,
          foregroundColor: p.background,
          disabledBackgroundColor: p.elevated,
          disabledForegroundColor: p.textSecondary,
          minimumSize: const Size.fromHeight(AppControlSize.primaryButton),
          shape: const StadiumBorder(),
          textStyle: AppTypography.body.copyWith(
            fontFamily: _fontFamily,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: p.textPrimary),
      ),

      // 글자색은 여기서 한 번에 입힌다 — 스타일 자체에는 색이 없다
      textTheme: const TextTheme(
        displayLarge: AppTypography.displayLarge,
        headlineMedium: AppTypography.screenTitle,
        titleMedium: AppTypography.headline,
        bodyLarge: AppTypography.body,
        bodyMedium: AppTypography.body,
        bodySmall: AppTypography.caption,
      ).apply(bodyColor: p.textPrimary, displayColor: p.textPrimary),

      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        // 상태바 아이콘도 모드를 따른다 — 라이트에서 흰 아이콘이면 안 보인다
        systemOverlayStyle: brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),

      // 입력창: 1px 선 칸, 포커스되면 진한 선 (#491)
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        labelStyle: TextStyle(color: p.textSecondary),
        hintStyle: TextStyle(color: p.textSecondary),
        border: OutlineInputBorder(
          borderSide: line,
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadius.small),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: line,
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadius.small),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: p.textSecondary, width: 1.5),
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadius.small),
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderSide: BorderSide(color: p.danger),
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadius.small),
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderSide: BorderSide(color: p.danger, width: 1.5),
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadius.small),
          ),
        ),
      ),

      listTileTheme: ListTileThemeData(
        iconColor: p.textSecondary,
        textColor: p.textPrimary,
        minTileHeight: AppRowSize.minHeight,
        horizontalTitleGap: AppSpacing.sm,
        // 고른 라디오 줄의 아이콘도 무채색
        selectedColor: p.textPrimary,
      ),

      // 스낵바 (이슈 #205). 화면보다 한 층 위로 띄우고, 되돌리기 같은
      // 액션은 굵은 본문색 글자
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.elevated,
        // 스타일을 통째로 지정하면 테마의 fontFamily 가 적용되지 않는다
        contentTextStyle: AppTypography.body.copyWith(
          fontFamily: _fontFamily,
          color: p.textPrimary,
        ),
        actionTextColor: p.textPrimary,
        elevation: 0,
        insetPadding: const EdgeInsets.all(AppSpacing.sm),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.small),
          side: controlLine,
        ),
      ),
      // 바텀시트 모서리는 홈 시트와 같은 값 (이슈 #228)
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        dragHandleColor: p.outline,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
          side: controlLine,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sheet),
          side: controlLine,
        ),
      ),
      chipTheme: ChipThemeData(
        // 켜짐은 금색 바탕·테두리, 체크 표시 없음 (아이콘 위에 겹쳐 뭉개짐)
        showCheckmark: false,
        color: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Color.alphaBlend(
                  p.highlight.withValues(alpha: _selectedChipTint),
                  p.surface,
                )
              : p.surface,
        ),
        labelStyle: TextStyle(
          fontFamily: _fontFamily,
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? p.textSecondary
                : p.textPrimary,
          ),
        ),
        side: WidgetStateBorderSide.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? line
              : states.contains(WidgetState.selected)
              ? BorderSide(color: p.warning, width: _selectedChipLineWidth)
              : controlLine,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
      ),
      // 화면에 떠 있는 버튼: 그림자 없이 1px 선 둥근 사각 (#491)
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.surface,
        foregroundColor: p.textPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        extendedTextStyle: AppTypography.body.copyWith(
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: controlLine,
        ),
      ),
      switchTheme: SwitchThemeData(
        // 켜짐만 금색 (#491)
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? p.highlight : p.outline,
        ),
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? p.onHighlight
              : Colors.white,
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      iconTheme: IconThemeData(color: p.textPrimary),
      dividerTheme: DividerThemeData(
        color: p.separator,
        thickness: AppStroke.line,
      ),
    );
  }
}
