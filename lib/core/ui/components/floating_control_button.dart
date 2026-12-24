import 'package:flutter/material.dart';

import '../foundation/app_color_palette.dart';

import '../foundation/app_spacing.dart';
import 'hit_slop.dart';

/// 지도 위에 떠 있는 버튼 (docs/06-UX.md "지도 위에 떠 있는 조작 요소")
///
/// **크기·모양·그림자·탭 범위를 한 곳에서 정한다** (디자인 리뷰 #155).
/// 예전에는 설정은 40 원, 내 위치는 40 둥근 사각형, 장소 추가는 56 둥근
/// 사각형에 그림자까지 — 떠 있는 버튼 셋이 모양 둘, 크기 둘이었다.
///
/// - 보조는 1px 선 둥근 사각, 주 동작([isPrimary])만 금색 원 (#491)
/// - 그림자를 쓰지 않는다. 층은 배경 명도와 선으로 가른다
/// - 보이는 모양보다 [slop] 만큼 넓게 눌린다 ([HitSlop])
class FloatingControlButton extends StatelessWidget {
  const FloatingControlButton({
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.isPrimary = false,
    this.background,
    this.foreground,
    this.slop = const EdgeInsets.all(AppSpacing.xs),
    super.key,
  });

  final IconData icon;
  final VoidCallback onPressed;

  /// 스크린리더가 읽는 이름 — 아이콘만으로는 무엇인지 알 수 없다
  final String semanticLabel;

  /// 장소 추가 같은 주 동작: 금색 원, [AppControlSize.primary]
  final bool isPrimary;

  /// 개발 도구처럼 눈에 띄어야 하는 버튼만. 비우면 역할에 맞는 테마 색
  final Color? background;
  final Color? foreground;

  /// 보이는 모양 바깥으로 탭을 더 받는 폭
  final EdgeInsets slop;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final ShapeBorder shape = isPrimary
        ? const CircleBorder()
        : RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
            side: BorderSide(color: colors.outline, width: AppStroke.line),
          );
    return Semantics(
      button: true,
      label: semanticLabel,
      child: HitSlop(
        onTap: onPressed,
        padding: slop,
        child: SizedBox.square(
          dimension: isPrimary
              ? AppControlSize.primary
              : AppControlSize.floating,
          child: Material(
            color:
                background ?? (isPrimary ? colors.highlight : colors.surface),
            shape: shape,
            child: InkWell(
              onTap: onPressed,
              customBorder: shape,
              child: Icon(
                icon,
                size: isPrimary ? AppIconSize.standard : AppIconSize.control,
                color:
                    foreground ??
                    (isPrimary ? colors.onHighlight : colors.textPrimary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
