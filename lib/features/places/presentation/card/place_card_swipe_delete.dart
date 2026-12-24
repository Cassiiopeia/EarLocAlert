part of '../place_card.dart';

/// 카드를 왼쪽으로 밀어 삭제한다 (이슈 #205).
///
/// 예전에는 길게 눌러야만 지워졌다. 눈에 보이는 단서가 없어 모르면 찾을 수
/// 없었고, 움직임도 없어 투박했다. 밀면 뒤에서 삭제가 드러나는 방식은
/// 목록 앱에서 이미 익숙한 문법이다.
///
/// **확인 창을 띄우지 않는다.** 삭제 직후 "되돌리기"가 있어 실수는 복구된다.
/// 지울 때마다 한 번 더 묻는 것은 부드러움을 해친다.
///
/// 되돌릴 수 없는 삭제(알림음·진단 기록)는 확인 창을 그대로 유지한다.
class _SwipeToDelete extends StatefulWidget {
  const _SwipeToDelete({
    super.key,
    required this.child,
    required this.onDelete,
    required this.semanticLabel,
  });

  final Widget child;
  final VoidCallback onDelete;
  final String semanticLabel;

  @override
  State<_SwipeToDelete> createState() => _SwipeToDeleteState();
}

class _SwipeToDeleteState extends State<_SwipeToDelete> {
  /// 미는 정도 0~1. 배경 농도와 아이콘 크기가 이것을 따라간다.
  final _progress = ValueNotifier<double>(0);

  /// 놓은 직후 true. [Dismissible] 은 `onDismissed` 뒤에 **같은 프레임
  /// 안에 트리에서 빠져야** 한다 — 저장소에서 지워진 목록이 다시 흘러오기
  /// 전에 다음 프레임이 그려지면 "dismissed widget is still part of the
  /// tree" 로 죽는다. 그래서 목록 갱신을 기다리지 않고 스스로 접는다.
  bool _dismissed = false;

  /// 삭제로 확정되는 거리 (카드 폭 대비). 절반이면 한 손 엄지로 닿는다
  static const _threshold = 0.4;

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  void _onDismissed(DismissDirection _) {
    setState(() => _dismissed = true);
    widget.onDelete();
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();

    // 스와이프는 스크린리더로 할 수 없다 — 같은 동작을 접근성 액션으로도 연다
    //
    // `container` 가 없으면 액션이 부모 노드로 합쳐져 카드 한 장의 동작이
    // 아니라 화면 전체의 동작이 된다
    return Semantics(
      container: true,
      customSemanticsActions: {
        CustomSemanticsAction(label: widget.semanticLabel): widget.onDelete,
      },
      child: Dismissible(
        // 자식이 하나뿐이라 유일성은 필요 없다. 다만 위젯이 다시 만들어질 때
        // 바뀌는 키(ObjectKey 등)를 쓰면 미는 도중 상태가 초기화된다
        key: const ValueKey('swipe-delete'),
        direction: DismissDirection.endToStart,
        dismissThresholds: const {DismissDirection.endToStart: _threshold},
        // 놓았을 때 확정·복귀가 끊기지 않도록 기본보다 약간 느긋하게
        movementDuration: const Duration(milliseconds: 260),
        resizeDuration: const Duration(milliseconds: 220),
        onUpdate: (details) => _progress.value = details.progress,
        onDismissed: _onDismissed,
        // **삭제 배경을 `background` 로 두지 않는다** (이슈 #266). Dismissible 은
        // background 를 "밀려서 드러난 사각형"으로만 잘라 그려서, 카드의 둥근
        // 오른쪽 모서리 틈으로 검은 바탕이 비치고 빨간 영역의 왼쪽이 직각이 됐다.
        // 대신 카드와 함께 움직이는 자식 안에서 카드 뒤로 깔아 모서리 뒤까지
        // 빨간색이 이어지게 한다
        child: Stack(
          // 판이 카드 오른쪽 밖으로 나가야 하므로 잘라내지 않는다
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(child: _DeletePanel(progress: _progress)),
            widget.child,
          ],
        ),
      ),
    );
  }
}

/// 밀었을 때 카드 뒤에 드러나는 삭제 판.
///
/// 처음에는 은은하다가 확정 거리에 가까워질수록 진해지고 아이콘이 커진다 —
/// "여기까지 밀면 지워진다"가 손끝에서 읽힌다.
///
/// **줄의 자식으로 줄과 함께 움직인다.** 줄 오른쪽 끝에서부터 빨간색이 이어진다.
///
/// **레이아웃은 밀기와 무관하게 고정이고 그리기만 바뀐다.** [Dismissible] 은
/// 드래그 중에 자기 크기를 읽는데, 그 사이 자식의 레이아웃이 바뀌면 "레이아웃이
/// 더럽혀진 render object 의 크기를 읽을 수 없다"로 죽는다. 판은 [CustomPaint],
/// 아이콘은 [FractionalTranslation] 으로 움직여 레이아웃을 건드리지 않는다.
class _DeletePanel extends StatelessWidget {
  const _DeletePanel({required this.progress});

  final ValueListenable<double> progress;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _DeletePanelPainter(progress, context.appColors.danger),
          ),
        ),
        Positioned.fill(
          child: ValueListenableBuilder<double>(
            valueListenable: progress,
            builder: (context, value, _) {
              // 확정 거리에서 1 이 되도록 정규화한다
              final t = deleteSwipeIntensity(value);
              // 밀지 않았으면 투명 — 지우지 않고 투명으로 두는 이유는 위 설명대로
              // 레이아웃을 바꾸지 않기 위해서다
              return Opacity(
                opacity: value <= 0 ? 0 : 1,
                // 카드 폭의 [value] 만큼 오른쪽으로 — 카드가 그만큼 왼쪽에 있으므로
                // 아이콘은 밀기 전 줄의 오른쪽 끝에 머문다
                child: FractionalTranslation(
                  translation: Offset(value, 0),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.md),
                      child: Transform.scale(
                        scale: 0.85 + 0.3 * t,
                        child: Icon(
                          Icons.delete_outlined,
                          size: AppIconSize.standard,
                          // 진해진 배경 위에서는 아이콘이 배경색과 섞이므로 밝게 바꾼다
                          color: Color.lerp(
                            context.appColors.danger,
                            context.appColors.textPrimary,
                            t,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// 삭제 판이 그려지는 영역. [size] 는 밀기 전 줄의 크기
///
/// 줄 오른쪽 끝에서 [progress] × 폭만큼. 줄은 그만큼 왼쪽에 있으므로 화면에서는
/// 원래 줄의 오른쪽 끝에 맞음. 밀지 않았으면 비어 있음
@visibleForTesting
Rect? deletePanelRect(Size size, double progress) {
  if (progress <= 0) return null;
  return Rect.fromLTRB(
    size.width,
    0,
    size.width + progress * size.width,
    size.height,
  );
}

class _DeletePanelPainter extends CustomPainter {
  _DeletePanelPainter(this.progress, this.color) : super(repaint: progress);

  final ValueListenable<double> progress;

  /// 그리는 쪽엔 context 가 없어 테마 색을 받아 둔다
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = deletePanelRect(size, progress.value);
    if (rect == null) return;
    final t = deleteSwipeIntensity(progress.value);
    canvas.drawRect(
      rect,
      Paint()..color = color.withValues(alpha: 0.14 + 0.5 * t),
    );
  }

  @override
  bool shouldRepaint(_DeletePanelPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
