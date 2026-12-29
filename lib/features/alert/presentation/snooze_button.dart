part of 'alert_screen.dart';

/// 다시 깨우기 알약 (#562)
///
/// `알림 끄기` 와 좌우 끝을 맞추고, 채우지 않은 모양으로 구분
class SnoozeButton extends StatelessWidget {
  const SnoozeButton({
    required this.minutes,
    required this.isLast,
    required this.onPressed,
    this.warning,
    super.key,
  });

  final int minutes;

  /// 이번이 마지막 다시 깨우기
  final bool isLast;
  final VoidCallback onPressed;

  /// 놓칠 수 있는 기기에서만 (iPhone 알람 권한 없음)
  final String? warning;

  static const double _height = 52;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final note = warning;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            height: _height,
            child: OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.textPrimary,
                shape: const StadiumBorder(),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  isLast
                      ? context.l10n.snoozeButtonLast(minutes)
                      : context.l10n.snoozeButton(minutes),
                  maxLines: 1,
                  style: context.appTextStyles.body,
                ),
              ),
            ),
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                context.keepAllText(note),
                style: context.appTextStyles.caption,
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}
