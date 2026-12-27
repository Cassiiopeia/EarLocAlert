part of '../place_map_home_screen.dart';

// 장소 시트 머리(손잡이·루틴 칩 줄): 끌기·누르기로 시트 직접 이동

/// 이보다 빠르게 놓으면 위치와 무관하게 그 방향의 다음 단계 (논리 픽셀/초)
const double _sheetFlingPixelsPerSecond = 700;
const Duration _sheetSnapDuration = Duration(milliseconds: 260);

/// 손잡이 영역의 최소 잡는 높이 (논리 픽셀)
const double _sheetGrabHeightPixels = 44;

/// 단계 비교 허용 오차 (화면 높이 비율)
const double _sheetStopTolerance = 0.005;

double? _nextStopAbove(List<double> stops, double size) =>
    stops.where((stop) => stop > size + _sheetStopTolerance).firstOrNull;

double? _nextStopBelow(List<double> stops, double size) =>
    stops.where((stop) => stop < size - _sheetStopTolerance).lastOrNull;

void _animateSheet(DraggableScrollableController controller, double size) {
  unawaited(
    controller.animateTo(
      size,
      duration: _sheetSnapDuration,
      curve: Curves.easeOutCubic,
    ),
  );
}

/// 누르기: 다음 단계, 최대에서는 처음 단계
void _stepSheet(DraggableScrollableController controller, List<double> stops) {
  if (!controller.isAttached) return;
  _animateSheet(
    controller,
    _nextStopAbove(stops, controller.size) ??
        _PlaceMapHomeScreenState._sheetInitial,
  );
}

/// `DraggableScrollableSheet` 는 안의 목록을 끌 때만 움직임 > 목록 밖 영역은 컨트롤러로 이동
class _SheetDragArea extends StatelessWidget {
  const _SheetDragArea({
    required this.controller,
    required this.stops,
    this.behavior = HitTestBehavior.opaque,
    this.child,
  });

  final DraggableScrollableController controller;

  /// 붙는 단계 (작은 값부터, 화면 높이 비율)
  final List<double> stops;
  final HitTestBehavior behavior;
  final Widget? child;

  /// 손가락을 따라 이동 (접힘 ~ 최대 범위)
  void _follow(DragUpdateDetails details) {
    if (!controller.isAttached) return;
    final delta = controller.pixelsToSize(details.primaryDelta ?? 0);
    controller.jumpTo((controller.size - delta).clamp(stops.first, stops.last));
  }

  /// 놓은 속도 > 그 방향의 다음 단계, 느리면 가장 가까운 단계
  void _snap(double pixelsPerSecond) {
    if (!controller.isAttached) return;
    final size = controller.size;
    final target = pixelsPerSecond < -_sheetFlingPixelsPerSecond
        ? _nextStopAbove(stops, size) ?? stops.last
        : pixelsPerSecond > _sheetFlingPixelsPerSecond
        ? _nextStopBelow(stops, size) ?? stops.first
        : stops.reduce((a, b) => (a - size).abs() <= (b - size).abs() ? a : b);
    _animateSheet(controller, target);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: behavior,
      excludeFromSemantics: true,
      onTap: () => _stepSheet(controller, stops),
      onVerticalDragUpdate: _follow,
      onVerticalDragEnd: (details) => _snap(details.primaryVelocity ?? 0),
      onVerticalDragCancel: () => _snap(0),
      child: child,
    );
  }
}

/// 손잡이 막대 + 화면 읽기 도구용 이름·동작
class _SheetHandle extends StatelessWidget {
  const _SheetHandle({required this.controller, required this.stops});

  final DraggableScrollableController controller;
  final List<double> stops;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, child) {
        final isExpanded =
            controller.isAttached &&
            controller.size >= stops.last - _sheetStopTolerance;
        return Semantics(
          container: true,
          button: true,
          label: isExpanded
              ? l10n.placeHomeSheetCollapse
              : l10n.placeHomeSheetExpand,
          onTap: () => _stepSheet(controller, stops),
          child: child,
        );
      },
      child: Container(
        width: double.infinity,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Container(
          width: 36,
          height: 4,
          decoration: BoxDecoration(
            color: context.appColors.outline,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
      ),
    );
  }
}
