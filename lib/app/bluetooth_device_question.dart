import 'dart:async';

import 'package:flutter/material.dart';

import '../core/audio/audio_session_headphone_detector.dart';
import '../core/audio/bluetooth_device_registry.dart';
import '../core/audio/headphone_policy.dart';
import '../core/diagnostics/diagnostics.dart';
import '../core/l10n/l10n.dart';
import '../core/text/keep_all.dart';
import '../core/ui/components/bottom_sheet_with_header_layout.dart';
import '../core/ui/components/icon_label_segmented_control.dart';
import '../core/ui/foundation/app_color_palette.dart';
import '../core/ui/foundation/app_spacing.dart';

/// 지금 붙어 있는 블루투스 기기의 이름 (판정에 쓰는 것만)
typedef BluetoothNames = Future<List<String>> Function();

Future<List<String>> connectedBluetoothNames() async {
  final outputs = await const AudioSessionHeadphoneDetector().outputs();
  return {for (final o in relevantBluetooth(outputs)) o.name}.toList();
}

/// 앱을 열었을 때: 붙어 있는데 아직 묻지 않은 기기면 한 번 물음 (#516)
///
/// **실패해도 던지지 않음.** 이름은 진단 기록에 남기지 않음
Future<void> askUnknownBluetoothDevice(
  BuildContext context, {
  BluetoothDeviceRegistry registry = const BluetoothDeviceRegistry(),
  BluetoothNames names = connectedBluetoothNames,
}) async {
  try {
    final connected = await names();
    final records = await registry.read();
    final unknown = connected.where((n) => !records.kinds.containsKey(n));
    if (unknown.isEmpty || !context.mounted) return;
    final name = unknown.first;
    Diagnostics.log('audio', 'bluetooth question shown');
    var isShown = false;
    final kind = await showAppBottomSheet<BluetoothDeviceKind>(
      context,
      builder: (sheetContext) {
        // 시트가 실제로 뜬 때부터 "물어봄" (다시 묻지 않음) (알림 중이면 뜨지 않음)
        if (!isShown) {
          isShown = true;
          unawaited(registry.save(name, BluetoothDeviceKind.unanswered));
        }
        return BluetoothQuestionSheet(name: name);
      },
    );
    if (kind == null) return;
    await registry.save(name, kind);
    Diagnostics.log('audio', 'bluetooth question answered kind=${kind.name}');
  } on Object catch (error) {
    Diagnostics.log('audio', 'bluetooth question failed error=$error');
  }
}

class BluetoothQuestionSheet extends StatelessWidget {
  const BluetoothQuestionSheet({required this.name, super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BottomSheetWithHeaderLayout(
      headerIcon: Icons.headphones_outlined,
      title: l10n.btDeviceQuestionTitle,
      description: l10n.btDeviceQuestionBody,
      body: Text(
        name.isEmpty ? l10n.btDeviceUnnamed : name,
        style: context.appTextStyles.body.copyWith(fontWeight: FontWeight.w600),
      ),
      primaryAction: FilledButton(
        onPressed: () =>
            Navigator.of(context).pop(BluetoothDeviceKind.earphone),
        child: Text(l10n.btDeviceEarphone),
      ),
      secondaryAction: OutlinedButton(
        onPressed: () => Navigator.of(context).pop(BluetoothDeviceKind.speaker),
        child: Text(l10n.btDeviceSpeaker),
      ),
    );
  }
}

/// 홈에 붙어, 앱을 열거나 돌아올 때 질문 (#516)
///
/// 처음 한 번은 새 설치인지 가름: 등록한 장소가 없으면 확인한 기기만 소리.
/// 장소가 있으면 쓰던 사람이라 "스피커" 라고 답한 기기만 무음
class BluetoothQuestionTrigger extends StatefulWidget {
  const BluetoothQuestionTrigger({
    required this.placeCount,
    required this.child,
    this.registry = const BluetoothDeviceRegistry(),
    this.names = connectedBluetoothNames,
    super.key,
  });

  final Future<int> Function() placeCount;
  final Widget child;
  final BluetoothDeviceRegistry registry;
  final BluetoothNames names;

  @override
  State<BluetoothQuestionTrigger> createState() =>
      _BluetoothQuestionTriggerState();
}

class _BluetoothQuestionTriggerState extends State<BluetoothQuestionTrigger>
    with WidgetsBindingObserver {
  bool _isAsking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_ask()));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_ask());
  }

  Future<void> _ask() async {
    if (_isAsking || !mounted) return;
    _isAsking = true;
    try {
      await widget.registry.initialize(
        isNewInstall: await widget.placeCount() == 0,
      );
      // 다른 화면(장소 등록 등) 위에는 열지 않음. 다음에 홈에서 다시
      if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
      await askUnknownBluetoothDevice(
        context,
        registry: widget.registry,
        names: widget.names,
      );
    } on Object catch (error) {
      Diagnostics.log('audio', 'bluetooth question setup failed error=$error');
    } finally {
      _isAsking = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// 알림 화면의 기기 카드: 왜 조용한지 한 줄, 또는 같은 질문 (#516)
///
/// 보일 것이 없으면 [fallback] (장소 지도)
class AlertBluetoothCard extends StatefulWidget {
  const AlertBluetoothCard({
    required this.onAnswered,
    required this.fallback,
    this.registry = const BluetoothDeviceRegistry(),
    this.names = connectedBluetoothNames,
    super.key,
  });

  /// 답이 저장된 뒤 (지금 알림의 소리를 다시 판정)
  final Future<void> Function() onAnswered;
  final Widget fallback;
  final BluetoothDeviceRegistry registry;
  final BluetoothNames names;

  @override
  State<AlertBluetoothCard> createState() => _AlertBluetoothCardState();
}

class _AlertBluetoothCardState extends State<AlertBluetoothCard> {
  /// 누를 자리 최소 높이
  static const double _buttonMinHeight = 48;
  static const double _maxTextScale = 1.4;

  /// 물을 기기와 지금 답 (null = 물은 적 없음)
  ({String name, BluetoothDeviceKind? kind, bool wasStrict})? _device;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final connected = await widget.names();
      final records = await widget.registry.read();
      final pending = connected.where(
        (n) => records.kinds[n] != BluetoothDeviceKind.earphone,
      );
      if (pending.isEmpty) return;
      final name = pending.first;
      final kind = records.kinds[name];
      // 화면에 보인 것이 곧 "물어봄" (홈에서 다시 묻지 않음)
      if (kind == null) {
        await widget.registry.save(name, BluetoothDeviceKind.unanswered);
      }
      if (!mounted) return;
      setState(
        () => _device = (name: name, kind: kind, wasStrict: records.isStrict),
      );
    } on Object catch (error) {
      Diagnostics.log('audio', 'bluetooth card failed error=$error');
    }
  }

  Future<void> _answer(BluetoothDeviceKind kind) async {
    final device = _device;
    if (device == null) return;
    setState(() => _device = null);
    try {
      await widget.registry.save(device.name, kind);
      Diagnostics.log('audio', 'bluetooth card answered kind=${kind.name}');
      await widget.onAnswered();
    } on Object catch (error) {
      Diagnostics.log('audio', 'bluetooth answer failed error=$error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final device = _device;
    if (device == null) return widget.fallback;
    final l10n = context.l10n;
    final isSpeaker = device.kind == BluetoothDeviceKind.speaker;
    // 쓰던 사람의 첫 질문은 소리가 난 알림에서 뜸: 이유 대신 질문
    final reason = isSpeaker
        ? l10n.btDeviceSilentSpeaker
        : device.wasStrict
        ? l10n.btDeviceSilentUnknown
        : l10n.btDeviceQuestionTitle;
    final name = device.name.isEmpty ? l10n.btDeviceUnnamed : device.name;
    // 큰 글자에서도 등록 버튼이 화면에 남게 카드 글자만 상한을 둠 (#516)
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: Builder(builder: (context) => _card(context, reason, name, isSpeaker)),
    );
  }

  Widget _card(
    BuildContext context,
    String reason,
    String name,
    bool isSpeaker,
  ) {
    final l10n = context.l10n;
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        0,
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.keepAllText(reason),
            style: context.appTextStyles.body,
            textAlign: TextAlign.center,
          ),
          Text(
            name,
            style: context.appTextStyles.caption,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.sm),
          FilledButton.tonal(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(_buttonMinHeight),
              visualDensity: VisualDensity.standard,
            ),
            onPressed: () => _answer(BluetoothDeviceKind.earphone),
            child: Text(
              l10n.btDeviceRegister,
              textAlign: TextAlign.center,
            ),
          ),
          if (!isSpeaker)
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(_buttonMinHeight),
                visualDensity: VisualDensity.standard,
                textStyle: context.appTextStyles.body,
              ),
              onPressed: () => _answer(BluetoothDeviceKind.speaker),
              child: Text(l10n.btDeviceSpeaker, textAlign: TextAlign.center),
            ),
        ],
      ),
    );
  }
}

/// 설정: 답한 기기를 바꾸는 시트 (#516)
Future<void> showBluetoothDevicesSheet(BuildContext context) =>
    showAppBottomSheet<void>(
      context,
      builder: (_) => const BluetoothDevicesSheet(),
    );

class BluetoothDevicesSheet extends StatefulWidget {
  const BluetoothDevicesSheet({
    this.registry = const BluetoothDeviceRegistry(),
    super.key,
  });

  final BluetoothDeviceRegistry registry;

  @override
  State<BluetoothDevicesSheet> createState() => _BluetoothDevicesSheetState();
}

class _BluetoothDevicesSheetState extends State<BluetoothDevicesSheet> {
  Map<String, BluetoothDeviceKind>? _kinds;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final records = await widget.registry.read();
      if (mounted) setState(() => _kinds = records.kinds);
    } on Object catch (error) {
      Diagnostics.log('audio', 'bluetooth devices read failed error=$error');
    }
  }

  Future<void> _select(String name, BluetoothDeviceKind kind) async {
    try {
      await widget.registry.save(name, kind);
      await _load();
    } on Object catch (error) {
      Diagnostics.log('audio', 'bluetooth devices save failed error=$error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final kinds = _kinds;
    return BottomSheetWithHeaderLayout(
      headerIcon: Icons.headphones_outlined,
      title: l10n.btDevicesTitle,
      description: l10n.btDeviceQuestionBody,
      body: kinds == null
          ? const SizedBox.shrink()
          : kinds.isEmpty
          ? Text(l10n.btDevicesEmpty, style: context.appTextStyles.body)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final entry in kinds.entries) ...[
                  Text(
                    entry.key.isEmpty ? l10n.btDeviceUnnamed : entry.key,
                    style: context.appTextStyles.body,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  IconLabelSegmentedControl<BluetoothDeviceKind>(
                    segments: [
                      IconLabelSegment(
                        value: BluetoothDeviceKind.earphone,
                        icon: Icons.headphones_outlined,
                        label: l10n.btDeviceEarphone,
                      ),
                      IconLabelSegment(
                        value: BluetoothDeviceKind.speaker,
                        icon: Icons.speaker_outlined,
                        label: l10n.btDeviceSpeaker,
                      ),
                    ],
                    selected: entry.value,
                    onChanged: (kind) => _select(entry.key, kind),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            ),
    );
  }
}
