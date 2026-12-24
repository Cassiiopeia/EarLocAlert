import 'package:flutter/material.dart';

import '../../../core/ui/foundation/app_row_icons.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/ui/components/bottom_sheet_with_header_layout.dart';
import '../../../core/ui/foundation/app_accent_preference.dart';
import '../../../core/ui/foundation/app_color_palette.dart';

/// 강조 색 선택 시트 (#329): 고르면 바로 닫히고 적용. 잠겨 있으면 민트 외에는 프로 안내
Future<AppAccentPreference?> showAccentColorSheet(
  BuildContext context, {
  required AppAccentPreference current,
}) {
  return showAppBottomSheet<AppAccentPreference>(
    context,
    builder: (_) => _AccentColorSheet(current: current),
  );
}

/// 선택지의 이름 — 설정 줄의 부제에도 쓴다
String accentPreferenceLabel(
  AppLocalizations l10n,
  AppAccentPreference value,
) => switch (value) {
  AppAccentPreference.mint => l10n.accentMint,
  AppAccentPreference.blue => l10n.accentBlue,
  AppAccentPreference.purple => l10n.accentPurple,
  AppAccentPreference.pink => l10n.accentPink,
  AppAccentPreference.orange => l10n.accentOrange,
};

class _AccentColorSheet extends StatelessWidget {
  const _AccentColorSheet({required this.current});

  final AppAccentPreference current;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final brightness = Theme.of(context).brightness;
    return BottomSheetWithHeaderLayout(
      headerIcon: AppRowIcons.accentColor,
      title: l10n.settingsAccentTitle,
      description: l10n.accentSheetHint,
      body: RadioGroup<AppAccentPreference>(
        groupValue: current,
        onChanged: (value) {
          if (value != null) Navigator.of(context).pop(value);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final value in AppAccentPreference.values)
              RadioListTile<AppAccentPreference>(
                value: value,
                secondary: Icon(
                  Icons.circle,
                  color: value.colorFor(brightness),
                ),
                title: Text(
                  accentPreferenceLabel(l10n, value),
                  style: context.appTextStyles.body,
                ),
                contentPadding: EdgeInsets.zero,
              ),
          ],
        ),
      ),
    );
  }
}
