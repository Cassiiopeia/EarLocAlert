part of '../place_map_picker_screen.dart';

// 지도 아래 반경 슬라이더와 확인 버튼

class _PickerPanel extends StatelessWidget {
  const _PickerPanel({
    required this.radius,
    required this.onRadiusChanged,
    required this.onRadiusChangeEnd,
    required this.onConfirm,
  });

  final double radius;
  final ValueChanged<double> onRadiusChanged;
  final ValueChanged<double> onRadiusChangeEnd;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(AppSpacing.sm),
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: context.appColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 폼의 반경 칸과 같은 제목 줄 — 같은 값을 두 화면이 다른 모양으로
            // 보여주고 있었다 (이슈 #228)
            SectionTitleWithTrailingValue(
              context.l10n.placeFormRadiusLabel,
              trailing: context.l10n.placeFormRadiusValue(radius.round()),
            ),
            Slider(
              value: radius,
              min: PlaceValidator.minRadiusMeters.toDouble(),
              max: PlaceValidator.maxRadiusMeters.toDouble(),
              divisions: 39,
              onChanged: onRadiusChanged,
              onChangeEnd: onRadiusChangeEnd,
            ),
            Text(
              context.keepAllText(context.l10n.placePickerPinHint),
              style: context.appTextStyles.caption,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            // 색·모양은 테마가 정한다 — 화면에서 다시 칠하지 않는다
            FilledButton(
              onPressed: onConfirm,
              child: Text(context.l10n.placePickerConfirm),
            ),
          ],
        ),
      ),
    );
  }
}
