part of 'alert_screen.dart';

/// 다시 깨우기를 기다리는 화면 (#562): 남은 시간 + 끄기
class SnoozeWaitingView extends StatefulWidget {
  const SnoozeWaitingView({
    required this.placeName,
    required this.dueAt,
    required this.onStop,
    this.isDelivered = false,
    this.warning,
    super.key,
  });

  final String placeName;

  /// UTC
  final DateTime dueAt;
  final VoidCallback onStop;

  /// 예약 알림으로 이미 알린 뒤: 남은 시간 대신 시간이 됐다고 표시
  final bool isDelivered;
  final String? warning;

  @override
  State<SnoozeWaitingView> createState() => _SnoozeWaitingViewState();
}

class _SnoozeWaitingViewState extends State<SnoozeWaitingView> {
  static const Duration _tick = Duration(seconds: 1);

  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_tick, (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  String get _remaining {
    final left = widget.dueAt.difference(DateTime.now().toUtc());
    final seconds = left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final note = widget.warning;
    return Scaffold(
      backgroundColor: context.appColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Column(
                    children: [
                      Text(
                        context.keepAllText(widget.placeName),
                        style: context.appTextStyles.alertPlaceName,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        widget.isDelivered
                            ? context.l10n.snoozeDelivered
                            : context.l10n.snoozeCountdown(_remaining),
                        style: context.appTextStyles.displayLarge,
                        textAlign: TextAlign.center,
                      ),
                      if (note != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          context.keepAllText(note),
                          style: context.appTextStyles.caption,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            _DismissButton(
              onPressed: widget.onStop,
              height: _dismissHeightWithMap,
            ),
          ],
        ),
      ),
    );
  }
}
