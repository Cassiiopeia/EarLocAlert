part of '../place_map_home_screen.dart';

// 상단 알약을 누르면 알약 밑으로 흘러내리듯 펼쳐지는 상태 물방울 (이슈 #306)

/// 상태 물방울: 감시 상태 + 이어폰 상태 + (고장이면) 해결 버튼
///
/// 진입 > 알약 왼쪽 끝을 기점으로 아래로 늘어나며 펼침 / 퇴장 > 알약으로 되감김
/// 바깥을 누르면 닫힌다 — 모달이 아니라 지도 위에 얹힌 팝업이다
class _StatusBubble extends StatefulWidget {
  const _StatusBubble({
    required this.isOpen,
    required this.isMonitoring,
    required this.isBroken,
    required this.isChecking,
    required this.isHeadphoneConnected,
    required this.isWeak,
    required this.onDismiss,
    this.missingReliability = const [],
    this.hasDecisionFailure = false,
    this.shouldOfferProblemReport = false,
    this.onRestartWatching,
    this.onReportProblem,
    this.onFixMonitoring,
    this.onFixReliability,
  });

  final bool isOpen;

  final bool isMonitoring;
  final bool isBroken;
  final bool isChecking;
  final bool isHeadphoneConnected;

  /// 알림이 약한가 — 켜지면 항목과 켜기 버튼이 붙는다 (이슈 #310)
  final bool isWeak;
  final VoidCallback onDismiss;

  /// 아직 켜지지 않은 신뢰성 권한 이름 (이슈 #115)
  final List<String> missingReliability;

  /// 알림 판정이 연속 실패해 동작하지 않는가 (#429)
  final bool hasDecisionFailure;

  /// 다시 켰는데도 실패가 이어져 "문제 신고"를 보여주는가 (#429)
  final bool shouldOfferProblemReport;

  /// 감시 다시 켜기 / 문제 신고 (#429)
  final VoidCallback? onRestartWatching;
  final VoidCallback? onReportProblem;

  /// 고장일 때만 쓴다 — 권한 화면으로 보내는 해결 경로
  final VoidCallback? onFixMonitoring;

  /// 약한 알림일 때만 쓴다 — 빠진 권한을 켜러 가는 경로
  final VoidCallback? onFixReliability;

  @override
  State<_StatusBubble> createState() => _StatusBubbleState();
}

class _StatusBubbleState extends State<_StatusBubble>
    with SingleTickerProviderStateMixin {
  static const _hiddenScale = 0.25;

  // 알약 높이 + 위 여백 + 알약과 물방울 사이 틈
  static const _pillGap = AppSpacing.xs;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
    reverseDuration: const Duration(milliseconds: 200),
    value: widget.isOpen ? 1 : 0,
  );

  // 가로는 살짝 넘쳤다 돌아오고(물방울이 퍼지는 느낌), 세로는 부드럽게 흘러내린다
  late final Animation<double> _scaleX = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutBack,
    reverseCurve: Curves.easeInCubic,
  );
  late final Animation<double> _scaleY = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutQuint,
    reverseCurve: Curves.easeInCubic,
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.5, curve: Curves.easeOut),
    reverseCurve: Curves.easeIn,
  );

  @override
  void didUpdateWidget(_StatusBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isOpen == oldWidget.isOpen) return;
    // 동작 줄이기: 펼침·접힘 없이 바로
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = widget.isOpen ? 1 : 0;
    } else if (widget.isOpen) {
      unawaited(_controller.forward());
    } else {
      unawaited(_controller.reverse());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, bubble) {
        // 완전히 닫히면 터치도 그리기도 하지 않는다
        if (_controller.isDismissed) return const SizedBox.shrink();
        return Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onDismiss,
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                // 알약 바로 밑 — 알약과 같은 왼쪽 선에서 시작한다
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  MediaQuery.paddingOf(context).top +
                      AppSpacing.sm +
                      AppControlSize.floating +
                      _pillGap,
                  AppSpacing.sm,
                  0,
                ),
                child: Opacity(
                  opacity: _fade.value.clamp(0.0, 1.0),
                  child: Transform.scale(
                    alignment: Alignment.topLeft,
                    scaleX: _hiddenScale + (1 - _hiddenScale) * _scaleX.value,
                    scaleY: _hiddenScale + (1 - _hiddenScale) * _scaleY.value,
                    child: bubble,
                  ),
                ),
              ),
            ),
          ),
        );
      },
      // 카드는 애니메이션마다 다시 만들지 않는다
      child: _buildCard(context),
    );
  }
}
