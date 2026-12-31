import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../features/places/data/current_location_channel.dart';
import '../features/places/data/place_repository_provider.dart';
import '../features/sounds/data/custom_sound_repository_provider.dart';
import '../core/ui/foundation/app_accent_controller.dart';
import '../core/ui/foundation/app_accent_preference.dart';
import '../core/diagnostics/diagnostics.dart';
import '../core/legal/legal_links.dart';
import '../core/ui/feedback/app_feedback.dart';
import '../core/domain/sound_preset_label.dart';
import '../core/l10n/app_language_controller.dart';
import 'decision_failure_providers.dart';
import 'decision_failure_recovery.dart';
import 'geofence_providers.dart';
import '../core/l10n/l10n.dart';
import '../core/domain/alert_sound.dart';
import '../features/ads/data/ads_providers.dart';
import '../features/alert/data/alert_providers.dart';
import '../features/alert/presentation/alert_controller_provider.dart';
import '../features/alert/presentation/alert_screen.dart';
import '../features/alert/presentation/alert_volume_sheet.dart';
import '../features/alert/presentation/vibration_intensity_sheet.dart';
import '../features/alert/presentation/vibration_pattern_sheet.dart';
import '../features/permission/domain/ios_notification_settings.dart';
import '../features/permission/data/ios_notification_settings_provider.dart';
import '../features/permission/domain/permission_kind.dart';
import '../features/permission/domain/permission_snapshot.dart';
import '../features/permission/presentation/onboarding_screen.dart';
import '../features/permission/presentation/permission_controller.dart';
import '../features/permission/presentation/reliability_prompt_provider.dart';
import '../features/places/data/place_routine_providers.dart';
import '../features/places/domain/alert_place.dart';
import '../features/places/presentation/place_form_screen.dart';
import '../features/places/presentation/place_map_home_screen.dart';
import '../features/places/presentation/place_map_picker_screen.dart';
import '../features/diagnostics/presentation/diagnostics_screen.dart';
import '../features/history/presentation/arrival_history_screen.dart';
import 'alert_dismiss_count_provider.dart';
import 'arrival_history_provider.dart';
import 'home_coach_mark_request.dart';
import '../features/diagnostics/data/bug_report_sender.dart';
import '../features/diagnostics/presentation/bug_report_sheet.dart';
import '../features/places/presentation/place_backup_actions.dart';
import '../features/places/domain/place_routine.dart';
import '../features/places/presentation/routine/place_routine_edit_screen.dart';
import '../features/places/presentation/routine/place_routine_list_screen.dart';
import '../features/places/data/cloud_sync_providers.dart';
import '../features/places/presentation/auto_backup_sheet.dart';
import '../features/places/presentation/cloud_sync_sheet.dart';
import '../features/places/data/auto_backup_providers.dart';
import 'auto_backup_coordinator.dart';
import 'cloud_sync_coordinator.dart';
import '../features/places/data/place_search_provider.dart';
import 'always_dark_alert_theme.dart';
import 'bluetooth_device_question.dart';
import '../core/ui/foundation/app_theme_controller.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/settings/presentation/watch_guide_sheet.dart';
import '../features/sounds/presentation/sound_picker_sheet.dart';
import '../features/app_update/domain/app_updater.dart';
import '../features/app_update/data/app_update_providers.dart';
import 'alert_ad_coordinator_provider.dart';
import 'alert_dismiss_flow.dart';
import 'app_version_provider.dart';
import 'app_state_reporter.dart';
import 'arrival_alarm_providers.dart';
import 'ios_vibration_check/show_ios_vibration_check_sheet.dart';
import 'background/arrival_alarm_channel.dart';
import 'ad_banner_frame.dart';
import 'home_status_provider.dart';
import 'review_prompt_coordinator.dart';
import '../core/entitlement/feature_access_controller.dart';
import '../core/entitlement/place_limits.dart';
import '../features/places/presentation/place_list_controller.dart';
import '../features/pro/domain/pro_offer_entry.dart';
import '../features/pro/presentation/plan_badge_chip.dart';
import '../features/pro/presentation/pro_offer_sheet.dart';
import '../features/pro/presentation/pro_settings_card.dart';
import '../core/domain/alert_direction.dart';
import '../features/alert/domain/alert_session.dart';
import '../features/alert/domain/snooze_rules.dart';
import 'snooze/snooze_record.dart';
import 'snooze/snooze_session.dart';
import 'snooze/snooze_state.dart';
import 'snooze/snooze_support.dart';
import '../features/settings/presentation/snooze_minutes_sheet.dart';
import 'package:share_plus/share_plus.dart';
import '../core/legal/store_links.dart';

// 라우트별 조립 코드는 파일을 나눴다 (아키텍처 검수 #276 — 한 파일 736줄)
part 'routes/place_routes.dart';
part 'routes/alert_route.dart';
part 'routes/snooze_slot.dart';
part 'routes/home_route.dart';
part 'routes/pro_gate.dart';
part 'routes/settings_route.dart';
part 'routes/settings_permission_rows.dart';

/// 앱 라우팅 (docs/02-ARCHITECTURE.md)
///
/// `Navigator.push` 를 직접 호출하지 않는다 — 모든 화면 전환은
/// go_router 를 거친다.
abstract final class AppRoutes {
  static const onboarding = '/onboarding';
  static const home = '/';
  static const alert = '/alert';
  static const placeNew = '/places/new';
  static const placeEdit = '/places/edit';
  static const placeMap = '/places/map';

  /// 진단 기록 (이슈 #95) — 백그라운드 문제를 확인하는 유일한 창구
  static const diagnostics = '/diagnostics';

  /// 도착 기록 (#313) — 울린 도착·출발 알림 목록
  static const arrivalHistory = '/history';

  /// 루틴 (#315) — 목록, 만들기·고치기 (extra: PlaceRoutine?)
  static const routines = '/routines';
  static const routineEdit = '/routines/edit';

  /// 설정 (이슈 #98) — 알림음 크기·진단 기록이 여기 모인다
  static const settings = '/settings';
}

/// 온보딩 끝 > 홈 (알림이 울리는 중이면 알림 화면). 잠금 화면 알람 권한은 여기서 한 번만 묻는다 (이슈 #235)
/// 다시 온 사용자도 여기를 지나므로 앱 시작 시 묻는 자리이기도 함 — 이미 정해졌으면 아무것도 하지 않음
void _finishOnboarding(BuildContext context) {
  final container = ProviderScope.containerOf(context, listen: false);
  if (Platform.isIOS) {
    unawaited(
      container
          .read(arrivalAlarmCoordinatorProvider)
          .requestIfUndetermined('onboarding_finished'),
    );
  }
  // 울리는 중이면 홈으로 덮지 않음: 새로 켜진 앱은 알림 승격이 자동 완료보다 먼저 올 수 있음 (#428)
  if (container.read(activeAlertProvider) != null) {
    Diagnostics.log('permission', 'onboarding exit kept alert screen');
    context.go(AppRoutes.alert);
    return;
  }
  context.go(AppRoutes.home);
}

GoRouter createRouter() {
  return GoRouter(
    initialLocation: AppRoutes.onboarding,
    routes: [
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => OnboardingScreen(
          onFinished: () => _finishOnboarding(context),
          // 준비 완료 > 홈을 깔고 그 위에 첫 장소 등록 (뒤로 가면 홈, #376)
          onAddFirstPlace: () {
            final router = GoRouter.of(context);
            _finishOnboarding(context);
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => unawaited(router.push(AppRoutes.placeNew)),
            );
          },
          // 진동 시험 (이슈 #237) — iOS 는 진동 설정을 앱이 읽을 수 없어 처음에 한 번 권한다
          onTestVibration: Platform.isIOS
              ? () => _runVibrationCheck(context, trigger: 'onboarding')
              : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => BluetoothQuestionTrigger(
          placeCount: () => ProviderScope.containerOf(
            context,
            listen: false,
          ).read(placeRepositoryProvider).count(),
          child: const AdBannerFrame(child: _HomeRoute()),
        ),
      ),
      GoRoute(
        path: AppRoutes.placeNew,
        builder: (context, state) =>
            const AdBannerFrame(child: _PlaceFormRoute()),
      ),
      GoRoute(
        path: AppRoutes.placeEdit,
        builder: (context, state) => AdBannerFrame(
          child: _PlaceFormRoute(existing: state.extra as AlertPlace?),
        ),
      ),
      GoRoute(
        path: AppRoutes.placeMap,
        builder: (context, state) =>
            _MapPickerRoute(args: state.extra! as MapPickArgs),
      ),
      GoRoute(
        path: AppRoutes.routines,
        builder: (context, state) =>
            const AdBannerFrame(child: _PlaceRoutineListRoute()),
      ),
      GoRoute(
        path: AppRoutes.routineEdit,
        builder: (context, state) => PlaceRoutineEditScreen(
          existing: state.extra as PlaceRoutine?,
          onFinished: () => context.pop(),
        ),
      ),
      GoRoute(
        path: AppRoutes.arrivalHistory,
        builder: (context, state) =>
            const AdBannerFrame(child: _ArrivalHistoryRoute()),
      ),
      GoRoute(
        path: AppRoutes.diagnostics,
        builder: (context, state) => const _DiagnosticsRoute(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) =>
            const AdBannerFrame(child: _SettingsRoute()),
      ),
      GoRoute(
        path: AppRoutes.alert,
        builder: (context, state) => const _AlertRoute(),
      ),
    ],
  );
}
