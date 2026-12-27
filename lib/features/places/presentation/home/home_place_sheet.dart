part of '../place_map_home_screen.dart';

// 장소 목록 시트와 설정 버튼

/// 하단 시트 — 등록한 장소 목록
class _PlaceSheet extends ConsumerWidget {
  const _PlaceSheet({
    required this.scrollController,
    required this.sheetController,
    required this.sheetStops,
    required this.onContentMeasured,
    required this.places,
    required this.loading,
    required this.failed,
    required this.selectedPlaceId,
    required this.onAddPlace,
    this.onEditPlace,
    this.onUnlockPro,
    this.unlockNudgeAlertCount,
    this.onManageRoutines,
    this.onAddRoutine,
    this.routineAddLockedBadge,
    super.key,
  });

  final ScrollController scrollController;
  final DraggableScrollableController sheetController;

  /// 시트가 붙는 단계 (작은 값부터)
  final List<double> sheetStops;

  /// 목록 내용 높이·보이는 높이 (논리 픽셀)
  final void Function(double content, double viewport) onContentMeasured;

  final List<AlertPlace> places;
  final bool loading;
  final bool failed;
  final String? selectedPlaceId;
  final VoidCallback onAddPlace;
  final void Function(AlertPlace place)? onEditPlace;

  /// 무료 상한으로 추가가 잠겼을 때만 non-null (#294) — 목록 끝에 흐린 예시
  final VoidCallback? onUnlockPro;

  /// 잠금 안내 문구용 알림 횟수 (#366). null = 기본 문구
  final int? unlockNudgeAlertCount;

  /// 루틴 관리 (#315). null 이면 루틴 칩 줄 숨김
  final VoidCallback? onManageRoutines;

  /// 루틴 칩 줄의 추가 칩 (#394). null 이면 추가 칩 없음
  final VoidCallback? onAddRoutine;

  /// 루틴 만들기가 잠겼을 때 추가 칩에 붙일 표시 (#394)
  final Widget? routineAddLockedBadge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final manageRoutines = onManageRoutines;
    return Container(
      // 한 판: 윗선 1px, 안의 장소는 선으로만 나눔
      foregroundDecoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
        border: Border.all(color: context.appColors.outline),
      ),
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Column(
            children: [
              // 손잡이 + 루틴 칩 줄: 목록 밖이라 끌기를 직접 받음
              _SheetDragArea(
                controller: sheetController,
                stops: sheetStops,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 손잡이 + 칩 줄 빈 곳: 끌면 따라 움직이고 누르면 한 단계 (칩은 제 기능)
                    _SheetHandle(
                      controller: sheetController,
                      stops: sheetStops,
                    ),
                    // 루틴 칩 줄 (#315, #394) — 묶을 장소가 있으면 루틴이 없어도, 장소 목록 바로 위
                    if (manageRoutines != null && places.isNotEmpty)
                      PlaceRoutineChipBar(
                        places: places,
                        onManageRoutines: manageRoutines,
                        onAddRoutine: onAddRoutine,
                        addLockedBadge: routineAddLockedBadge,
                      ),
                  ],
                ),
              ),
              Expanded(child: _buildPlaceListOrEmptyState(context, ref)),
            ],
          ),
          // 칩 줄이 없으면 손잡이 높이가 낮음 > 잡는 높이만 넓힘 (겉모양 그대로)
          if (manageRoutines == null || places.isEmpty)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: _sheetGrabHeightPixels,
              child: _SheetDragArea(
                controller: sheetController,
                stops: sheetStops,
                behavior: HitTestBehavior.translucent,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlaceListOrEmptyState(BuildContext context, WidgetRef ref) {
    // **여백을 직접 정한다** (이슈 #228). `ListView` 는 padding 이 없으면
    // 화면의 안전 영역(상태바 높이)을 위 여백으로 넣는다 — 이 목록은 화면
    // 맨 아래 시트 안이라 상태바와 무관한데, 빈 화면 문구가 손잡이 아래로
    // 50pt 넘게 밀려 내려갔다. 아래쪽만 홈 인디케이터만큼 비운다
    final messagePadding = EdgeInsets.only(
      bottom: MediaQuery.paddingOf(context).bottom,
    );

    if (failed) {
      return _fittedList(
        padding: messagePadding,
        sliver: SliverToBoxAdapter(
          // 실패 문구만 두면 앱을 다시 켜는 것 말고 할 일이 없다 — 다시 읽기 버튼 (#396)
          child: EmptyStateMessage(
            title: context.l10n.placeHomeLoadFailed,
            actionLabel: context.l10n.commonRetry,
            onAction: () {
              Diagnostics.log('place', 'home list retry requested');
              ref.invalidate(placeListProvider);
            },
          ),
        ),
      );
    }

    if (loading && places.isEmpty) {
      return _fittedList(
        padding: messagePadding,
        sliver: const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: CenteredLoadingIndicator(),
          ),
        ),
      );
    }

    if (places.isEmpty) {
      // 스크롤 가능해야 시트를 끌어내릴 수 있다
      return _fittedList(
        padding: messagePadding,
        sliver: SliverToBoxAdapter(
          child: PlaceEmptyState(onAddPlace: onAddPlace, compact: true),
        ),
      );
    }

    return _fittedList(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      sliver: SliverList.separated(
        itemCount: places.length + (onUnlockPro == null ? 0 : 1),
        separatorBuilder: (context, _) =>
            Divider(height: AppStroke.line, color: context.appColors.separator),
        itemBuilder: (context, index) {
          final unlock = onUnlockPro;
          if (unlock != null && index == places.length) {
            return _LockedPlacePreview(
              onUnlock: unlock,
              alertCount: unlockNudgeAlertCount,
            );
          }
          final place = places[index];
          return PlaceCard(
            // 지우거나 되돌릴 때 카드가 자리를 옮긴다 — 장소로 짝지어야 상태가
            // 다른 카드로 넘어가지 않는다 (#274)
            key: ValueKey(place.id),
            place: place,
            selected: place.id == selectedPlaceId,
            onTap: () => onEditPlace?.call(place),
            onToggle: (enabled) => ref
                .read(placeActionsProvider.notifier)
                .setEnabled(place.id, enabled: enabled),
            onDelete: () => deletePlaceWithUndo(context, ref, place),
          );
        },
      ),
    );
  }

  /// 시트 목록: 끝에서 앞 내용 높이를 재서 시트 최대 단계에 알림
  Widget _fittedList({required EdgeInsets padding, required Widget sliver}) {
    return CustomScrollView(
      controller: scrollController,
      slivers: [
        SliverPadding(padding: padding, sliver: sliver),
        SliverLayoutBuilder(
          builder: (context, constraints) {
            onContentMeasured(
              constraints.precedingScrollExtent,
              constraints.viewportMainAxisExtent,
            );
            return const SliverToBoxAdapter();
          },
        ),
      ],
    );
  }
}

/// 무료 상한 안내: 흐린 예시 장소 2개 + 가운데 열기 버튼 (#294). 예시는 실제 데이터 아님
/// 문구: 알림을 몇 번 써 본 뒤 > "벌써 N번 울렸어요", 그 전 > "집과 회사, 둘 다" (#366)
class _LockedPlacePreview extends StatelessWidget {
  const _LockedPlacePreview({required this.onUnlock, this.alertCount});

  final VoidCallback onUnlock;
  final int? alertCount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return LockedContentBlur(
      caption: switch (alertCount) {
        final count? => l10n.proLockedPlacesAfterAlerts(count),
        null => l10n.proHeadlinePlaces,
      },
      actionLabel: l10n.proUnlockAction,
      onUnlock: onUnlock,
      child: Column(
        children: [
          _ExamplePlaceRow(
            icon: Icons.home_outlined,
            name: l10n.proLockedExamplePlaceHome,
          ),
          const Divider(height: AppStroke.line),
          _ExamplePlaceRow(
            icon: Icons.train_outlined,
            name: l10n.proLockedExamplePlaceStation,
          ),
        ],
      ),
    );
  }
}

/// 흐린 예시 장소 한 줄 — 실제 장소 카드와 비슷한 높이·모양
class _ExamplePlaceRow extends StatelessWidget {
  const _ExamplePlaceRow({required this.icon, required this.name});

  final IconData icon;
  final String name;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          Icon(icon, color: colors.textSecondary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(name, style: context.appTextStyles.headline)),
          Switch(value: true, onChanged: (_) {}),
        ],
      ),
    );
  }
}

class _SettingsButton extends StatelessWidget {
  const _SettingsButton({required this.onPressed});

  final VoidCallback onPressed;

  /// 보이는 원 바깥으로 더 받는 폭
  static const double slop = AppSpacing.xs;

  @override
  Widget build(BuildContext context) {
    // 떠 있는 버튼은 한 규격으로 (디자인 리뷰 #155) — 모양·크기·탭 범위를
    // 공용 버튼이 정한다. 예전 38×34dp 원은 최소 터치 타깃에도 못 미쳤다
    return FloatingControlButton(
      icon: Icons.settings_outlined,
      onPressed: onPressed,
      semanticLabel: context.l10n.placeHomeSettings,
    );
  }
}

/// 내 위치에서 시작해도 되는가 (이슈 #218)
///
/// 장소가 있으면 장소가 보이는 것이 먼저다. 이미 카메라를 장소에 맞췄다면 늦게 도착한
/// 위치 조회가 그것을 덮어쓰면 안 된다.
@visibleForTesting
bool shouldStartAtCurrentLocation({
  required bool hasPlaces,
  required bool didFitCamera,
}) => !hasPlaces && !didFitCamera;
