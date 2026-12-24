import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/text/keep_all.dart';
import '../../../../core/ui/foundation/app_color_palette.dart';
import '../../../../core/ui/foundation/app_spacing.dart';
import '../../domain/permission_gate.dart';
import '../../domain/permission_kind.dart';
import '../../domain/permission_snapshot.dart';
import 'onboarding_illustration.dart';
import 'onboarding_permission_row.dart';

part 'onboarding_checklist_parts.dart';

/// 권한 한 화면 체크리스트 (#376, #379): 제목 · 단계별 안내 · 그림 · 필수 줄 · 선택 묶음(Android) · 다음
/// 다음 할 줄을 강조하고, 허용되면 줄이 체크로 바뀌며 진행 링이 참. 필수를 다 켜야 다음이 눌림
class OnboardingChecklistView extends StatelessWidget {
  const OnboardingChecklistView({
    required this.snapshot,
    required this.isAndroid,
    required this.onRowPressed,
    required this.onNext,
    super.key,
  });

  final PermissionSnapshot snapshot;

  /// 항상 위치를 설정 화면에서 켜는가(Android) · 선택 묶음을 보이는가
  final bool isAndroid;

  /// 줄의 버튼: 요청하거나 설정을 연다 (어느 쪽인지는 화면 상태가 정함)
  final void Function(PermissionKind kind) onRowPressed;

  /// 필수가 다 켜졌을 때만 눌림
  final VoidCallback onNext;

  /// 필수 권한 (플랫폼별, 순서대로) — 다 켜야 앱을 씀 (#379)
  static List<PermissionKind> requiredKindsFor({required bool isAndroid}) => [
    ...PermissionGate.requestOrder,
    // 절전 중 알림 지연이 가장 흔한 실패 원인이라 Android 는 필수 (#379)
    if (isAndroid) PermissionKind.batteryOptimization,
  ];

  /// 선택 권한 (Android 만): 다른 앱 위 · 전체 화면
  static const List<PermissionKind> optionalKinds = [
    PermissionKind.overlay,
    PermissionKind.fullScreenIntent,
  ];

  List<PermissionKind> get _requiredKinds =>
      requiredKindsFor(isAndroid: isAndroid);

  // 그림 한 변 (dp)
  static const double _illustrationSize = 168;

  /// 다음에 할 필수 권한. 다 켰으면 null
  PermissionKind? get _nextRequiredKind => _requiredKinds
      .where((kind) => !snapshot.statusOf(kind).isGranted)
      .firstOrNull;

  int get _grantedRequiredCount =>
      _requiredKinds.where((kind) => snapshot.statusOf(kind).isGranted).length;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final nextKind = _nextRequiredKind;
    final isRequiredDone = nextKind == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(
                  grantedCount: _grantedRequiredCount,
                  totalCount: _requiredKinds.length,
                ),
                const SizedBox(height: AppSpacing.sm),
                _GuideLine(text: _guideText(l10n, nextKind)),
                const SizedBox(height: AppSpacing.sm),
                Center(
                  child: OnboardingIllustrationView(
                    illustration: _illustrationFor(nextKind),
                    size: _illustrationSize,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                _SceneCaption(text: _sceneCaption(l10n, nextKind)),
                const SizedBox(height: AppSpacing.sm),
                for (final kind in _requiredKinds)
                  _KeepVisibleWhenNext(
                    isNext: kind == nextKind,
                    child: _rowFor(context, kind, nextKind),
                  ),
                if (isAndroid) _OptionalSection(rows: _optionalRows(context)),
                const SizedBox(height: AppSpacing.sm),
                // 항상 위치를 꺼리는 진짜 이유(추적)에 사실로 답함 (docs/06-UX.md 원칙 3)
                const _PrivacyNote(),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                onPressed: isRequiredDone ? onNext : null,
                child: Text(l10n.onboardingNext),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _rowFor(
    BuildContext context,
    PermissionKind kind,
    PermissionKind? nextKind,
  ) {
    final l10n = context.l10n;
    final (icon, title, reason) = switch (kind) {
      PermissionKind.location => (
        Icons.place_outlined,
        l10n.onboardingRowLocation,
        l10n.onboardingRowLocationWhy,
      ),
      PermissionKind.backgroundLocation => (
        Icons.schedule_outlined,
        l10n.onboardingRowBackground,
        l10n.onboardingRowBackgroundWhy,
      ),
      PermissionKind.batteryOptimization => (
        Icons.battery_charging_full_outlined,
        l10n.onboardingRowBattery,
        l10n.onboardingRowBatteryWhy,
      ),
      _ => (
        Icons.notifications_none_outlined,
        l10n.onboardingRowNotification,
        l10n.onboardingRowNotificationWhy,
      ),
    };
    return OnboardingPermissionRow(
      icon: icon,
      title: title,
      reason: reason,
      rowState: _rowStateOf(kind, nextKind),
      // Android 의 항상 위치는 설정 화면에서만 켤 수 있음
      isOpenedInSettings:
          isAndroid && kind == PermissionKind.backgroundLocation,
      onPressed: () => onRowPressed(kind),
    );
  }

  List<Widget> _optionalRows(BuildContext context) {
    final l10n = context.l10n;
    return [
      for (final kind in optionalKinds)
        OnboardingPermissionRow(
          icon: kind == PermissionKind.overlay
              ? Icons.layers_outlined
              : Icons.fullscreen_outlined,
          title: kind == PermissionKind.overlay
              ? l10n.onboardingRowOverlay
              : l10n.onboardingRowFullScreen,
          reason: kind == PermissionKind.overlay
              ? l10n.onboardingRowOverlayWhy
              : l10n.onboardingRowFullScreenWhy,
          rowState: snapshot.statusOf(kind).isGranted
              ? OnboardingRowState.granted
              : OnboardingRowState.pending,
          isOpenedInSettings: true,
          onPressed: () => onRowPressed(kind),
        ),
    ];
  }

  OnboardingRowState _rowStateOf(PermissionKind kind, PermissionKind? next) {
    final status = snapshot.statusOf(kind);
    if (status.isGranted) return OnboardingRowState.granted;
    if (status.needsSettings) return OnboardingRowState.blocked;
    return kind == next ? OnboardingRowState.next : OnboardingRowState.pending;
  }

  /// 단계별 안내 한 줄: 다음 권한 / 막힌 권한 / 끝
  String _guideText(AppLocalizations l10n, PermissionKind? nextKind) {
    if (nextKind == null) return l10n.onboardingGuideDone;
    if (snapshot.statusOf(nextKind).needsSettings) {
      return l10n.onboardingGuideBlocked;
    }
    return switch (nextKind) {
      PermissionKind.location => l10n.onboardingGuideLocation,
      PermissionKind.backgroundLocation =>
        isAndroid
            ? l10n.onboardingGuideBackgroundAndroid
            : l10n.onboardingGuideBackgroundIos,
      PermissionKind.batteryOptimization => l10n.onboardingGuideBattery,
      _ => l10n.onboardingGuideNotification,
    };
  }

  /// 다음 단계 > 왜 필요한지 보여 줄 그림 (다 켰으면 알림 장면 유지)
  OnboardingIllustration _illustrationFor(PermissionKind? nextKind) =>
      switch (nextKind) {
        PermissionKind.location => OnboardingIllustration.location,
        PermissionKind.backgroundLocation ||
        PermissionKind.batteryOptimization => OnboardingIllustration.background,
        _ => OnboardingIllustration.notification,
      };

  String _sceneCaption(AppLocalizations l10n, PermissionKind? nextKind) =>
      switch (nextKind) {
        PermissionKind.location => l10n.onboardingSceneLocation,
        PermissionKind.backgroundLocation => l10n.onboardingSceneBackground,
        PermissionKind.batteryOptimization => l10n.onboardingSceneBattery,
        _ => l10n.onboardingSceneNotification,
      };
}

/// 제목 + 오른쪽 진행 링 (허용한 필수 권한 수)
class _Header extends StatelessWidget {
  const _Header({required this.grantedCount, required this.totalCount});

  final int grantedCount;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.keepAllText(l10n.onboardingChecklistTitle),
                style: context.appTextStyles.screenTitle,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                context.keepAllText(l10n.onboardingChecklistSubtitle),
                style: context.appTextStyles.caption,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        _ProgressRing(done: grantedCount, total: totalCount),
      ],
    );
  }
}
