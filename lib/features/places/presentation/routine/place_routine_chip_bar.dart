import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/ui/foundation/app_color_palette.dart';
import '../../../../core/ui/foundation/app_spacing.dart';
import '../../data/place_routine_providers.dart';
import '../../domain/alert_place.dart';
import '../../domain/place_routine.dart';
import '../place_routine_controller.dart';

/// 홈 장소 시트 위 루틴 칩 줄 (#315, #394): 루틴이 없어도 그림
///
/// 상태 2개: 루틴 없음 > 만들기 칩 + 한 줄 설명, 루틴 있음 > 루틴 칩들 + 추가 칩 + 오른쪽 관리 버튼
class PlaceRoutineChipBar extends ConsumerWidget {
  const PlaceRoutineChipBar({
    required this.places,
    required this.onManageRoutines,
    this.onAddRoutine,
    this.addLockedBadge,
    super.key,
  });

  final List<AlertPlace> places;
  final VoidCallback onManageRoutines;

  /// 추가 칩 (프로: 만들기 화면, 무료: 프로 안내 — app 계층이 정함). null 이면 추가 칩 없음
  final VoidCallback? onAddRoutine;

  /// 만들기가 잠겼을 때 추가 칩에 붙일 표시 (PRO 배지). null = 잠기지 않음
  final Widget? addLockedBadge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routines = ref.watch(placeRoutineListProvider).valueOrNull;
    // 읽는 중·실패, 또는 루틴도 추가 칩도 없으면 그릴 것이 없음
    if (routines == null || (routines.isEmpty && onAddRoutine == null)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        0,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      child: routines.isEmpty
          ? _EmptyRoutineRow(
              onAddRoutine: onAddRoutine!,
              addLockedBadge: addLockedBadge,
            )
          : _RoutineChipRow(
              routines: routines,
              places: places,
              onToggleRoutine: (routine) => ref
                  .read(placeRoutineActionsProvider.notifier)
                  .toggle(routine, places),
              onAddRoutine: onAddRoutine,
              onManageRoutines: onManageRoutines,
            ),
    );
  }
}

/// 루틴 없음: 만들기 칩 + 무엇인지 한 줄
class _EmptyRoutineRow extends StatelessWidget {
  const _EmptyRoutineRow({required this.onAddRoutine, this.addLockedBadge});

  final VoidCallback onAddRoutine;
  final Widget? addLockedBadge;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final badge = addLockedBadge;
    return Row(
      children: [
        _AddRoutineChip(
          onPressed: onAddRoutine,
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.routineAdd),
              if (badge != null) ...[
                const SizedBox(width: AppSpacing.xs / 2),
                badge,
              ],
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            l10n.routineHomeHint,
            style: context.appTextStyles.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// 루틴 있음: 가로로 미는 칩들(끝에 추가) + 오른쪽 고정 관리 버튼
class _RoutineChipRow extends StatelessWidget {
  const _RoutineChipRow({
    required this.routines,
    required this.places,
    required this.onToggleRoutine,
    required this.onAddRoutine,
    required this.onManageRoutines,
  });

  final List<PlaceRoutine> routines;
  final List<AlertPlace> places;
  final ValueChanged<PlaceRoutine> onToggleRoutine;
  final VoidCallback? onAddRoutine;
  final VoidCallback onManageRoutines;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final addRoutine = onAddRoutine;
    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final routine in routines) ...[
                  FilterChip(
                    avatar: Icon(
                      Icons.route_outlined,
                      // 켜짐은 아이콘도 금색, 못 누름은 흐리게
                      color: routine.placesIn(places).isEmpty
                          ? context.appColors.textSecondary
                          : routine.isOnFor(places)
                          ? context.appColors.warning
                          : context.appColors.textPrimary,
                    ),
                    label: Text(routine.name),
                    selected: routine.isOnFor(places),
                    // 묶인 장소가 다 지워진 루틴은 누를 수 없음
                    onSelected: routine.placesIn(places).isEmpty
                        ? null
                        : (_) => onToggleRoutine(routine),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
                if (addRoutine != null)
                  _AddRoutineChip(
                    onPressed: addRoutine,
                    tooltip: l10n.routineAdd,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        ActionChip(
          tooltip: l10n.routineManage,
          label: const Icon(Icons.tune_outlined, size: AppIconSize.inline),
          onPressed: onManageRoutines,
        ),
      ],
    );
  }
}

/// 추가 칩: 회색 글자 (채운 루틴 칩과 구분). [label] 이 없으면 ＋ 만
class _AddRoutineChip extends StatelessWidget {
  const _AddRoutineChip({required this.onPressed, this.label, this.tooltip});

  final VoidCallback onPressed;
  final Widget? label;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final plusIcon = Icon(
      Icons.add_outlined,
      size: AppIconSize.inline,
      color: colors.textSecondary,
    );
    final chipLabel = label;
    return ActionChip(
      tooltip: tooltip,
      avatar: chipLabel == null ? null : plusIcon,
      label: chipLabel ?? plusIcon,
      labelStyle: context.appTextStyles.caption.copyWith(
        color: colors.textSecondary,
      ),
      onPressed: onPressed,
    );
  }
}
