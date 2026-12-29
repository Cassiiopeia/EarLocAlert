part of '../app.dart';

extension _AppStartupTasks on _EarLocAlertAppState {
  /// 적응형 감시의 측정 처리기와 영역 이벤트 수신기를 단다 (이슈 #231).
  ///
  /// 로깅을 여기서 먼저 켠다 — 백그라운드 재실행에서는 부트스트랩이 돌지 않아
  /// 그쪽 초기화를 기다리면 판정 기록이 전부 버려진다.
  Future<void> _attachIosWatch() async {
    await Diagnostics.init();
    try {
      final watch = ref.read(iosAdaptiveWatchProvider);
      _iosAlerts = watch.foregroundAlerts.listen(
        (_) => unawaited(_resumePendingAlert('ios_watch')),
      );
      _iosBackgroundAlerts = watch.backgroundAlerts.listen(
        (alert) => unawaited(_backgroundRinger.ring(alert)),
      );
      // 알림 버튼 눌림을 받기 시작한다 (이슈 #237) — 화면 없이 울리는 동안 눌리므로
      // 첫 프레임을 기다리지 않는다
      _notificationActions.attach();
      // 잠금 화면 알람의 "사용자가 껐다" 신호를 받기 시작한다 (이슈 #235)
      final alarm = ref.read(arrivalAlarmCoordinatorProvider);
      // 어디서 해제하든 반복 알림과 잠금 화면 알람이 같이 멈춰야 한다 — 끈 뒤에
      // 떨거나 알람이 남으면 안 된다
      _sessionEnds = ref.read(alertControllerProvider).sessionChanges.listen((
        session,
      ) {
        if (session != null) return;
        unawaited(_backgroundRinger.onSessionEnded());
        unawaited(alarm.onSessionEnded());
      });
      // 다시 깨우기: 백그라운드 재실행에서도 시각이 되면 울림 (#562)
      ref.read(snoozeSessionProvider).deliver = _deliverSnooze;
      await ref.read(snoozeSessionProvider).restore();
      await watch.attach();
    } on Object catch (error) {
      // 적응형 감시를 못 붙여도 영역 감시는 돈다
      Diagnostics.log('app', 'ios watch attach failed $error');
    }
  }

  /// 백그라운드 감시 시동 (이슈 #63).
  ///
  /// 실패해도 앱은 뜬다 — 권한 미허용 상태의 첫 실행에서도 온보딩으로
  /// 진행할 수 있어야 한다. 동기화는 장소 목록이 바뀔 때마다 재시도된다.
  Future<void> _bootstrap() async {
    // 로깅을 가장 먼저 켠다 (이슈 #95) — 아래 단계들이 실패하는 것 자체가
    // 추적 대상이다. 백그라운드 엔진과 같은 파일에 쌓이므로 한 화면에서
    // 시간순으로 읽힌다.
    await Diagnostics.init();

    // 빌드 성격을 먼저 확정한다 (이슈 #109) — 광고 종류와 인앱 업데이트
    // 표시 여부가 여기에 달려 있다
    await DevFlag.init();
    // 어느 빌드에서 난 문제인지 로그만으로 알 수 있어야 한다 (이슈 #127)
    await BuildInfo.init();
    Diagnostics.log(
      'app',
      'app start ${BuildInfo.label} devBuild=${DevFlag.isDevBuild} '
          'ads=${AdUnitIds.usingTestIds ? "test" : "live"}',
    );
    // 기기·앱 기본 정보 — 같은 코드가 기기마다 다르게 동작하는 이유를 로그만으로 설명하려는 것이다 (이슈 #260)
    Diagnostics.log('device', BuildInfo.deviceLabel);
    // 무료/프로 상태 맞추기 (#294) — 기다리지 않고 일찍 시작 (늦으면 기존 사용자가 잠깐 잠긴 화면을 봄)
    unawaited(ref.read(proAccessCoordinatorProvider).start());
    // 장소 자동 백업 (#314) — 프로이고 폴더를 골랐을 때만 실제로 씀
    ref.read(autoBackupCoordinatorProvider).start();
    // 구글 드라이브 동기화 (#330) — 프로이고 연결했을 때만 실제로 맞춤. 시작 직후 한 번
    ref.read(cloudSyncCoordinatorProvider)
      ..start()
      ..onResumed();
    // 후기 창 판정 (#296) — 시작 직후 알림 승격·동의 창과 겹치지 않게 잠시 뒤
    unawaited(
      Future<void>.delayed(
        const Duration(seconds: 5),
        () => ref.read(reviewPromptCoordinatorProvider).onAppForeground(),
      ),
    );

    try {
      // 알림 탭으로 앱이 열리는 경로에 필요하다. 권한 요청은 온보딩이
      // 담당하므로 여기서는 요청하지 않는다.
      //
      // 백그라운드 경로와 같은 설정을 쓴다 — 알림 버튼 카테고리가 여기 들어 있다 (이슈 #237)
      await ref
          .read(notificationsPluginProvider)
          .initialize(
            await loadNotificationInitSettings(),
            onDidReceiveNotificationResponse: _onNotificationResponse,
            onDidReceiveBackgroundNotificationResponse:
                onBackgroundNotificationResponse,
          );
      Diagnostics.log('app', 'notification plugin initialized');
      await _deleteLegacyAlertChannel();
    } on Object catch (error) {
      // 초기화 실패는 알림 탭 라우팅만 잃는다 — 감시는 계속 시도한다
      Diagnostics.log('app', 'notification plugin init failed $error');
    }
    // 이력 정리(옛 자리에서 옮기기·90일 삭제) — 기다리지 않는다, 감시 시작이 먼저다
    unawaited(
      maintainGeofenceHistory(
        places: ref.read(appDatabaseProvider),
        history: ref.read(historyDatabaseProvider),
      ),
    );
    if (Platform.isIOS) unawaited(deleteUnusedIosLogs());
    try {
      await ref.read(geofenceRegistrationSyncProvider).start();
      Diagnostics.log('app', 'geofence sync started');
    } on Object catch (error) {
      // 권한 미허용 등 — 다음 장소 변경 때 재시도된다
      Diagnostics.log('app', 'geofence sync start failed $error');
    }
    // 지난 세션이 남긴 알림을 먼저 치운다 (이슈 #84).
    //
    // 백그라운드 알림은 스와이프로 지워지지 않게 걸려 있어, 아무도 지우지
    // 않으면 영영 남는다. 앱이 새로 뜨는 시점의 알림은 정의상 지난 것이고,
    // 지금 살아 있는 알림이라면 바로 아래 승격이 화면으로 이어준다.
    await _cancelBackgroundNotification();
    // 화면 없이 시작한 세션의 반복 알림도 여기서 멈춘다 (이슈 #233) — 첫 실행에는
    // resumed 가 오지 않는다
    await _backgroundRinger.onForeground();
    // 알림 화면이 뜨므로 잠금 화면 알람과 겹치지 않게 끈다 (이슈 #235)
    if (Platform.isIOS) {
      await ref.read(arrivalAlarmCoordinatorProvider).onForeground();
    }

    await _resumePendingAlert('start');
    // 기다리는 다시 깨우기가 있으면 남은 시간 화면으로 (#562)
    final snooze = ref.read(snoozeSessionProvider)..deliver = _deliverSnooze;
    await snooze.restore();
    if ((snooze.waiting.value ?? snooze.delivered.value) != null &&
        ref.read(activeAlertProvider) == null) {
      _router.go(AppRoutes.alert);
    }
    // 광고 동의 (이슈 #166) — 알림이 울리는 중이 아닐 때만, 기다리지 않고 받는다
    unawaited(_gatherAdConsent());
    unawaited(_checkAppUpdate());
    // 첫 실행에는 resumed 생명주기 콜백이 오지 않는다 — 여기서 건다
    _startPendingAlertPoll();
  }

  /// 헤드업을 띄우던 옛 세션 채널을 지운다 (이슈 #142 QA).
  ///
  /// 채널 중요도는 만든 뒤 바꿀 수 없어 새 채널로 옮겼다. 지우지 않으면
  /// 기존 설치의 알림 설정에 쓰이지 않는 항목이 남아 사용자를 헷갈리게 한다
  Future<void> _deleteLegacyAlertChannel() async {
    try {
      await ref
          .read(notificationsPluginProvider)
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.deleteNotificationChannel(AlertNotifierImpl.legacyChannelId);
    } on Object catch (error) {
      // 남아도 동작에는 지장이 없다 — 기록만 남긴다
      Diagnostics.log(
        'app',
        'legacy notification channel delete failed $error',
      );
    }
  }

  /// 백그라운드가 띄운 알림을 지운다 (이슈 #84).
  ///
  /// 반복 알림이 번갈아 쓰는 id 까지 지운다 (이슈 #233).
  ///
  /// 실패해도 흐름을 막지 않는다 — 알림이 남는 것보다 해제가 늦어지는
  /// 쪽이 훨씬 나쁘다 (docs/02-ARCHITECTURE.md 규칙 4와 같은 이유).
  Future<void> _cancelBackgroundNotification() async {
    for (final id in BackgroundAlertNotifier.notificationIds) {
      try {
        await ref.read(notificationsPluginProvider).cancel(id);
      } on Object catch (error) {
        // 알림이 남는 것은 불편이지 고장이 아니다
        Diagnostics.log(
          'notify',
          'background notification cancel failed id=$id error=$error',
        );
      }
    }
  }

  /// 유럽 경제 지역과 영국 사용자의 광고 동의를 받는다 (이슈 #166).
  ///
  /// **알림 화면 위에 동의 화면을 겹치지 않는다** — 울리는 중이면 건너뛰고 다음
  /// 실행 때 받는다. 실패해도 흐름을 막지 않는다 (docs/02-ARCHITECTURE.md 규칙 4).
  Future<void> _gatherAdConsent() async {
    // 프로는 광고가 없어 동의를 묻지 않는다 (#294). 환불되면 다음 실행에서 묻는다
    if (!ref.read(featureAccessControllerProvider).shouldShowAds) {
      Diagnostics.log('ads', 'consent skipped (reason=pro)');
      return;
    }
    try {
      await AdConsentGate(ref.read(adConsentProvider)).gatherWhenIdle(
        alertActive: () => ref.read(activeAlertProvider) != null,
      );
    } on Object catch (error) {
      Diagnostics.log('ads', 'consent gathering failed $error');
    }
  }

  /// 앱 내 업데이트 (이슈 #170) — 알림이 울리는 중이 아닐 때만, 기다리지 않고 받는다.
  ///
  /// Play 밖에서 설치한 빌드는 확인이 실패하는데 정상이다. 실패해도 흐름을 막지
  /// 않는다 (docs/02-ARCHITECTURE.md 규칙 4).
  Future<void> _checkAppUpdate() async {
    try {
      final gate = ref.read(appUpdateGateProvider);
      final outcome = await gate.checkWhenIdle(
        alertActive: () => ref.read(activeAlertProvider) != null,
      );
      if (outcome != AppUpdateOutcome.downloaded || !mounted) return;
      // 화면 문자열 접근은 MaterialApp 위라 컨텍스트가 없다 — 알림과 같은 경로로 찾는다
      final locale = resolveAppLocale(
        ref.read(appLanguageControllerProvider),
        WidgetsBinding.instance.platformDispatcher.locales,
      );
      final strings = AppStrings.forLocale(locale);
      final messenger = _messengerKey.currentState;
      if (messenger != null) {
        showSnackBarWithActionButton(
          messenger,
          message: strings.appUpdateReady,
          actionLabel: strings.appUpdateRestart,
          onActionPressed: () => unawaited(gate.install()),
          duration: const Duration(seconds: 15),
          // 앱을 켠 직후 장소를 지웠다면 그 되돌리기를 걷지 않는다 (#276 리뷰)
          replaceCurrentSnackBar: false,
        );
      }
    } on Object catch (error) {
      Diagnostics.log('update', 'check flow failed $error');
    }
  }

  /// 화면 없이 시작한 세션에 잠금 화면 알람을 붙인다 (이슈 #235).
  ///
  /// 문구는 앱 언어로 만들어 넘긴다 — 네이티브는 받은 문자열을 그대로 보여준다.
  /// 화면 문맥이 없으므로 [AppStrings] 로 찾는다 (CLAUDE.md 규칙 6).
  Future<void> _presentArrivalAlarm(AlertRequest request) async {
    try {
      final strings = AppStrings.forLocale(
        resolveAppLocale(
          ref.read(appLanguageControllerProvider),
          WidgetsBinding.instance.platformDispatcher.locales,
        ),
      );
      final event = request.direction == AlertDirection.enter
          ? strings.alertScreenArrived
          : strings.alertScreenLeft;
      await ref
          .read(arrivalAlarmCoordinatorProvider)
          .present(
            placeName: request.placeName,
            title: '${request.placeName} · $event',
            stopLabel: strings.alertScreenDismiss,
            openLabel: strings.alertAlarmOpenApp,
          );
    } on Object catch (error) {
      Diagnostics.log('alarm', 'present flow failed error=$error');
    }
  }

  Future<void> _preloadAd() async {
    try {
      final coordinator = await ref.read(alertAdCoordinatorProvider.future);
      await coordinator.onAlertFired();
    } on Object catch (error) {
      // 광고는 부가 기능이다 (docs/02-ARCHITECTURE.md 규칙 4)
      Diagnostics.log('ads', 'alert preload failed error=$error');
    }
  }
}
