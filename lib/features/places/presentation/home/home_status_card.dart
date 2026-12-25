part of '../place_map_home_screen.dart';

// 상태 물방울 안에 그리는 카드와 항목 줄

extension _StatusBubbleCard on _StatusBubbleState {
  // 유리 질감: 뒤 지도를 흐리게 비추는 정도와 카드 불투명도
  static const _glassBlurSigma = 24.0;
  static const _glassOpacity = 0.94;

  Widget _buildCard(BuildContext context) {
    final l10n = context.l10n;
    final semantic = Theme.of(context).extension<AppSemanticColors>()!;
    final colors = context.appColors;

    final monitoringColor = widget.isMonitoring
        ? semantic.statusActive
        : widget.isBroken
        ? semantic.statusInactive
        : colors.textSecondary;

    // 카드 안을 누를 때는 닫지 않는다 — 바깥 탭만 닫는다
    return GestureDetector(
      onTap: () {},
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: _glassBlurSigma,
            sigmaY: _glassBlurSigma,
          ),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: colors.surface.withValues(alpha: _glassOpacity),
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: colors.outline),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.homeStatusSheetTitle,
                  style: context.appTextStyles.sectionLabel,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (widget.hasDecisionFailure) ...[
                  _StatusBubbleRow(
                    icon: Icons.error_outline,
                    color: colors.danger,
                    title: l10n.decisionFailureTitle,
                  ),
                  if (widget.onRestartWatching != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    FilledButton(
                      onPressed: widget.onRestartWatching,
                      child: Text(l10n.decisionFailureRestartButton),
                    ),
                  ],
                  if (widget.shouldOfferProblemReport &&
                      widget.onReportProblem != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    OutlinedButton(
                      onPressed: widget.onReportProblem,
                      child: Text(l10n.decisionFailureReportButton),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                ],
                _StatusBubbleRow(
                  icon: widget.isMonitoring
                      ? Icons.radar_outlined
                      : widget.isBroken
                      ? Icons.warning_amber_outlined
                      : widget.isChecking
                      ? Icons.hourglass_empty_outlined
                      : Icons.pause_circle_outlined,
                  color: monitoringColor,
                  title: widget.isMonitoring
                      ? l10n.placeHomeStatusWatching
                      : widget.isBroken
                      ? l10n.placeHomeStatusOff
                      : widget.isChecking
                      ? l10n.placeHomeStatusChecking
                      : l10n.placeHomeStatusIdle,
                  description: widget.isMonitoring
                      ? l10n.homeStatusWatchingDescription
                      : widget.isBroken
                      ? l10n.homeStatusOffDescription
                      : widget.isChecking
                      ? l10n.homeStatusCheckingDescription
                      : l10n.homeStatusIdleDescription,
                ),
                const SizedBox(height: AppSpacing.sm),
                _StatusBubbleRow(
                  icon: widget.isHeadphoneConnected
                      ? Icons.headphones_outlined
                      : Icons.vibration_outlined,
                  color: widget.isHeadphoneConnected
                      ? semantic.audioBluetooth
                      : colors.textSecondary,
                  title: widget.isHeadphoneConnected
                      ? l10n.placeHomeAudioHeadphones
                      : l10n.placeHomeAudioVibrationOnly,
                  description: widget.isHeadphoneConnected
                      ? l10n.homeAudioHeadphonesDescription
                      : l10n.homeAudioVibrationOnlyDescription,
                ),
                if (widget.isWeak) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _StatusBubbleRow(
                    icon: Icons.notifications_off_outlined,
                    color: colors.warning,
                    title: l10n.placeHomeWeakTitle,
                    description: widget.missingReliability.isEmpty
                        ? l10n.placeHomeWeakPowerSaving
                        : l10n.placeHomeWeakMissing(
                            widget.missingReliability.join(' · '),
                          ),
                  ),
                  if (widget.onFixReliability != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    FilledButton(
                      onPressed: widget.onFixReliability,
                      child: Text(l10n.placeHomeWeakFixButton),
                    ),
                  ],
                ],
                if (widget.isBroken && widget.onFixMonitoring != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  FilledButton(
                    onPressed: widget.onFixMonitoring,
                    child: Text(l10n.homeStatusFixButton),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 아이콘 배지 + 제목 + 한 줄 설명
class _StatusBubbleRow extends StatelessWidget {
  const _StatusBubbleRow({
    required this.icon,
    required this.color,
    required this.title,
    this.description,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? description;

  static const double _badgeDiameter = 40;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 상태 색을 옅게 깐 원 안에 아이콘 — 색만이 아니라 모양으로도 구분
        Container(
          width: _badgeDiameter,
          height: _badgeDiameter,
          decoration: appPanelDecoration(
            context,
            color: Colors.transparent,
            radius: AppRadius.small,
          ),
          child: Icon(icon, size: AppIconSize.control, color: color),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: context.appTextStyles.headline.copyWith(color: color),
              ),
              if (description != null) ...[
                const SizedBox(height: AppSpacing.xs / 2),
                Text(
                  context.keepAllText(description!),
                  style: context.appTextStyles.caption,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
