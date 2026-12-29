import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/ui/components/bottom_sheet_with_header_layout.dart';
import '../../../core/ui/foundation/app_color_palette.dart';
import '../../../core/ui/foundation/app_row_icons.dart';

/// 다시 깨우기 시간 선택 (#562). 고르면 바로 닫힘, 고르지 않고 닫으면 null
Future<int?> showSnoozeMinutesSheet(
  BuildContext context, {
  required int current,
  required List<int> options,
}) {
  return showAppBottomSheet<int>(
    context,
    builder: (context) => BottomSheetWithHeaderLayout(
      headerIcon: AppRowIcons.snooze,
      title: context.l10n.snoozeSettingTitle,
      description: context.l10n.snoozeSettingHint,
      body: RadioGroup<int>(
        groupValue: current,
        onChanged: (value) {
          if (value != null) Navigator.of(context).pop(value);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final minutes in options)
              RadioListTile<int>(
                value: minutes,
                title: Text(
                  context.l10n.snoozeMinutesOption(minutes),
                  style: context.appTextStyles.body,
                ),
                contentPadding: EdgeInsets.zero,
              ),
          ],
        ),
      ),
    ),
  );
}
