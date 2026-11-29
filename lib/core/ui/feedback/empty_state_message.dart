import 'package:flutter/material.dart';

import '../../text/keep_all.dart';
import '../foundation/app_color_palette.dart';
import '../foundation/app_spacing.dart';

/// 빈·실패 상태 한 덩어리: 아이콘 > 제목 > 회색 설명 > 보조 버튼 (#396)
///
/// 화면마다 글자 크기·여백·아이콘 유무가 달랐던 빈 목록·불러오기 실패를 한 모양으로 그린다.
class EmptyStateMessage extends StatelessWidget {
  const EmptyStateMessage({
    this.icon,
    required this.title,
    this.detail,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  /// 가운데 상징. 시트 안처럼 좁은 자리면 비운다
  final IconData? icon;
  final String title;

  /// 제목 아래 회색 한 줄 — 무엇을 하면 채워지는지
  final String? detail;

  /// 다시 시도·만들기 같은 보조 동작. 둘 다 있어야 버튼이 보인다
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;
    final action = onAction;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: AppIconSize.hero,
              color: context.appColors.textSecondary,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          Text(
            context.keepAllText(title),
            style: context.appTextStyles.headline,
            textAlign: TextAlign.center,
          ),
          if (detail != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              context.keepAllText(detail!),
              style: context.appTextStyles.caption,
              textAlign: TextAlign.center,
            ),
          ],
          if (label != null && action != null) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(onPressed: action, child: Text(label)),
          ],
        ],
      ),
    );
  }
}
