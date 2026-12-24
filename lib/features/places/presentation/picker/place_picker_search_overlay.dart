part of '../place_map_picker_screen.dart';

// 지도 위 검색창과 결과 목록

/// 검색창 + 결과 목록 오버레이
class _SearchOverlay extends StatelessWidget {
  const _SearchOverlay({
    required this.controller,
    required this.focusNode,
    required this.results,
    required this.searching,
    required this.unavailable,
    required this.onChanged,
    required this.onResultTapped,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final List<PlaceSearchResult> results;
  final bool searching;
  final bool unavailable;
  final ValueChanged<String> onChanged;
  final ValueChanged<PlaceSearchResult> onResultTapped;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 높이를 홈 상단 알약과 같은 48 로 — 지도 위 보조 요소는 한
            // 높이로 선다 (디자인 리뷰 #155. 예전엔 이것만 42 였다)
            SizedBox(
              height: AppControlSize.floating,
              child: Material(
                color: context.appColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  side: BorderSide(color: context.appColors.outline),
                ),
                child: TextField(
                  textAlignVertical: TextAlignVertical.center,
                  controller: controller,
                  focusNode: focusNode,
                  onChanged: onChanged,
                  // 바깥(지도·결과 목록·패널)을 누르면 키보드를 내린다 (이슈 #228).
                  // iOS 는 기본으로 내려주지 않는다
                  onTapOutside: (_) => focusNode.unfocus(),
                  textInputAction: TextInputAction.search,
                  style: context.appTextStyles.body,
                  decoration: InputDecoration(
                    hintText: context.l10n.placeSearchHint,
                    hintStyle: context.appTextStyles.caption,
                    // 선은 바깥 판이 그림 > 테마의 입력 선은 끔
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_outlined,
                      size: AppIconSize.standard,
                    ),
                    suffixIcon: searching
                        ? const Padding(
                            padding: EdgeInsets.all(AppSpacing.xs),
                            child: InlineLoadingIndicator(),
                          )
                        : controller.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(
                              Icons.close_outlined,
                              size: AppIconSize.standard,
                            ),
                            tooltip: context.l10n.commonClearSearch,
                            onPressed: () {
                              controller.clear();
                              onChanged('');
                            },
                          ),
                  ),
                ),
              ),
            ),

            if (unavailable)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: _SearchMessage(context.l10n.placeSearchUnavailable),
              )
            else if (results.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: AppSpacing.xs),
                constraints: const BoxConstraints(maxHeight: 280),
                decoration: appPanelDecoration(context, isControl: true),
                child: ListView.separated(
                  shrinkWrap: true,
                  // 결과를 훑어 내리면 키보드가 비켜준다 (이슈 #228)
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  itemCount: results.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: context.appColors.separator),
                  itemBuilder: (context, index) {
                    final result = results[index];
                    return ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.place_outlined,
                        size: AppIconSize.standard,
                      ),
                      title: Text(
                        result.name.isEmpty
                            ? context.l10n.placeSearchUnnamed
                            : result.name,
                        style: context.appTextStyles.body,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: result.address.isEmpty
                          ? null
                          : Text(
                              result.address,
                              style: context.appTextStyles.caption,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                      onTap: () => onResultTapped(result),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SearchMessage extends StatelessWidget {
  const _SearchMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: appPanelDecoration(context, isControl: true),
      child: Text(
        context.keepAllText(message),
        style: context.appTextStyles.caption,
      ),
    );
  }
}
