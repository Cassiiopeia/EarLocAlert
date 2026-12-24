import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../../../core/ui/feedback/app_feedback.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/alert_direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/ui/foundation/alert_direction_appearance.dart';
import '../../../core/ui/foundation/app_color_palette.dart';
import '../../../core/ui/foundation/app_semantic_colors.dart';
import '../../../core/ui/foundation/app_spacing.dart';
import '../domain/alert_place.dart';
import 'alert_schedule_summary.dart';
import 'place_list_controller.dart';

part 'card/place_card_swipe_delete.dart';

/// 장소 한 건 (docs/06-UX.md)
///
/// 한 판 위의 줄. 꺼진 장소는 글자가 회색으로 가라앉고, 켜짐은 토글이 말함
/// (이슈 #88 · #491)
///
/// 지도 홈의 시트와 목록 양쪽에서 쓴다.
class PlaceCard extends StatelessWidget {
  const PlaceCard({
    required this.place,
    required this.onTap,
    required this.onToggle,
    required this.onDelete,
    this.selected = false,
    super.key,
  });

  final AlertPlace place;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  /// 지도에서 마커를 눌러 지목된 상태.
  ///
  /// 활성/비활성(글자 명도)과 **다른 축이라 바탕 층과 테두리로 표현한다.**
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final semantic = Theme.of(context).extension<AppSemanticColors>()!;
    final enabled = place.enabled;

    final foreground = enabled
        ? context.appColors.textPrimary
        : context.appColors.textSecondary;
    final secondary = context.appColors.textSecondary;

    // 목록 아이콘은 회색. 방향은 모양과 문구로, 방향 색은 지도 원에만 (#491)
    final (directionIcon, directionLabel, _) = describeDirection(
      place.direction,
      semantic,
      context.l10n,
    );

    // 토글 전환을 부드럽게 — 기존에 정의된 모션(지도 홈 시트의
    // 200ms easeOut)을 그대로 쓴다. 잉크 리플이 색 위에 그려지도록
    // Material 은 투명으로 두고 색은 AnimatedContainer 가 든다.
    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      // 삭제 판이 비치지 않게 줄 바탕은 불투명
      color: selected ? context.appColors.elevated : context.appColors.surface,
      foregroundDecoration: selected
          ? BoxDecoration(border: Border.all(color: context.appColors.outline))
          : null,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              children: [
                Icon(
                  directionIcon,
                  size: AppIconSize.control,
                  color: context.appColors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        place.name,
                        style: context.appTextStyles.body.copyWith(
                          color: foreground,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.l10n.placeRadiusInfo(
                          directionLabel,
                          place.radiusMeters,
                        ),
                        style: context.appTextStyles.caption.copyWith(
                          color: secondary,
                        ),
                      ),
                      // 한 번만 장소 (#328): 울려서 꺼졌으면 다시 켜라고 알림
                      if (place.ringsOnce) ...[
                        const SizedBox(height: 2),
                        Text(
                          !enabled && place.hasRung
                              ? context.l10n.placeRungDoneInfo
                              : context.l10n.placeRingsOnceInfo,
                          style: context.appTextStyles.caption.copyWith(
                            color: secondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      // 시간대가 걸려 있으면 드러낸다 — 창 밖이라 안 울린
                      // 것을 알 방법이 없으면 사용자는 앱을 믿지 못한다
                      // (F4.5 와 같은 이유, 이슈 #81)
                      if (place.schedules.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          describeSchedules(context.l10n, place.schedules),
                          style: context.appTextStyles.caption.copyWith(
                            color: secondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                // 활성 토글은 삭제와 분리한다 (F1.7)
                Switch(value: enabled, onChanged: onToggle),
              ],
            ),
          ),
        ),
      ),
    );

    return _SwipeToDelete(
      // 장소마다 밀기 상태를 따로 둔다 (#274). 키가 없으면 지운 카드의 "접힘"
      // 상태가 그 자리로 올라온 다음 카드에 남아 빈 칸으로 그려졌다
      key: ValueKey(place.id),
      semanticLabel: context.l10n.placeSwipeDeleteLabel,
      onDelete: onDelete,
      child: card,
    );
  }
}

/// 밀기 정도(0~1, 카드 폭 대비)를 확정 거리에서 1 이 되는 세기로 바꾼다
@visibleForTesting
double deleteSwipeIntensity(double progress) =>
    (progress / _SwipeToDeleteState._threshold).clamp(0.0, 1.0);

/// 알림 방향의 아이콘·문구·색.
///
/// 카드와 지도 마커가 같은 규칙을 쓰도록 한 곳에 둔다 — 색만으로 구분하지
/// 않고 아이콘·텍스트를 병행한다 (색각 이상 대응, docs/06-UX.md).
(IconData, String, Color) describeDirection(
  AlertDirection direction,
  AppSemanticColors semantic,
  AppLocalizations l10n,
) => switch (direction) {
  AlertDirection.enter => (
    direction.outlinedIcon,
    l10n.placeDirectionEnter,
    direction.colorFrom(semantic),
  ),
  AlertDirection.exit => (
    direction.outlinedIcon,
    l10n.placeDirectionExit,
    direction.colorFrom(semantic),
  ),
  AlertDirection.both => (
    direction.outlinedIcon,
    l10n.placeDirectionBoth,
    direction.colorFrom(semantic),
  ),
};

/// 삭제는 실수를 되돌릴 수 있어야 한다.
///
/// 목록과 지도 시트가 같은 동작을 하도록 함수로 뺐다.
Future<void> deletePlaceWithUndo(
  BuildContext context,
  WidgetRef ref,
  AlertPlace place,
) async {
  // await 뒤에는 context 를 믿을 수 없다 — 먼저 잡아둔다
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  final actions = ref.read(placeActionsProvider.notifier);

  final deleted = await actions.delete(place.id);
  if (deleted == null) return;
  showPlaceDeletedSnack(messenger, l10n, actions, deleted);
}

/// "삭제됨 · 되돌리기" 안내.
///
/// 편집 화면에서 지울 때는 화면이 먼저 닫히므로 `BuildContext` 를 쓸 수
/// 없다. 그래서 messenger 를 받는 형태로 분리했다 — 앱 최상단의
/// `ScaffoldMessenger` 는 화면이 닫혀도 남아 안내가 이전 화면 위에 뜬다.
void showPlaceDeletedSnack(
  ScaffoldMessengerState messenger,
  AppLocalizations l10n,
  PlaceActions actions,
  DeletedPlace deleted,
) {
  showSnackBarWithActionButton(
    messenger,
    message: l10n.placeDeleted(deleted.place.name),
    actionLabel: l10n.placeUndo,
    onActionPressed: () async {
      final allowedCount = await actions.restore(deleted);
      // 되살리지 못하면 이유 안내 (#464)
      if (allowedCount != null) {
        showToastOnMessenger(messenger, l10n.placeErrorLimit(allowedCount));
      }
    },
  );
}
