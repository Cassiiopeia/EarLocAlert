import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/entitlement/feature_access_controller.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/ui/foundation/app_color_palette.dart';
import '../../../core/ui/foundation/app_spacing.dart';
import '../domain/pro_offer_entry.dart';
import 'pro_offer_sheet.dart';

/// 등급 표시 칩 (#294): 무료 FREE(누르면 프로 안내), 프로 PRO. 결제가 없는 플랫폼은 숨김
class PlanBadgeChip extends ConsumerWidget {
  const PlanBadgeChip({super.key, this.entry = ProOfferEntry.homeChip});

  /// 프로 안내를 연 자리
  final ProOfferEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(featureAccessControllerProvider);
    if (!access.isPaywallEnabled) return const SizedBox.shrink();
    // 지도 위 알약: 바탕이 없으면 지도 글자가 비침 (#542)
    final chip = DecoratedBox(
      decoration: ShapeDecoration(
        color: context.appColors.surface,
        shape: const StadiumBorder(),
      ),
      child: PlanLabel(isPro: access.isPro, size: AppPlanBadgeSize.header),
    );
    if (access.isPro) return chip;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showProOfferSheet(context, entry: entry),
        // 알약은 작아서 최소 터치 크기까지 탭을 받는다
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppControlSize.floating,
            minHeight: AppControlSize.floating,
          ),
          child: Center(widthFactor: 1, heightFactor: 1, child: chip),
        ),
      ),
    );
  }
}

/// PRO / FREE 알약: PRO 는 강조색 > 금색 테두리, FREE 는 회색 1px 선
class PlanLabel extends StatelessWidget {
  const PlanLabel({
    super.key,
    required this.isPro,
    this.size = AppPlanBadgeSize.inline,
  });

  final bool isPro;
  final AppPlanBadgeSize size;

  // 대문자 사이 자간
  static const double _letterSpacing = 0.6;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final label = Padding(
      // 자간은 마지막 글자 뒤에도 붙어 왼쪽에 같은 만큼 더함 (좌우 가운데)
      padding: EdgeInsets.fromLTRB(
        size.horizontalPadding + _letterSpacing,
        size.verticalPadding,
        size.horizontalPadding,
        size.verticalPadding,
      ),
      child: Text(
        isPro ? context.l10n.proChipPro : context.l10n.proChipFree,
        maxLines: 1,
        style: context.appTextStyles.caption.copyWith(
          fontSize: size.fontSize,
          color: isPro ? colors.textPrimary : colors.textSecondary,
          fontWeight: FontWeight.w700,
          letterSpacing: _letterSpacing,
          // 줄 높이를 글자 크기로: 위아래 여백이 고르게
          height: 1,
          leadingDistribution: TextLeadingDistribution.even,
        ),
      ),
    );
    if (isPro) {
      return CustomPaint(
        painter: _ProOutlinePainter([colors.accent, colors.highlight]),
        child: label,
      );
    }
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: StadiumBorder(side: BorderSide(color: colors.outline)),
      ),
      child: label,
    );
  }
}

/// PRO 알약의 그라데이션 테두리
class _ProOutlinePainter extends CustomPainter {
  const _ProOutlinePainter(this.gradientColors);

  final List<Color> gradientColors;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = (Offset.zero & size).deflate(
      AppPlanBadgeSize.strokeWidth / 2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bounds, const Radius.circular(AppRadius.pill)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = AppPlanBadgeSize.strokeWidth
        ..shader = LinearGradient(colors: gradientColors).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(_ProOutlinePainter oldDelegate) =>
      !listEquals(oldDelegate.gradientColors, gradientColors);
}
