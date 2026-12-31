package kr.suhsaechan.ear_loc_alert

import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.ResultReceiver
import android.os.SystemClock
import android.provider.Settings

/**
 * 감시 상시 유지 + 백그라운드 알림 발화 서비스 (이슈 #74, #93)
 *
 * **왜 필요한가** — 이 서비스가 프로세스를 살려두고, 지오펜스 이벤트가
 * 오면 판정해 반복 진동을 걸고 앱을 전면으로 띄운다.
 *
 * **#93 에서 바뀐 것** — 예전에는 백그라운드 isolate 가 SharedPreferences 에
 * 쓴 값을 리스너로 감지해 발화했다. 그 구조는 이벤트마다 Flutter 엔진을
 * 새로 띄우는 native_geofence 경로에 의존했고, 그 경로가 WorkManager 에
 * 갇혀 이벤트가 통째로 유실됐다. 이제는 이 서비스가 **엔진을 상시 보유**
 * 하고 지오펜스 이벤트를 직접 받아 판정한다. XML 키 감시 의존도 함께
 * 사라졌다 (결정 019 의 "깨지기 쉬운 지점" 해소).
 *
 * **소리는 절대 내지 않는다.** 이어폰 연결 판정(허용 목록)은 Dart 에 있고
 * 테스트로 지켜지고 있다. 여기서 소리를 내면 그 판정을 우회해 스피커로 샐
 * 수 있다 (docs/03-DOMAIN.md 규칙 5). 이 서비스가 하는 것은 **진동과 화면
 * 띄우기** 뿐이다.
 */
class AlertWatchService : Service() {

    companion object {
        const val ACTION_START_WATCH = "kr.suhsaechan.ear_loc_alert.START_WATCH"
        const val ACTION_STOP_WATCH = "kr.suhsaechan.ear_loc_alert.STOP_WATCH"

        /** Dart 가 알림 세션을 넘겨받았다 — 네이티브 진동을 멈춘다 */
        const val ACTION_STOP_ALERT = "kr.suhsaechan.ear_loc_alert.STOP_ALERT"

        /**
         * 사용자가 알림의 "끄기" 버튼을 눌렀다 (이슈 #130).
         *
         * [ACTION_STOP_ALERT] 는 **Dart 세션이 이어받는다**는 뜻이라 알림을 남기고,
         * 이쪽은 사용자가 끝낸 것이라 알림도 지운다.
         */
        const val ACTION_DISMISS_ALERT = "kr.suhsaechan.ear_loc_alert.DISMISS_ALERT"

        /**
         * 지금 알림이 울리고 있는가 (이슈 #130).
         *
         * **앱 프로세스가 죽었다 살아나도 이 서비스는 살아 있다.** 그때
         * Dart 세션은 사라졌는데 진동은 계속되므로, 앱이 뜰 때 이 값을 보고
         * 정리해야 한다. 그러지 않으면 사용자에게 강제 중지 말고는 방법이
         * 없어진다 — 실제로 그런 일이 있었다.
         */
        @Volatile
        var alertingNow: Boolean = false
            private set

        /** 다시 깨우기 (#562): 예약, 취소, 시각 도래 */
        const val ACTION_SCHEDULE_SNOOZE = "kr.suhsaechan.ear_loc_alert.SCHEDULE_SNOOZE"
        const val ACTION_CANCEL_SNOOZE = "kr.suhsaechan.ear_loc_alert.CANCEL_SNOOZE"
        const val ACTION_SNOOZE_DUE = "kr.suhsaechan.ear_loc_alert.SNOOZE_DUE"
        const val EXTRA_SNOOZE = "snooze"
        // 예약 결과를 돌려받는 곳 (ResultReceiver), 성공 코드
        const val EXTRA_SNOOZE_REPLY = "snooze_reply"
        const val SNOOZE_SCHEDULED = 1
        const val SNOOZE_FAILED = 0

        // 시각 도래로 보는 오차 · 늦게 살아났을 때 그래도 울리는 한도 (Dart SnoozeCoordinator 와 같은 값)
        private const val SNOOZE_EARLY_MS = 5_000L
        private const val SNOOZE_LATE_LIMIT_MS = 30 * 60 * 1000L
        // 엔진이 답하지 않아도 울리기까지 기다리는 시간
        private const val SNOOZE_ENGINE_WAIT_MS = 10_000L

        /** 지오펜스 이벤트 전달 (이슈 #93) */
        const val ACTION_GEOFENCE_EVENT = "kr.suhsaechan.ear_loc_alert.GEOFENCE_EVENT"

        /** 지오펜스 등록 동기화 (이슈 #93) */
        const val ACTION_SYNC_GEOFENCES = "kr.suhsaechan.ear_loc_alert.SYNC_GEOFENCES"

        const val EXTRA_ENTERED = "entered"
        const val EXTRA_PROXIMITY_IDS = "proximity_ids"

        /** 바깥 원(중간 단계 감시 트리거)에 닿은 장소 id (이슈 #260) */
        const val EXTRA_OUTER_IDS = "outer_ids"
        const val EXTRA_PLACE_IDS = "place_ids"
        const val EXTRA_LATITUDE = "latitude"
        const val EXTRA_LONGITUDE = "longitude"
        const val EXTRA_ACCURACY = "accuracy"
        const val EXTRA_GEOFENCES = "geofences"

        /**
         * 서비스를 띄운 이유 (이슈 #159).
         *
         * 감시가 끊긴 뒤 "누가 언제 되살렸는가"를 알아야 원인을 가릴 수 있다.
         * 없으면 액션으로 추정하고, 인텐트 자체가 없으면 OS 재시작이다.
         */
        const val EXTRA_START_REASON = "start_reason"

        /**
         * 이 프로세스에서 서비스가 살아 있는가 (이슈 #159).
         *
         * 프로세스가 새로 떴다면 항상 false 로 시작하므로, 주기 점검이
         * "서비스가 없다"를 보면 프로세스째 죽었다 살아난 것이다.
         */
        @Volatile
        var isRunning: Boolean = false
            private set

        const val WATCH_CHANNEL_ID = "ear_loc_alert_watch"
        private const val WATCH_NOTIFICATION_ID = 3001

        // 알림을 눌러 앱을 열 때 "다시 켜기"를 바로 실행하라는 표시 (MainActivity 가 읽음)
        const val EXTRA_LAUNCH_ACTION = "launch_action"
        const val LAUNCH_ACTION_RESTART_WATCH = "restart_watch"
        // 권한 알림을 누름: MainActivity 가 이 앱의 설정 화면을 엶
        const val LAUNCH_ACTION_LOCATION_SETTINGS = "open_location_settings"

        /**
         * 진동을 무한정 돌리지 않는 안전판.
         *
         * 앱이 끝내 열리지 않아도 배터리를 다 쓰며 떨면 안 된다. 앱이 세션을 넘겨받으면
         * Dart 가 해제까지 이어받으므로 **넘겨받지 못한 경우에만** 걸린다.
         * PendingAlertLauncher 의 유효시간(10분)과 같은 값이다.
         */
        private const val ALERT_TIMEOUT_MS = 10 * 60 * 1000L

        /**
         * 근접 반경 안에 오래 머물 때의 배터리 보호 상한 (이슈 #93).
         *
         * 집이 근접 반경 안에 있는 경우처럼 몇 시간씩 머물 수 있다.
         * 그동안 위치 스트림을 돌리면 배터리를 크게 먹는다. 상한에 닿으면
         * 정밀 감시를 끄고 실제 반경 지오펜스 폴백에 맡긴다.
         */
        internal const val PRECISE_TIMEOUT_MS = 30 * 60 * 1000L

        /**
         * 알림 시간대가 열리기 이만큼 전부터 중간 단계 감시를 켠다 (이슈 #260).
         * 시간대 밖에서는 켜지 않는 것이 배터리 보호의 핵심이다.
         */
        internal const val MID_SCHEDULE_MARGIN_MIN = PreciseWatchPolicy.SCHEDULE_MARGIN_MINUTES

        /** 시간대·바깥 원·근접 원 조건을 다시 확인하는 주기. 위치를 받지 않는 메모리 판단이다 */
        internal const val TIER_GUARD_INTERVAL_MS = 5 * 60 * 1000L

        /** 주기 점검 사유 토큰 — 이 사유로는 "보류" 로그를 남기지 않음 (근접 원 안 하루 288줄 방지) */
        internal const val GUARD_TICK_REASON = "guard_tick"

        /** 화면 켜짐마다 위치를 조회하지 않게 막는 최소 간격 */
        internal const val SCREEN_CHECK_THROTTLE_MS = 30_000L

        /**
         * 중간 단계 측정이 근접 원 이 거리(m) 안쪽까지 오면 정밀 감시로 올린다.
         * 측정 간격(약 60초, 시속 60km 에서 1km)과 정확도 오차를 흡수하는 여유다.
         */
        internal const val PRECISE_START_MARGIN_M = 1_000f

        /**
         * 마지막으로 등록한 place id.
         *
         * `MainActivity` 의 채널이 앱 쪽에서 조회할 수 있게 정적으로 둔다 —
         * 서비스 인스턴스에 바인딩하지 않고 값만 읽는 용도다.
         */
        @Volatile
        internal var lastRegisteredIds: List<String> = emptyList()

        fun registeredPlaceIds(): List<String> = lastRegisteredIds
    }

    internal val handler = Handler(Looper.getMainLooper())
    internal var alerting = false

    /**
     * 지금 울리고 있는 알림의 내용 (이슈 #102).
     *
     * 시간 초과로 알림을 다시 달 때 장소 이름을 그대로 유지하기 위해
     * 들고 있는다. 없으면 "위치 알림"으로 떨어진다.
     */
    private var lastDecision: AlertDecision? = null

    /** 판정을 수행하는 Dart 엔진 (이슈 #93) */
    internal val engine by lazy { WatchEngine(this) }

    internal val registrar by lazy { GeofenceRegistrar(this) }
    internal val tracker by lazy { PreciseLocationTracker(this) }

    /** 근접 원 안에 있다고 알고 있는 장소들. 실제 GPS 는 [reconcilePrecise] 가 시간대·처리 완료로 거름 */
    internal val proximityPlaces = mutableSetOf<String>()

    /** 알림이 울려 다시 알릴 일이 없는 장소 — 정밀 감시 대상에서 제외 (#318) */
    internal val settledPlaces = SettledPlaces()

    internal val preciseSession = PreciseWatchSession()

    // ---- 중간 단계 감시 (이슈 #260)

    /** 네이티브가 아는 장소 목록. 등록 맵과 같은 시점에 갱신된다 */
    internal var places: List<WatchPlace> = emptyList()

    /** 바깥 원 안에 있다고 알고 있는 장소들. 비면 중간 단계를 끈다 */
    internal val outerPlaces = mutableSetOf<String>()

    internal val midTracker by lazy { CoarseLocationTracker(this) }
    internal val locationProvider by lazy { CurrentLocationProvider(this) }

    internal val transitionSequence = TransitionSequence()
    internal var midStartedElapsedMs = 0L
    internal var midFixCount = 0
    internal var lastScreenCheckElapsedMs = 0L
    internal var screenReceiverRegistered = false

    private val watchNotifications by lazy { WatchNotifications(this) }
    private val arrivalNotification by lazy { ArrivalNotification(this) }
    private val vibration by lazy { AlertVibrator(this) }
    private val locationState by lazy { LocationStateWatch(this) }

    private val timeoutTask = Runnable { endAlert(timedOut = true) }
    private val snooze by lazy { AlertSnooze(this, handler) { fireSnoozeIfDue() } }
    private var isSnoozeFiring = false
    // 다시 깨우기 때문에 미룬 감시 종료
    private var isStopDeferred = false
    internal val preciseTimeoutTask = Runnable { stopPreciseTracking("timeout") }

    /** 시간대 열림·닫힘 확인 (정밀·중간 단계 공통) — 위치를 받지 않는 메모리 판단 */
    internal val tierGuardTask = Runnable { reconcileTiers(GUARD_TICK_REASON) }

    /**
     * 화면 켜짐 수신 (이슈 #260).
     *
     * OS 가 지오펜스 평가를 미루다가 사용자가 화면을 켜는 순간에야 이벤트를
     * 내보내는 경우가 있다. 그 전에 앱이 먼저 현재 위치를 확인한다.
     */
    internal val screenReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action == Intent.ACTION_SCREEN_ON) onScreenOn()
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        val startedAt = SystemClock.elapsedRealtime()
        super.onCreate()

        // 승격보다 먼저 확인 (권한이 없으면 승격이 거부되고 바로 멈춤) (#473)
        checkBackgroundLocation("service_created")

        // **엔진보다 먼저 포그라운드로 올린다** (이슈 #161).
        //
        // `startForegroundService()` 로 시작하면 OS 는 약 10초 안에 승격하기를
        // 요구하고, 넘기면 프로세스째 죽인다
        // (`ForegroundServiceDidNotStartInTimeException`). 예전에는 승격이
        // `onStartCommand` 에 있어서 그 앞의 엔진 부팅이 끝나야 도달했다.
        // 엔진 부팅은 프로세스가 콜드일 때(부팅·앱 교체·킬 뒤) 부하가 크면
        // 수 초에서 수십 초까지 늘어난다 — 에뮬레이터에서 34초로 크래시를 재현했다.
        // 크래시는 프로세스째 일어나 진단 기록에 흔적이 남지 않는다.
        if (!startWatchForeground()) {
            // API 34+ 는 위치 권한이 없으면 승격이 거부된다. 권한 온보딩 전에
            // 불린 경우이며, 엔진을 띄울 이유가 없다
            DiagnosticLog.write(this, "watch", "watch service promotion failed, stopping")
            stopSelf()
            return
        }
        val promotedMs = SystemClock.elapsedRealtime() - startedAt

        // 서비스가 살아있는지가 알림 발화의 전제다 — 죽은 구간을
        // 시간순으로 확인할 수 있어야 한다 (이슈 #95).
        // 승격까지 걸린 시간을 함께 남긴다 — OS 한도(약 10초)에 얼마나
        // 가까웠는지 실기기에서 보려는 것이다 (이슈 #161)
        DiagnosticLog.write(this, "watch", "watch service created (promoted in ${promotedMs}ms)")
        isRunning = true

        // 직전 프로세스가 왜 죽었는지 남긴다 — 감시가 끊긴 원인의 유일한 단서다 (이슈 #159)
        ExitReasonLogger.logNew(this)
        // 주기 점검 알람은 재부팅·앱 교체·강제 종료로 사라진다. 서비스가 뜰 때마다 다시 건다
        WatchdogReceiver.schedule(this)

        // 엔진이 저장된 장소로 등록을 복원하면 그대로 OS 에 밀어넣는다 (이슈 #93).
        // **재부팅 후 앱을 켜지 않아도 감시가 되살아나는 지점이다** — OS 는
        // 재부팅 시 지오펜스를 잃고, 예전에는 앱이 켜져야만 다시 등록됐다.
        engine.onSyncRequested = { fences -> applyGeofences(fences) }
        engine.onDecisionFailureNotification = { title, body ->
            watchNotifications.postDecisionFailure(title, body)
        }

        // 엔진을 먼저 띄운다 — 이벤트가 오기 전에 준비되어야 한다.
        // 부팅 중 도착한 요청은 WatchEngine 이 큐에 담았다가 흘려보낸다.
        // **이 호출은 생성 단계에서 동기로 유지한다** — 비동기로 미루면 그 사이 온
        // 지오펜스 이벤트가 채널 없이 판정 없음으로 떨어져 도착이 유실된다.
        // 승격은 이미 끝났으므로 여기가 느려도 OS 한도에 걸리지 않는다 (이슈 #161).
        engine.start()
        DiagnosticLog.write(
            this,
            "watch",
            "watch engine started in ${SystemClock.elapsedRealtime() - startedAt}ms",
        )

        // 기기·앱 정보 — 이 기록만 보고도 "어떤 기기·어떤 상태에서" 났는지 알 수 있게 한다
        DiagnosticLog.write(this, "device", DeviceInfo.summary(this))
        // 저장된 사본으로 장소를 복원한다 — 서비스가 다시 떴을 때도 중간 단계
        // 판단이 가능해야 한다 (등록 맵이 다시 오지 않을 수 있다)
        places = WatchState.loadFences(this).mapNotNull(WatchPlace::fromMap)
        registerScreenReceiver()
        locationState.register()
        DiagnosticLog.write(
            this,
            "tier",
            "tier state restored places=${places.size} " +
                "outer_enabled=${places.count { it.outerRadiusMeters > 0f }} ${DeviceState.snapshot(this)}",
        )
        // 서비스가 막 떴다 = 그동안 놓친 이벤트가 있을 수 있다. 현재 위치로 한 번 맞춘다
        handler.post { checkNow("service_created") }
        // 재부팅·앱 교체 뒤의 다시 깨우기 (#562)
        handler.post { snooze.restore() }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // 시작 사유 (이슈 #159) — 이벤트 전달은 지오펜스 로그가 따로 있어 제외한다
        if (intent?.action != ACTION_GEOFENCE_EVENT) {
            val reason = intent?.getStringExtra(EXTRA_START_REASON)
                ?: if (intent == null) "system_restart" else "action=${intent.action}"
            DiagnosticLog.write(this, "watch", "service start requested reason=$reason")
        }

        when (intent?.action) {
            ACTION_STOP_WATCH -> {
                endAlert()
                stopPreciseTracking("watch_stopped", shouldResumeMid = false)
                outerPlaces.clear()
                reconcileMid("watch_stopped")
                // 다시 깨우기를 기다리면 서비스를 남김: 한 번만 알리는 장소는 도착 직후 감시가 꺼짐 (#562)
                if (snooze.isWaiting) {
                    isStopDeferred = true
                    return START_STICKY
                }
                stopSelf()
                return START_NOT_STICKY
            }
            // Dart 알림 세션이 이어받는다.
            //
            // 여기서 바로 취소해도 Dart 진동을 죽이지 않는다 — Dart 쪽은
            // 이 채널 호출을 **await 한 뒤에** 자기 진동을 시작한다
            // (app.dart `_resumePendingAlert`). 순서가 보장되므로 겹치지도,
            // 끊기지도 않는다.
            ACTION_STOP_ALERT -> endAlert()
            // 사용자가 알림에서 직접 껐다 (이슈 #130) — Dart 를 거치지
            // 않으므로 앱이 죽어 있어도 여기서 끝난다
            ACTION_DISMISS_ALERT -> {
                DiagnosticLog.write(this, "alert", "alert dismissed by the user from the notification")
                endAlert()
                arrivalNotification.cancel()
                cancelSnooze()
            }
            ACTION_CANCEL_SNOOZE -> cancelSnooze()
        }

        // 등록 요청은 바로 뒤에서 등록하므로 여기서 다시 등록하지 않음
        checkBackgroundLocation(if (intent?.action == ACTION_SYNC_GEOFENCES) "sync" else "service_started")

        // 감시 알림은 어떤 경로로 들어와도 유지한다
        if (!startWatchForeground()) {
            if (intent?.action == ACTION_SCHEDULE_SNOOZE) replySnooze(intent, false)
            stopSelf()
            return START_NOT_STICKY
        }

        when (intent?.action) {
            ACTION_SCHEDULE_SNOOZE -> {
                @Suppress("DEPRECATION")
                val payload = intent.getSerializableExtra(EXTRA_SNOOZE) as? Map<*, *>
                // 감시할 장소 없이 이 예약 때문에 뜬 서비스는 끝나면 내림
                if (places.isEmpty()) isStopDeferred = true
                val isScheduled = payload != null && snooze.schedule(payload)
                // 예약이 된 뒤에만 지금 알람을 끔: 실패하면 계속 울림
                if (isScheduled) {
                    endAlert()
                    arrivalNotification.cancel()
                }
                replySnooze(intent, isScheduled)
            }
            ACTION_SNOOZE_DUE -> fireSnoozeIfDue()
            ACTION_GEOFENCE_EVENT -> handleGeofenceEvent(intent)
            ACTION_SYNC_GEOFENCES -> handleSyncGeofences(intent)
        }

        if (intent?.action == ACTION_SYNC_GEOFENCES || intent?.action == ACTION_START_WATCH) {
            isStopDeferred = false
        }
        if (stopIfDeferred()) return START_NOT_STICKY

        // 프로세스가 죽어도 OS 가 되살린다 — 감시가 조용히 사라지면 안 된다
        return START_STICKY
    }

    override fun onDestroy() {
        isRunning = false
        DiagnosticLog.write(this, "watch", "watch service destroyed")
        handler.removeCallbacks(timeoutTask)
        handler.removeCallbacks(preciseTimeoutTask)
        handler.removeCallbacks(tierGuardTask)
        stopPreciseTracking("service_destroyed", shouldResumeMid = false)
        if (midTracker.isRunning) {
            midTracker.stop()
            DiagnosticLog.write(this, "mid", "mid tracking stopped reason=service_destroyed fixes=$midFixCount")
        }
        if (screenReceiverRegistered) {
            try {
                unregisterReceiver(screenReceiver)
            } catch (error: Exception) {
                DiagnosticLog.write(this, "screen", "screen receiver unregister failed $error")
            }
            screenReceiverRegistered = false
        }
        locationState.unregister()
        snooze.release()
        engine.stop()
        if (alerting) vibration.stop()
        alerting = false
        alertingNow = false
        super.onDestroy()
    }

    // ---------------------------------------------------------------- 감시 알림

    /** 상시 알림을 띄우고 포그라운드로 승격한다. 실패하면 false. */
    internal fun startWatchForeground(): Boolean {
        return try {
            watchNotifications.createChannel()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    WATCH_NOTIFICATION_ID,
                    watchNotifications.build(),
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION,
                )
            } else {
                startForeground(WATCH_NOTIFICATION_ID, watchNotifications.build())
            }
            true
        } catch (error: Exception) {
            // API 34+ 는 위치 권한이 없으면 location 타입 승격이 SecurityException 이다.
            // 권한을 받기 전에 호출된 경우가 여기다 — 기록만 남기고 물러난다
            DiagnosticLog.write(this, "watch", "foreground promotion failed $error")
            false
        }
    }

    // ---------------------------------------------------------------- 다시 깨우기

    /** 미뤄 둔 감시 종료: 예약도 알람도 없으면 내림. 알람·예약이 끝나는 모든 곳에서 부름 */
    private fun stopIfDeferred(): Boolean {
        if (!isStopDeferred || snooze.isWaiting || alerting) return false
        stopSelf()
        return true
    }

    private fun replySnooze(intent: Intent, isScheduled: Boolean) {
        @Suppress("DEPRECATION")
        val reply = intent.getParcelableExtra<ResultReceiver>(EXTRA_SNOOZE_REPLY)
        reply?.send(if (isScheduled) SNOOZE_SCHEDULED else SNOOZE_FAILED, null)
    }

    private fun cancelSnooze() {
        if (!snooze.isWaiting) return
        DiagnosticLog.write(this, "snooze", "cancelled")
        snooze.clear()
        engine.cancelSnooze()
    }

    /** 시각 도래: 울리는 중이면 버림, 너무 늦으면 놓침 알림, 아니면 첫 알람과 같은 발화 */
    private fun fireSnoozeIfDue() {
        val payload = snooze.payload() ?: return
        val dueAt = (payload["dueAtMs"] as? Number)?.toLong() ?: return
        val lateMs = System.currentTimeMillis() - dueAt
        if (lateMs < -SNOOZE_EARLY_MS || isSnoozeFiring) return
        if (alerting) {
            DiagnosticLog.write(this, "snooze", "dropped reason=already_ringing")
            snooze.clear()
            return
        }
        if (lateMs > SNOOZE_LATE_LIMIT_MS) {
            DiagnosticLog.write(this, "snooze", "missed reason=too_late")
            snooze.clear()
            snooze.showMissed(payload)
            stopIfDeferred()
            return
        }
        isSnoozeFiring = true
        // 저장 값은 실제로 울린 뒤에 지움: 그 전에 죽으면 다시 살아나서 울림
        val stored = AlertDecision.fromMap(payload + ("shouldAlert" to true))
        var isDone = false
        val ring = { decision: AlertDecision ->
            if (!isDone) {
                isDone = true
                isSnoozeFiring = false
                // 그사이 끄기를 눌렀으면 울리지 않음
                if (snooze.isWaiting) {
                    snooze.clear()
                    beginAlert(if (decision.shouldAlert) decision else stored)
                }
            }
        }
        handler.postDelayed({ ring(stored) }, SNOOZE_ENGINE_WAIT_MS)
        engine.refireSnooze { decision -> ring(decision) }
    }

    // ---------------------------------------------------------------- 알림 발화

    /**
     * 알림을 시작한다 — **OS 알림 + 반복 진동 + 앱 전면 승격.**
     *
     * 같은 장소로 이미 울리고 있으면 아무것도 하지 않는다. 판정이 연달아 돌아올 때마다
     * 진동을 다시 걸면 패턴이 처음으로 되돌아가 끊긴 것처럼 느껴진다.
     * **다른 장소면 그 장소로 알림을 바꿔 다시 울린다** (#516) — 버리면 도착이 사라진다.
     *
     * **알림이 먼저다** (이슈 #102). 화면 승격은 오버레이 권한과 백그라운드
     * 액티비티 시작 제한에 걸려 실패할 수 있고, 실제로 그랬다 — 그러면
     * 진동만 울리고 화면에는 아무 흔적도 남지 않았다. 알림은 어떤 권한
     * 상태에서도 뜨고, 그것이 해제 화면에 닿는 마지막 길이다.
     */
    internal fun beginAlert(decision: AlertDecision) {
        if (alerting && decision.placeId == lastDecision?.placeId) {
            DiagnosticLog.write(this, "alert", "already ringing, duplicate fire ignored")
            return
        }
        alerting = true
        alertingNow = true

        DiagnosticLog.write(
            this,
            "alert",
            "alert started place=${decision.placeName} " +
                "direction=${decision.direction} " +
                "(overlay_permission=${Settings.canDrawOverlays(this)})",
        )

        lastDecision = decision

        // 순서가 의미를 가진다 — 승격이 막혀도 알림과 진동은 남는다
        arrivalNotification.show(decision)
        vibration.start(decision)
        launchAlertScreen()

        handler.removeCallbacks(timeoutTask)
        handler.postDelayed(timeoutTask, ALERT_TIMEOUT_MS)
    }

    /**
     * 끝나는 경로가 둘이라 [timedOut] 으로 갈린다.
     *
     * **Dart 가 넘겨받은 경우**(`ACTION_STOP_ALERT`)는 앱이 알림을 직접
     * 지운다 — 여기서 손대면 앱의 정리와 겹친다.
     *
     * **시간 초과**는 사용자가 끝내 열지 않은 경우다. 진동은 멎지만 알림은
     * 남겨야 "그때 도착했었다"가 사라지지 않는다. 다만 계속 `ongoing` 이면
     * 스와이프로도 못 지우는 알림이 영영 남으므로 지울 수 있게 바꿔 단다.
     */
    private fun endAlert(timedOut: Boolean = false) {
        if (!alerting) return
        alerting = false
        alertingNow = false
        handler.removeCallbacks(timeoutTask)
        vibration.stop()
        if (timedOut) {
            DiagnosticLog.write(this, "alert", "alert timed out, vibration stopped, notification kept")
            arrivalNotification.release(lastDecision)
        }
        stopIfDeferred()
    }

    /**
     * 알림 화면을 띄운다.
     *
     * "다른 앱 위에 표시" 권한이 있어야 백그라운드에서 액티비티를 시작할 수
     * 있다 — 이것이 **화면이 켜져 있는 동안** 영상 위로 화면을 덮을 수 있는
     * 유일한 경로다. 화면이 꺼졌거나 잠긴 경우는 전체화면 인텐트가 담당한다.
     *
     * 실패해도 알림과 진동은 이미 돌고 있으므로 조용히 물러난다. 다만
     * **왜 실패했는지는 남긴다** (이슈 #102) — 예전에는 아무것도 남기지
     * 않아 "화면이 왜 안 뜨는가"를 진단 기록으로 추적할 수 없었다.
     */
    private fun launchAlertScreen() {
        if (!Settings.canDrawOverlays(this)) {
            DiagnosticLog.write(
                this,
                "alert",
                "screen promotion skipped, no draw-over-other-apps permission (notification was posted)",
            )
            return
        }
        val intent = appLaunchIntent()
        if (intent == null) {
            DiagnosticLog.write(this, "alert", "screen promotion skipped reason=no_launch_intent")
            return
        }
        try {
            startActivity(intent)
            DiagnosticLog.write(this, "alert", "screen promotion requested")
        } catch (error: Exception) {
            // Android 10+ 는 권한이 있어도 백그라운드 액티비티 시작을 막을 수
            // 있다. 그 경우 전체화면 인텐트와 알림이 남는다
            DiagnosticLog.write(this, "alert", "screen promotion blocked $error")
        }
    }
}
