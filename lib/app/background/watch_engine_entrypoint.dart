import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../core/database/app_database.dart';
import '../../core/diagnostics/diagnostic_log_file.dart';
import '../../core/diagnostics/diagnostics.dart';
import '../../core/domain/id_generator.dart';
import '../../core/storage/alarm_files_directory.dart';
import '../../features/alert/data/prefs_vibration_intensity_store.dart';
import '../../features/alert/data/prefs_vibration_pattern_store.dart';
import '../../features/geofence/data/android_geofence_monitor.dart';
import '../../features/geofence/data/drift_geofence_event_repository.dart';
import '../../features/geofence/data/drift_geofence_state_repository.dart';
import '../../features/geofence/domain/geofence_evaluator.dart';
import '../../features/places/data/place_repository_provider.dart';
import '../../features/places/data/snapshot_writing_place_repository.dart';
import '../../features/places/data/drift_place_repository.dart';
import '../../features/places/domain/place_repository.dart';
import '../../core/entitlement/place_limits.dart';
import '../alert_place_geofence_target.dart';
import '../geofence_history_maintenance.dart';
import '../snooze/snooze_coordinator.dart';
import '../snooze/snooze_store.dart';
import 'background_alert_notifier.dart';
import 'background_strings.dart';
import 'decision_failure_monitor.dart';
import 'decision_failure_streak_store.dart';
import 'decision_repositories.dart';
import 'deferred_write_geofence_event_repository.dart';
import 'geofence_background_processor.dart';
import 'pending_alert_store.dart';
import 'watch_engine_host.dart';
import '../../core/platform/channel_names.dart';

/// 감시 서비스가 보유하는 엔진의 진입점 (이슈 #93)
///
/// `AlertWatchService` 가 이 함수로 엔진을 띄우고, 이후 이벤트마다 채널로
/// 판정을 요청한다. **이벤트마다 엔진을 새로 띄우지 않는 것이 이 이슈의
/// 핵심 수정이다** — 엔진 부팅에는 실패 지점이 셋 있고, 그 실패가 반복되면
/// 알림이 통째로 사라진다.
///
/// **UI 가 없다** — BuildContext·위젯 트리 Provider 접근 금지
/// (docs/02-ARCHITECTURE.md 규칙 5).
///
/// 어떤 예외도 밖으로 던지지 않는다. 여기서 죽으면 감시가 조용히 사라진다.
@pragma('vm:entry-point')
void watchEngineMain() {
  WidgetsFlutterBinding.ensureInitialized();

  // 로깅을 먼저 켠다 (이슈 #95) — 이 엔진이 뜨는지 자체가 추적 대상이다.
  // 앱 isolate 와 파일을 나눈다 — 같은 파일에 쓰면 줄이 겹쳐 깨진다 (이슈 #231).
  // 진단 화면이 시각순으로 합쳐 읽는다.
  unawaited(
    Diagnostics.init(source: DiagnosticLogSource.background).then((_) {
      Diagnostics.log('engine', 'watch engine started');
    }),
  );

  // 엔진 수명 동안 하나만 연다. 짧은 콜백과 달리 여기서는 연결을 유지해도
  // 되지만, 판정은 장소 목록을 그때그때 읽어 최신 상태를 본다.
  final db = AppDatabase(connectionLabel: 'engine');

  // 이력은 백업에서 빠지는 별도 파일 (#524). 서비스가 도는 동안 주기마다 정리
  final history = AppDatabase.history(connectionLabel: 'engine_history');
  Future<void> maintainHistory() =>
      maintainGeofenceHistory(places: db, history: history);
  unawaited(maintainHistory());
  Timer.periodic(
    geofenceHistoryMaintenanceInterval,
    (_) => unawaited(maintainHistory()),
  );

  // 판정은 DB 가 아니라 알람 스냅샷·상태 파일을 읽는다 (#430).
  // DB 는 이력 기록용 (잠기면 기록만 미룸)
  const channel = MethodChannel(ChannelNames.watchEngine);
  final databasePlaces = DriftPlaceRepository(db);
  final places = buildDecisionPlaceRepository(
    loadFromDatabase: databasePlaces.findAll,
    loadNativeFences: () => _loadNativeFences(channel),
  );
  final states = buildDecisionStateRepository(
    legacyStates: DriftGeofenceStateRepository(db),
  );

  final host = WatchEngineHost(
    processor: GeofenceBackgroundProcessor(
      places: places,
      markRung: SnapshotWritingPlaceRepository(
        databasePlaces,
        alarmSnapshotFile(),
      ).markRung,
      states: states,
      events: DeferredWriteGeofenceEventRepository(
        DriftGeofenceEventRepository(history),
      ),
      evaluator: const GeofenceEvaluator(),
      // 이 경로에서는 알림을 발행하지 않는다 — 발화 주체가 네이티브
      // 서비스다. 포트는 handle() 을 쓰는 iOS 경로와의 호환을 위해 채운다.
      alertPort: BackgroundAlertNotifier(
        plugin: FlutterLocalNotificationsPlugin(),
        store: PendingAlertStore(),
      ),
      idGenerator: IdGenerator.generate,
      clock: DateTime.now,
    ),
    store: PendingAlertStore(),
    // 진동 세기를 판정 결과에 실어 네이티브로 보낸다 (이슈 #103).
    // 네이티브가 직접 읽게 하면 설정을 읽는 자리가 둘이 된다.
    vibrationStore: PrefsVibrationIntensityStore(),
    vibrationPatternStore: PrefsVibrationPatternStore(),
    // 판정 3회 연속 실패 > 무음 시스템 알림 1건 (#429)
    failureMonitor: DecisionFailureMonitor(
      store: DecisionFailureStreakStore(),
      notifyUser: () => _postDecisionFailureNotification(channel),
    ),
    // 디버그 빌드에서만: 파일이 있으면 판정을 실패시킨다 (실기기 검증용)
    isFailureForcedForDebug: kDebugMode ? _isFailureForcedFilePresent : null,
  );

  channel.setMethodCallHandler((call) async {
    try {
      final args = (call.arguments as Map?) ?? const {};
      switch (call.method) {
        case 'evaluatePosition':
          final decision = await host.onPosition(
            latitude: (args['latitude'] as num).toDouble(),
            longitude: (args['longitude'] as num).toDouble(),
            accuracyMeters: (args['accuracyMeters'] as num).toDouble(),
            timestampUtc: DateTime.fromMillisecondsSinceEpoch(
              (args['timestampMs'] as num).toInt(),
              isUtc: true,
            ),
          );
          return decision.toMap();
        case 'evaluateOsTransition':
          final decision = await host.onOsTransition(
            placeId: args['placeId'] as String,
            entered: args['entered'] as bool,
            latitude: (args['latitude'] as num?)?.toDouble(),
            longitude: (args['longitude'] as num?)?.toDouble(),
            accuracyMeters: (args['accuracyMeters'] as num?)?.toDouble(),
            confirmedLatitude: (args['confirmedLatitude'] as num?)?.toDouble(),
            confirmedLongitude: (args['confirmedLongitude'] as num?)
                ?.toDouble(),
            confirmedAccuracyMeters: (args['confirmedAccuracyMeters'] as num?)
                ?.toDouble(),
          );
          return decision.toMap();
        case 'refireSnooze':
          final decision = await host.onSnoozeDue(
            SnoozeCoordinator(store: SnoozeStore()).takeDue,
          );
          return decision.toMap();
        case 'cancelSnooze':
          await SnoozeCoordinator(store: SnoozeStore()).clear();
          return null;
        default:
          return null;
      }
    } on Object catch (error) {
      // 인자가 깨져 있어도 감시는 계속되어야 한다. 삼키되 기록은 남긴다 —
      // 좌표 금지 규칙은 #95 로 폐기됐고, 이 경계에서 사라진 판정은 재현이 안 된다
      Diagnostics.log(
        'watch',
        'engine call rejected method=${call.method} reason=bad_args error=$error',
      );
      return const {'shouldAlert': false};
    }
  });

  // 네이티브에 준비 완료를 알린다 — 이 신호 전에 온 요청은 서비스가 큐에
  // 담아두었다가 여기서 흘려보낸다. 버리면 그 도착이 유실된다.
  unawaited(
    channel.invokeMethod<void>('engineReady').catchError((Object error) {
      Diagnostics.log('watch', 'engine ready signal failed error=$error');
    }),
  );

  // **지오펜스를 스스로 복원한다** (이슈 #93).
  //
  // OS 는 재부팅 시 지오펜스 등록을 잃는다. BootReceiver 가 서비스를
  // 되살려도 등록이 비어 있으면 도착을 감지하지 못한다 — 실제로 재부팅 후
  // 앱을 켜지 않으면 알림이 오지 않았다.
  //
  // 앱(MainActivity)이 켜질 때만 등록을 밀어넣던 것을 엔진도 하게 만든다.
  // 앱이 이미 등록했다면 같은 id 로 덮어써도 결과가 같아 안전하다.
  unawaited(_restoreGeofences(places, channel));
}

/// 판정 연속 실패 안내 알림을 네이티브에 요청 (문구는 앱 언어)
Future<void> _postDecisionFailureNotification(MethodChannel channel) async {
  final strings = await loadBackgroundStrings();
  await channel.invokeMethod<void>('postDecisionFailureNotification', {
    'title': strings.decisionFailureTitle,
    'body': strings.decisionFailureNotificationBody,
  });
}

/// 디버그 주입 스위치 파일 이름 ({지원 폴더}/alarm/force_decision_failure)
const _forcedFailureFileName = 'force_decision_failure';

Future<bool> _isFailureForcedFilePresent() async {
  final directory = await alarmFilesDirectory();
  return File('${directory.path}/$_forcedFailureFileName').exists();
}

/// 네이티브가 마지막으로 등록한 감시 대상 (스냅샷·DB 모두 못 읽을 때의 마지막 재료)
Future<List<Map<String, Object?>>> _loadNativeFences(
  MethodChannel channel,
) async {
  final raw = await channel.invokeListMethod<Map<Object?, Object?>>(
    'savedFences',
  );
  return [
    for (final fence in raw ?? const <Map<Object?, Object?>>[])
      {for (final entry in fence.entries) entry.key.toString(): entry.value},
  ];
}

/// 저장된 장소로 지오펜스 등록을 복원한다 (이슈 #93).
///
/// 페이로드는 `AndroidGeofenceMonitor.registrationPayloadOf` 하나로 만든다.
Future<void> _restoreGeofences(
  PlaceRepository places,
  MethodChannel channel,
) async {
  try {
    final all = await places.findAll();
    final enabled = all
        .where((p) => p.enabled)
        .take(PlaceLimits.platformMaximum())
        .toList();
    if (enabled.isEmpty) {
      Diagnostics.log('engine', 'no geofences to restore');
      return;
    }

    await channel.invokeMethod<void>('syncGeofences', {
      'geofences': [
        for (final place in enabled)
          AndroidGeofenceMonitor.registrationPayloadOf(
            place.toGeofenceTarget(),
          ),
      ],
    });
    Diagnostics.log(
      'engine',
      'geofence restore requested count=${enabled.length}',
    );
  } on Object catch (error) {
    Diagnostics.log('engine', 'geofence restore failed $error');
  }
}
