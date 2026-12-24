import 'package:flutter/material.dart';

import '../foundation/app_color_palette.dart';
import '../foundation/app_spacing.dart';

/// 판·조작부 모양: 배경 층 + 1px 선, 그림자 없음 (#491)
///
/// [isControl] 은 지도 위처럼 바탕과 떨어져 보여야 하는 것. 선이 한 단계 진함
BoxDecoration appPanelDecoration(
  BuildContext context, {
  Color? color,
  double radius = AppRadius.card,
  bool isControl = false,
}) {
  final colors = context.appColors;
  return BoxDecoration(
    color: color ?? colors.surface,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: isControl ? colors.outline : colors.separator,
      width: AppStroke.line,
    ),
  );
}
