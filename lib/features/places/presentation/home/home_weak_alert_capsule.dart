part of '../place_map_home_screen.dart';

// 알림 약함 경고 캡슐

/// 알림이 약할 때 상태 알약 오른쪽에 붙는 캡슐 (이슈 #74, #115, #310)
///
/// 배너가 한 줄을 차지하던 것을 알약 안으로 접었다. 경고가 있을 때만 붙고,
/// 알약 전체가 탭 영역이라 따로 누를 곳은 없다. 상세와 켜기 버튼은 상태 카드에 있다.
/// 고장(감시 꺼짐)은 아니라서 빨강이 아니라 경고색(금색)을 쓴다
class _WeakAlertCapsule extends StatelessWidget {
  const _WeakAlertCapsule();

  @override
  Widget build(BuildContext context) {
    final accent = context.appColors.warning;
    final label = context.l10n.placeHomeWeakChip;
    final labelStyle = context.appTextStyles.caption.copyWith(
      color: accent,
      fontWeight: FontWeight.w700,
    );
    const horizontalPadding = AppSpacing.xs;

    return LayoutBuilder(
      builder: (context, constraints) {
        // 폭이 모자라면 글자 > 화살표 순서로 뺌 (좁은 폰·FREE 칩·긴 번역에서 6px 넘침 방지)
        final labelPainter = TextPainter(
          text: TextSpan(text: label, style: labelStyle),
          maxLines: 1,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        const iconOnlyWidth =
            horizontalPadding * 2 + AppIconSize.control + AppStroke.line * 2;
        const iconWithChevronWidth = iconOnlyWidth + AppIconSize.control;
        const labelGap = AppSpacing.xs / 2;
        final isLabelVisible =
            iconWithChevronWidth + labelGap + labelPainter.width <=
            constraints.maxWidth;
        final isChevronVisible = iconWithChevronWidth <= constraints.maxWidth;
        labelPainter.dispose();

        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: AppSpacing.xs / 2,
          ),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.tag),
            border: Border.all(color: accent.withValues(alpha: 0.5)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.notifications_off_outlined,
                size: AppIconSize.control,
                color: accent,
              ),
              if (isLabelVisible) ...[
                const SizedBox(width: AppSpacing.xs / 2),
                Text(label, maxLines: 1, style: labelStyle),
              ],
              if (isChevronVisible)
                Icon(
                  Icons.chevron_right_outlined,
                  size: AppIconSize.control,
                  color: accent,
                ),
            ],
          ),
        );
      },
    );
  }
}

/// 알림 판정이 연속 실패했을 때 상태 알약 오른쪽에 붙는 빨간 캡슐 (#429)
///
/// 경고(금색)가 아니라 고장이라 위험색을 쓴다. 알약 전체가 탭 영역이고,
/// 다시 켜기 버튼은 상태 카드에 있다. 글자가 다 안 들어가면 아이콘만 둔다.
class _DecisionFailureCapsule extends StatelessWidget {
  const _DecisionFailureCapsule();

  @override
  Widget build(BuildContext context) {
    final accent = context.appColors.danger;
    final label = context.l10n.decisionFailureChip;
    final labelStyle = context.appTextStyles.caption.copyWith(
      color: accent,
      fontWeight: FontWeight.w700,
    );
    const horizontalPadding = AppSpacing.xs;

    return LayoutBuilder(
      builder: (context, constraints) {
        final labelPainter = TextPainter(
          text: TextSpan(text: label, style: labelStyle),
          maxLines: 1,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        const iconOnlyWidth = horizontalPadding * 2 + AppIconSize.control;
        const iconWithChevronWidth = iconOnlyWidth + AppIconSize.control;
        const labelGap = AppSpacing.xs / 2;
        // 폭이 모자라면 글자 > 화살표 순서로 뺀다 (좁은 폰에서 4px 넘침 방지)
        final isLabelVisible =
            iconWithChevronWidth + labelGap + labelPainter.width <=
            constraints.maxWidth;
        final isChevronVisible = iconWithChevronWidth <= constraints.maxWidth;
        labelPainter.dispose();

        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: AppSpacing.xs / 2,
          ),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.tag),
            border: Border.all(color: accent.withValues(alpha: 0.5)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: AppIconSize.control,
                color: accent,
              ),
              if (isLabelVisible) ...[
                const SizedBox(width: AppSpacing.xs / 2),
                Text(label, maxLines: 1, style: labelStyle),
              ],
              if (isChevronVisible)
                Icon(
                  Icons.chevron_right_outlined,
                  size: AppIconSize.control,
                  color: accent,
                ),
            ],
          ),
        );
      },
    );
  }
}
