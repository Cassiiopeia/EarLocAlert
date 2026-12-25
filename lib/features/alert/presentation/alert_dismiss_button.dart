part of 'alert_screen.dart';

class _DismissButton extends StatelessWidget {
  const _DismissButton({required this.onPressed, required this.height});

  final VoidCallback onPressed;

  /// 보이는 높이. 실제로 눌리는 범위는 이보다 넓다 — 아래 주석 참조
  final double height;

  @override
  Widget build(BuildContext context) {
    // **보이는 크기와 누를 수 있는 범위를 분리한다** (이슈 #142).
    //
    // 지도를 넣느라 버튼을 줄였는데, 이 버튼은 버스에서 화면을 보지 않고
    // 엄지로 누르는 용도다. 빗나가면 진동이 계속되고 그 경험이 반복되면
    // 앱을 지운다. 주변 여백까지 탭을 받아 눈에 보이는 것보다 넉넉하게
    // 잡는다 — 여백에는 누를 것이 없으므로 오작동 위험이 없다.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
            ),
            // 긴 말·큰 글자에서도 잘리지 않게 한 줄로 줄여 맞춤
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                context.l10n.alertScreenDismiss,
                maxLines: 1,
                style: context.appTextStyles.displayLarge.copyWith(
                  color: context.appColors.onAccent,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
