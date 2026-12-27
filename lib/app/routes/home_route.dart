part of '../router.dart';

// 지도 홈 라우트

/// 메인 화면 — 지도 위에 등록 장소와 감시 상태를 얹는다 (docs/06-UX.md).
///
/// 감시·이어폰 상태는 geofence·alert feature 소유라 여기서 읽어 **값으로**
/// 내려준다. 화면은 어느 feature 도 직접 import 하지 않는다
/// (docs/02-ARCHITECTURE.md 규칙 1).
class _HomeRoute extends ConsumerStatefulWidget {
  const _HomeRoute();

  @override
  ConsumerState<_HomeRoute> createState() => _HomeRouteState();
}

class _HomeRouteState extends ConsumerState<_HomeRoute>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 알림을 눌러 앱이 열렸다면 첫 화면이 그려진 뒤 "다시 켜기"를 실행 (#429)
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(_runLaunchActionFromNotification()),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // 이미 떠 있는 앱을 알림으로 다시 앞에 불러온 경우
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_runLaunchActionFromNotification());
    }
  }

  /// 판정 실패 안내 알림에서 열렸으면 감시를 다시 켠다
  Future<void> _runLaunchActionFromNotification() async {
    final action = await ref
        .read(decisionFailureRecoveryProvider)
        .consumeLaunchAction();
    if (action != launchActionRestartWatch) return;
    await _restartWatching(reason: 'notification');
  }

  /// 감시 다시 켜기 > 상태 새로 읽기 > 결과 토스트
  Future<void> _restartWatching({required String reason}) async {
    final isRestarted = await ref
        .read(decisionFailureRecoveryProvider)
        .restartWatching(reason: reason);
    ref.invalidate(homeStatusProvider);
    if (!mounted) return;
    context.showToast(
      isRestarted
          ? context.l10n.decisionFailureRestartDone
          : context.l10n.decisionFailureRestartFailed,
    );
  }

  /// 문제 신고 (설정의 문제 신고와 같은 시트)
  void _reportProblem() {
    showBugReportSheet(
      context,
      sender: BugReportSender(),
      appVersion: ref.read(appVersionProvider).valueOrNull ?? '-',
      collectAppState: ref.read(appStateReporterProvider).collect,
    );
  }

  @override
  Widget build(BuildContext context) {
    // 값만 본다 — 다시 읽는 중(loading)과 같은 결과로는 다시 그리지 않음 (#396)
    final status = ref.watch(
      homeStatusProvider.select(
        (homeStatus) => homeStatus.valueOrNull ?? HomeStatus.unknown,
      ),
    );
    // 개수만 본다 — 장소를 켜고 끌 때마다 라우트까지 다시 그리지 않게 (#396)
    final placeCount = ref.watch(
      placeListProvider.select((places) => places.valueOrNull?.length ?? 0),
    );
    final access = ref.watch(featureAccessControllerProvider);
    final coachMarkRequestId =
        ref.watch(homeCoachMarkRequestProvider).valueOrNull ?? 0;

    return PlaceMapHomeScreen(
      locationService: const CurrentLocationChannel(),
      isMonitoring: status.isMonitoring,
      isStatusKnown: status.isKnown,
      isHeadphoneConnected: status.isHeadphoneConnected,
      canAlertReliably: status.canAlertReliably,
      // 판정 연속 실패 (#429): 다시 켜기, 계속 실패하면 문제 신고도
      hasDecisionFailure: status.decisionFailure.isFailing,
      shouldOfferProblemReport: status.decisionFailure.shouldOfferProblemReport,
      onRestartWatching: () =>
          unawaited(_restartWatching(reason: 'home_button')),
      onReportProblem: _reportProblem,
      // 설정 화면의 항목명과 같은 말을 써야 사용자가 그 자리를 찾는다
      missingReliability: [
        for (final gap in status.missingReliability)
          switch (gap) {
            ReliabilityGap.batteryOptimization =>
              context.l10n.settingsPermBatteryTitle,
            ReliabilityGap.overlay => context.l10n.settingsPermOverlayTitle,
            ReliabilityGap.fullScreenIntent =>
              context.l10n.settingsPermFullScreenTitle,
            ReliabilityGap.notifications => context.l10n.homeGapNotifications,
            ReliabilityGap.lockScreen => context.l10n.homeGapLockScreen,
            ReliabilityGap.lockScreenAlarm =>
              context.l10n.settingsLockAlarmTitle,
            ReliabilityGap.vibration => context.l10n.homeGapVibration,
            ReliabilityGap.preciseLocation =>
              context.l10n.homeGapPreciseLocation,
            ReliabilityGap.alwaysLocation => context.l10n.homeGapAlwaysLocation,
          },
      ],
      // 무료 상한·기기 한도를 먼저 본다 (#294). 등록 화면은 push (이슈 #97)
      onAddPlace: () => unawaited(_addPlaceOrOfferPro(context, ref)),
      planBadge: const PlanBadgeChip(),
      isPlaceAddLocked: access.isPlaceAddLocked(placeCount),
      // 결제하면 바로 등록 화면으로 이어감 (#366)
      onUnlockPro: () => unawaited(
        _addPlaceOrOfferPro(context, ref, entry: ProOfferEntry.placeList),
      ),
      unlockNudgeAlertCount: _proNudgeDismissCount(ref),
      onEditPlace: (place) => context.push(AppRoutes.placeEdit, extra: place),
      // 감시가 꺼져 있으면 권한 화면이 유일한 해결 경로다
      // Android 에서 위치 권한이 원인이면 설정 화면이 먼저 (정확한 위치는 온보딩이 못 고침, #516)
      onFixMonitoring: () => _hasLocationGap(status.missingReliability)
          ? _openSystemSettings(ref)
          : context.go(AppRoutes.onboarding),
      // 신뢰성 권한(#74)을 다시 권한다. 한 번 거절했다는 기록을 지워야
      // 온보딩이 그 단계를 다시 보여준다 — 사용자가 스스로 찾아온 것이므로
      // 기록이 길을 막으면 안 된다.
      //
      // iOS 는 온보딩에 신뢰성 단계가 없다 (이슈 #237) — 빠진 것에 맞는 곳으로 바로 보낸다
      onFixReliability: Platform.isIOS
          ? () => _fixIosReliability(context, ref, status.missingReliability)
          : () => _hasLocationGap(status.missingReliability)
                ? _openSystemSettings(ref)
                : _reofferReliability(context, ref),
      onOpenSettings: () => context.push(AppRoutes.settings),
      // 루틴 칩 줄 관리 버튼 (#315)
      onManageRoutines: () => context.push(AppRoutes.routines),
      // 루틴 칩 줄 추가 칩 (#394): 프로면 만들기 화면, 무료면 프로 안내 + PRO 표시
      onAddRoutine: access.canUseRoutines
          ? () => context.push(AppRoutes.routineEdit)
          : () => unawaited(
              showProOfferSheet(context, entry: ProOfferEntry.routines),
            ),
      routineAddLockedBadge: access.canUseRoutines
          ? null
          : const PlanLabel(isPro: true),
      onRefreshStatus: () => ref.invalidate(homeStatusProvider),
      // 첫 실행 · 설정에서 다시 보기 (#326)
      coachMarkRequestId: coachMarkRequestId,
      onCoachMarksFinished: () =>
          unawaited(ref.read(homeCoachMarkRequestProvider.notifier).markSeen()),
    );
  }
}
