part of 'sound_picker_sheet.dart';

/// 이어폰이 없으면 미리듣기를 막는다는 안내 (이슈 #121)
///
/// **예외를 두지 않는 이유** — 규칙 2 에 우회 경로가 하나 생기면 그 코드가
/// 다음에 재사용된다. 그리고 어차피 실제 알림도 이어폰 없이는 울리지
/// 않으므로, 못 들어보는 것이 정확한 재현이다.
class _HeadphoneNotice extends StatelessWidget {
  const _HeadphoneNotice();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.headphones_outlined, size: AppIconSize.inline),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              context.keepAllText(context.l10n.soundPickerHeadphoneNotice),
              style: context.appTextStyles.caption,
            ),
          ),
        ],
      ),
    );
  }
}

class _SoundTile extends StatelessWidget {
  const _SoundTile({
    required this.value,
    required this.title,
    required this.canPreview,
    required this.onPreview,
    this.subtitle,
    this.onDelete,
  });

  final AlertSound value;
  final String title;
  final String? subtitle;
  final bool canPreview;
  final VoidCallback onPreview;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final sub = subtitle;
    return RadioListTile<AlertSound>(
      value: value,
      title: Text(title, style: context.appTextStyles.body),
      subtitle: sub == null
          ? null
          : Text(
              context.keepAllText(sub),
              style: context.appTextStyles.caption,
            ),
      contentPadding: EdgeInsets.zero,
      secondary: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            // 이어폰이 없으면 눌리지 않는다 — 소리가 샐 경로를 만들지 않는다
            onPressed: canPreview ? onPreview : null,
            icon: const Icon(Icons.play_arrow_outlined),
            tooltip: context.l10n.soundPreview,
          ),
          if (onDelete != null)
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outlined),
              tooltip: context.l10n.soundDelete,
            ),
        ],
      ),
    );
  }
}
