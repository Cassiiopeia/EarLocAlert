import 'dart:async';
import 'dart:io' show Platform;

import 'package:drift/drift.dart' show TableUpdate;
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database_provider.dart';
import '../core/ui/foundation/alert_priority.dart';
import '../core/ui/foundation/app_accent_controller.dart';
import '../core/ui/foundation/app_accent_preference.dart';
import '../core/ui/foundation/app_theme_controller.dart';
import '../core/config/build_info.dart';
import '../core/config/dev_flag.dart';
import '../core/diagnostics/diagnostics.dart';
import '../core/diagnostics/unused_ios_logs.dart';
import '../core/domain/alert_direction.dart';
import '../core/l10n/app_language.dart';
import '../core/l10n/app_language_controller.dart';
import '../core/l10n/l10n.dart';
import '../core/l10n/locale_resolver.dart';
import '../core/config/ad_unit_ids.dart';
import '../core/ui/foundation/app_theme.dart';
import '../features/ads/domain/ad_consent.dart';
import '../features/ads/data/ads_providers.dart';
import '../features/alert/data/alert_notifier_impl.dart';
import '../features/alert/domain/alert_controller.dart';
import '../features/alert/presentation/alert_controller_provider.dart';
import '../features/app_update/domain/app_updater.dart';
import '../features/app_update/data/app_update_providers.dart';
import '../core/platform/notification_actions.dart';
import '../features/permission/data/ios_notification_settings_provider.dart';
import 'arrival_alarm_providers.dart';
import 'background/background_alert_notifier.dart';
import 'background/notification_action_handler.dart';
import 'background/pending_alert.dart';
import 'background_alert_ringer.dart';
import '../core/ui/feedback/app_feedback.dart';
import 'alert_ad_coordinator_provider.dart';
import 'geofence_history_maintenance.dart';
import 'geofence_providers.dart';
import 'notification_dismiss_action.dart';
import 'pending_alert_resumer.dart';
import 'pro_access_coordinator.dart';
import 'auto_backup_coordinator.dart';
import 'cloud_sync_coordinator.dart';
import 'dev_tools/dev_tools_overlay.dart';
import 'review_prompt_coordinator.dart';
import '../core/entitlement/feature_access_controller.dart';
import 'router.dart';
import 'splash_overlay.dart';
import '../features/alert/data/alert_providers.dart';
import 'snooze/snooze_session.dart';

part 'startup/app_startup_tasks.dart';

/// 앱 루트 (docs/02-ARCHITECTURE.md)
class EarLocAlertApp extends ConsumerStatefulWidget {
  const EarLocAlertApp({super.key});

  @override
  ConsumerState<EarLocAlertApp> createState() => _EarLocAlertAppState();
}

class _EarLocAlertAppState extends ConsumerState<EarLocAlertApp>
    with WidgetsBindingObserver {
  // 라우터는 앱 수명 동안 하나만 존재해야 한다 —
  // build 마다 새로 만들면 화면 전환 이력이 초기화된다.
  late final _router = createRouter();

  /// 앱 내 업데이트 안내(이슈 #170)를 화면 위치와 무관하게 띄우는 데 쓴다
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 도착 알림 우선 (#504): 울리기 시작하면 코치마크를 접고 스낵바를 걷음
    ref.listenManual(activeAlertProvider, (_, session) {
      AlertPriority.isAlertRinging.value = session != null;
      if (session != null) _messengerKey.currentState?.clearSnackBars();
    }, fireImmediately: true);
    // iOS 적응형 감시는 첫 프레임을 기다리지 않는다 (이슈 #231) — 위치 사유로
    // 백그라운드에서 다시 뜨면 프레임이 오지 않아 아래 부트스트랩이 돌지 않는다
    if (Platform.isIOS) unawaited(_attachIosWatch());
    // 첫 프레임 뒤에 시작한다 — 부트스트랩이 첫 화면을 늦추면 안 된다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_bootstrap());
    });
  }

  /// 앱이 떠 있는 동안 대기 알림을 확인하는 타이머 (이슈 #74).
  ///
  /// 지오펜스 이벤트는 앱이 포그라운드일 때도 **백그라운드 isolate** 로
  /// 온다. 그 isolate 는 PendingAlert 를 저장하고 죽는데, 앱이 이미 떠
  /// 있으면 `resumed` 생명주기가 오지 않아 아무도 그것을 꺼내지 않는다 —
  /// 지도를 보며 도착한 사용자가 알림을 통째로 놓치는 경로다.
  Timer? _pendingAlertPoll;

  /// 도착 판정은 몇 초 단위로 다투는 일이 아니다. 화면이 떠 있는 동안만
  /// 도는 타이머라 이 간격이면 체감 지연이 없다.
  static const _pollInterval = Duration(seconds: 3);

  /// 예약을 다시 읽고, 보일 것이 있으면 그 화면으로 (#562)
  Future<void> _restoreSnooze() async {
    final snooze = ref.read(snoozeSessionProvider);
    await snooze.restore();
    final hasScreen = (snooze.waiting.value ?? snooze.delivered.value) != null;
    if (mounted && hasScreen && ref.read(activeAlertProvider) == null) {
      _router.go(AppRoutes.alert);
    }
  }

  /// 다시 깨우기 시각 (#562, iPhone): 첫 알람과 같은 전달 (화면 있으면 승격, 없으면 알림 + 세션)
  Future<void> _deliverSnooze(PendingAlert alert) async {
    final foreground =
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    if (foreground) {
      await ref.read(pendingAlertStoreProvider).save(alert);
      await _resumePendingAlert('snooze');
      return;
    }
    final plugin = ref.read(notificationsPluginProvider);
    // 백그라운드 재실행에서는 플러그인이 아직 초기화 전일 수 있음
    await ensureNotificationsInitialized(plugin);
    await BackgroundAlertNotifier(
      plugin: plugin,
      store: ref.read(pendingAlertStoreProvider),
    ).notify(alert);
    await _backgroundRinger.ring(alert);
  }

  /// 화면이 떠 있을 때 결정된 iOS 감시 알림 (이슈 #231)
  StreamSubscription<void>? _iosAlerts;

  /// 화면 없이 결정된 iOS 감시 알림과, 그 세션의 끝 (이슈 #233)
  StreamSubscription<PendingAlert>? _iosBackgroundAlerts;
  StreamSubscription<Object?>? _sessionEnds;

  /// 화면 없이 결정된 알림을 바로 울린다 (이슈 #233, 결정 055).
  ///
  /// 승격([_resumer])과 같은 세션 경로를 탄다 — 대기 알림을 꺼내 쓰므로 앱을 열 때
  /// 승격이 같은 알림으로 두 번째 세션을 만들지 않는다.
  late final _backgroundRinger = BackgroundAlertRinger(
    takeRequest: () async =>
        (await ref.read(pendingAlertLauncherProvider).takeRequest()).request,
    startSession: (request) async {
      final session = await ref
          .read(activeAlertProvider.notifier)
          .fire(request);
      if (session == null) return false;
      unawaited(_preloadAd());
      // 화면이 없어도 경로를 먼저 바꿔 둔다 — 앱을 열면 이 세션의 알림 화면이다
      _router.go(AppRoutes.alert);
      // 잠금 화면 전체를 덮는 무음 알람 (이슈 #235, iOS 26+) — 기다리지 않는다.
      // 못 띄워도 알림·진동은 이미 나가고 있다
      unawaited(_presentArrivalAlarm(request));
      return true;
    },
    audioDecision: () => ref.read(activeAlertProvider.notifier).audioDecision(),
    remind: (alert, sequence) => BackgroundAlertNotifier(
      plugin: ref.read(notificationsPluginProvider),
      store: ref.read(pendingAlertStoreProvider),
    ).remind(alert, sequence: sequence),
    clearNotifications: _cancelBackgroundNotification,
    isRinging: () => ref.read(alertControllerProvider).current != null,
  );

  /// 알림의 "알림 끄기" 버튼 (이슈 #237). 알림 화면의 해제와 같은 세션 해제를 쓰고
  /// 광고는 붙이지 않는다 (CLAUDE.md 규칙 1·3)
  late final _notificationDismiss = NotificationDismissAction(
    isRinging: () => ref.read(alertControllerProvider).current != null,
    dismissSession: () => ref.read(activeAlertProvider.notifier).dismiss(),
    stopReminders: _backgroundRinger.onSessionEnded,
    stopAlarms: () =>
        ref.read(arrivalAlarmPlatformProvider).stopAll('notification_action'),
    clearPending: () async {
      // 다시 깨우기 예약 알림에서 누른 끄기도 여기로 옴 (#562)
      await ref.read(snoozeSessionProvider).cancel();
      await ref.read(pendingAlertLauncherProvider).takeRequest();
    },
    clearNotifications: () async {
      await _cancelBackgroundNotification();
      try {
        await ref
            .read(notificationsPluginProvider)
            .cancel(AlertNotifierImpl.notificationId);
      } on Object catch (error) {
        // 알림이 남는 것은 불편이지 고장이 아니다
        Diagnostics.log(
          'notify',
          'session notification cancel failed error=$error',
        );
      }
    },
  );

  /// 헤드리스 엔진이 넘겨준 버튼 눌림을 받는다 (이슈 #237)
  late final _notificationActions = NotificationActionReceiver(
    onDismiss: (place) => _notificationDismiss.run(place: place),
  );

  /// 앱 엔진으로 바로 온 알림 응답 (이슈 #237).
  ///
  /// "알림 끄기" 는 앱을 띄우지 않는 버튼이라 보통 헤드리스 엔진으로 가지만, 같은
  /// 응답이 이쪽으로 와도 같은 처리를 한다. 알림 본문 탭은 여기서 다루지 않는다 —
  /// 앱이 전면으로 오면 `resumed` 의 승격이 알림 화면으로 잇는다.
  void _onNotificationResponse(NotificationResponse response) {
    if (response.actionId != NotificationActions.dismiss) return;
    unawaited(_notificationDismiss.run(place: response.payload ?? 'unknown'));
  }

  @override
  void dispose() {
    unawaited(_iosAlerts?.cancel());
    unawaited(_iosBackgroundAlerts?.cancel());
    unawaited(_sessionEnds?.cancel());
    _notificationActions.detach();
    _pendingAlertPoll?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 앱이 언제 앞으로 나오고 언제 내려갔는지가 "그때 왜 안 울렸나"의
    // 기준선이다 (이슈 #106)
    Diagnostics.log('app', 'lifecycle ${state.name}');

    // 백그라운드 알림 뒤 앱을 열면(탭이든 직접이든) 풀 세션으로 잇는다
    if (state == AppLifecycleState.resumed) {
      // 알림에서 취소됐거나 시각이 지난 다시 깨우기를 다시 읽음 (#562)
      unawaited(_restoreSnooze());
      // 화면 없이 울리던 세션이면 알림 화면이 반복 알림을 대신한다 (이슈 #233)
      unawaited(_backgroundRinger.onForeground());
      // 확인 못 한 구매 마저 확인·환불 반영 (#294) — 엔진이 며칠 살아 있어도 3일 자동 환불 전에 닿게
      // 감시 엔진(다른 isolate)이 끈 한 번만 장소를 목록에 반영 (#328)
      final database = ref.read(appDatabaseProvider);
      database.notifyUpdates({TableUpdate.onTable(database.alertPlaces)});
      unawaited(ref.read(proAccessCoordinatorProvider).onResumed());
      // 다른 기기에서 바꾼 장소 반영 (#330)
      ref.read(cloudSyncCoordinatorProvider).onResumed();
      // 앱 화면과 잠금 화면 알람이 함께 뜨지 않게 한다 (이슈 #235)
      if (Platform.isIOS) {
        unawaited(ref.read(arrivalAlarmCoordinatorProvider).onForeground());
        // 설정 앱에서 알림·잠금 화면·알람을 바꾸고 왔을 수 있다 — 홈 경고를 다시
        // 계산한다 (이슈 #237)
        ref
          ..invalidate(iosNotificationSettingsProvider)
          ..invalidate(arrivalAlarmStatusProvider);
      }
      // 대기 알림을 먼저 띄운 뒤에 후기·업데이트를 물음 (#504)
      unawaited(
        _resumePendingAlert('resumed').whenComplete(() {
          if (!mounted) return;
          // 잘 쓰는 사용자에게 스토어 후기 창 (#296) — 알림 중이면 건너뜀
          unawaited(
            ref.read(reviewPromptCoordinatorProvider).onAppForeground(),
          );
          unawaited(_checkAppUpdate());
        }),
      );
      _startPendingAlertPoll();
    } else {
      _stopPendingAlertPoll();
    }
  }

  void _startPendingAlertPoll() {
    // 화면이 이미 정리됐으면 타이머를 만들지 않는다 — 남으면 dispose 가
    // 지나간 뒤에 도는 타이머가 된다
    if (!mounted || _pendingAlertPoll != null) return;
    _pendingAlertPoll = Timer.periodic(
      _pollInterval,
      (_) => unawaited(_resumePendingAlert('poll')),
    );
  }

  void _stopPendingAlertPoll() {
    _pendingAlertPoll?.cancel();
    _pendingAlertPoll = null;
  }

  /// 대기 알림 승격 (이슈 #63 · #74 · #83 · #130).
  ///
  /// 판단은 [PendingAlertResumer] 가 한다 — 부트스트랩·`resumed`·폴링이
  /// 겹쳐 들어오는 경합을 테스트로 지키려고 꺼냈다 (이슈 #142 QA).
  /// 앱 수명 동안 하나만 둬야 겹침을 막을 수 있다.
  late final _resumer = PendingAlertResumer(
    takeRequest: () => ref.read(pendingAlertLauncherProvider).takeRequest(),
    hasPending: () => ref.read(pendingAlertLauncherProvider).hasPending(),
    watch: ref.read(alertWatchServiceProvider),
    cancelNotification: _cancelBackgroundNotification,
    promote: (request) async {
      await ref.read(activeAlertProvider.notifier).fire(request);
      // 해제 시점에 광고가 준비되어 있게 미리 불러둔다
      unawaited(_preloadAd());
      _router.go(AppRoutes.alert);
    },
  );

  Future<void> _resumePendingAlert(String trigger) =>
      _resumer.resume(trigger: trigger);

  @override
  Widget build(BuildContext context) {
    // 사용자가 고른 언어가 기기 언어보다 우선한다. `system` 이면 기기 언어를
    // 따르고, 지원하지 않는 언어이면 영어다 (이슈 #163)
    final language = ref.watch(appLanguageControllerProvider);
    // 강조 색은 프로 (#329): 환불되면 저장값은 두고 민트로 보임
    final accent = ref.watch(featureAccessControllerProvider).canUseAccentColors
        ? ref.watch(appAccentControllerProvider)
        : AppAccentPreference.mint;
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appName,
      locale: language.locale,
      supportedLocales: supportedAppLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      // 고른 언어는 `locale` 로만 전달. 여기서 돌려주면 Flutter 가 기기 로케일 자리에
      // 기억해 `system` 으로 되돌려도 그 언어가 남음 (#494)
      localeListResolutionCallback: (deviceLocales, supported) =>
          resolveAppLocale(AppLanguage.system, deviceLocales ?? const []),
      // 라이트·다크 두 벌 (이슈 #272). 사용자가 설정에서 고르고, 기본은 기기를 따른다
      theme: AppTheme.light(accent: accent),
      darkTheme: AppTheme.dark(accent: accent),
      themeMode: ref.watch(appThemeControllerProvider).themeMode,
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
      scaffoldMessengerKey: _messengerKey,
      // 네이티브 스플래시가 걷히는 순간을 잇는다 (이슈 #150).
      // `builder` 에 두는 것은 라우터보다 위에 깔려야 화면 전환과
      // 무관하게 한 장으로 걷히기 때문이다.
      //
      // 개발자 도구 버튼은 개발 빌드에만 감싼다 (#359) — 스플래시 아래라 걷힌 뒤에 보인다
      builder: (context, child) => SplashOverlay(
        child: DevToolsOverlay.wrap(
          router: _router,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}
