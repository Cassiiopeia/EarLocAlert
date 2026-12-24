import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/foundation/app_row_icons.dart';
import '../../../core/diagnostics/diagnostics.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/ui/components/bottom_sheet_with_header_layout.dart';
import '../../../core/ui/foundation/app_color_palette.dart';
import '../../../core/text/keep_all.dart';
import '../domain/alert_effects.dart';
import '../domain/vibration_intensity.dart';
import '../data/alert_providers.dart';
import '../../../core/ui/components/loading_indicator.dart';

/// 진동 세기 설정 바텀시트 (이슈 #103)
///
/// **고르면 그 세기로 바로 울린다.** 진동은 숫자로 가늠할 수 없는 값이라
/// 미리 느껴보지 않으면 고를 수 없다. 알림음 크기 시트와 같은 이유로
/// 확인 버튼을 두지 않는다 — 고르는 즉시 저장된다.
Future<void> showVibrationIntensitySheet(BuildContext context) {
  return showAppBottomSheet<void>(
    context,
    builder: (context) => const _VibrationIntensitySheet(),
  );
}

class _VibrationIntensitySheet extends ConsumerStatefulWidget {
  const _VibrationIntensitySheet();

  @override
  ConsumerState<_VibrationIntensitySheet> createState() =>
      _VibrationIntensitySheetState();
}

class _VibrationIntensitySheetState
    extends ConsumerState<_VibrationIntensitySheet> {
  VibrationIntensity? _selected;

  /// **dispose 에서 `ref` 를 쓸 수 없다** (이슈 #122).
  ///
  /// riverpod 은 위젯이 unmount 될 때 ref 를 먼저 무효화하고 그다음
  /// `State.dispose()` 를 부른다. 거기서 `ref.read` 를 하면
  /// "Cannot use ref after the widget was disposed" 로 터지고,
  /// **그 줄에서 멈추므로 정지 호출이 아예 실행되지 않는다.**
  /// 화면 없이 소리·진동이 남는 것이 정확히 막으려던 상태다.
  late final VibrationService _vibration;

  @override
  void initState() {
    super.initState();
    _vibration = ref.read(vibrationServiceProvider);
    ref.read(vibrationIntensityStoreProvider).intensity().then((value) {
      if (mounted) setState(() => _selected = value);
    });
  }

  @override
  void dispose() {
    // 시트를 닫으면 미리보기 진동도 멎는다 — 화면 없이 계속 떨리면 안 된다.
    // initState 에서 잡아둔 참조를 쓴다 (위 주석 참조)
    _vibration.stop();
    super.dispose();
  }

  /// 고른 세기를 저장하고 한 번 울려 들려준다.
  ///
  /// 저장이 먼저다 — 미리보기가 실패해도 선택은 남아야 한다.
  Future<void> _select(VibrationIntensity intensity) async {
    setState(() => _selected = intensity);
    try {
      await ref.read(vibrationIntensityStoreProvider).save(intensity);
    } on Object catch (error) {
      // 저장 실패는 다음 선택에서 다시 시도된다
      Diagnostics.log(
        'vibration',
        'intensity save failed intensity=${intensity.name} error=$error',
      );
    }
    try {
      final vibration = _vibration;
      // 한 번만 느끼면 된다 — 반복 주기를 길게 주고 곧바로 멈춘다
      await vibration.startRepeating(
        interval: const Duration(days: 1),
        intensity: intensity,
      );
      await Future<void>.delayed(
        Duration(milliseconds: intensity.pulseMs + 120),
      );
      await vibration.stop();
    } on Object catch (error) {
      // 미리보기 실패는 설정을 막지 않는다
      Diagnostics.log(
        'vibration',
        'intensity preview failed intensity=${intensity.name} error=$error',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;

    return BottomSheetWithHeaderLayout(
      headerIcon: AppRowIcons.vibrationIntensity,
      title: context.l10n.vibrationTitle,
      description: context.l10n.vibrationDescription,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (selected == null)
            const CenteredLoadingIndicator()
          else
            RadioGroup<VibrationIntensity>(
              groupValue: selected,
              onChanged: (value) {
                if (value != null) _select(value);
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final intensity in VibrationIntensity.values)
                    RadioListTile<VibrationIntensity>(
                      value: intensity,
                      title: Text(
                        _label(context, intensity),
                        style: context.appTextStyles.body,
                      ),
                      subtitle: Text(
                        context.keepAllText(_hint(context, intensity)),
                        style: context.appTextStyles.caption,
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _label(BuildContext context, VibrationIntensity intensity) =>
      switch (intensity) {
        VibrationIntensity.weak => context.l10n.vibrationWeak,
        VibrationIntensity.normal => context.l10n.vibrationNormal,
        VibrationIntensity.strong => context.l10n.vibrationStrong,
      };

  String _hint(BuildContext context, VibrationIntensity intensity) =>
      switch (intensity) {
        VibrationIntensity.weak => context.l10n.vibrationWeakHint,
        VibrationIntensity.normal => context.l10n.vibrationNormalHint,
        VibrationIntensity.strong => context.l10n.vibrationStrongHint,
      };
}
