import 'package:flutter/material.dart';

import '../../text/keep_all.dart';
import '../foundation/app_color_palette.dart';
import '../foundation/app_spacing.dart';
import 'app_panel_decoration.dart';

/// iOS 설정 앱식 묶음 (이슈 #272)
///
/// 작고 굵은 머리글 + 1px 선을 두른 판 + 행 사이 1px 선 (#491). 화면마다 칸 제목과 목록을
/// 따로 짜면 간격과 선 굵기가 제각각이 된다 — 묶음은 이것 하나로 만든다.
class GroupedListSection extends StatelessWidget {
  const GroupedListSection({
    this.header,
    this.footer,
    required this.children,
    this.dividerIndent = 0,
    this.headerIndent = AppSpacing.sm,
    super.key,
  });

  final String? header;

  /// 묶음 아래 설명 — 이 묶음이 무엇을 정하는지
  final String? footer;
  final List<Widget> children;
  final double dividerIndent;

  /// 머리글 왼쪽 여백. 설정처럼 목록만 있는 화면은 카드 안쪽 글자에 맞추고(기본),
  /// 폼처럼 다른 칸 제목과 나란한 곳은 0 으로 둔다
  final double headerIndent;

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (header != null)
          Padding(
            padding: EdgeInsets.fromLTRB(
              headerIndent,
              0,
              AppSpacing.sm,
              AppSpacing.xs,
            ),
            child: Text(header!, style: context.appTextStyles.sectionLabel),
          ),
        // 판 선은 위에 덧그림 > 누름 물결이 선을 덮지 않음
        Container(
          foregroundDecoration: appPanelDecoration(
            context,
            color: Colors.transparent,
          ),
          // ListTile 의 물결이 둥근 모서리 밖으로 새지 않게 잘라낸다
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: Material(
              color: palette.surface,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: AppStroke.line,
                        thickness: AppStroke.line,
                        indent: dividerIndent,
                        color: palette.separator,
                      ),
                    children[i],
                  ],
                ],
              ),
            ),
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.xs,
              AppSpacing.sm,
              0,
            ),
            child: Text(
              context.keepAllText(footer!),
              style: context.appTextStyles.caption,
            ),
          ),
      ],
    );
  }
}
