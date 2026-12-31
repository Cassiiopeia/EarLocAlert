package kr.suhsaechan.ear_loc_alert

import android.app.NotificationManager
import android.content.Intent
import android.media.AudioManager
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.os.Handler
import android.os.Looper
import android.os.ResultReceiver
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.googlemobileads.GoogleMobileAdsPlugin

class MainActivity : FlutterActivity() {

    /** 자동 백업 폴더 채널 (#314) — 폴더 고르기 결과를 onActivityResult 로 받음 */
    private val backupFolder by lazy { BackupFolderChannel(this) }

    @Deprecated("FlutterActivity 가 아직 Activity Result API 로 옮기지 않아 같은 방식을 씀")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (backupFolder.onActivityResult(requestCode, resultCode, data)) return
        super.onActivityResult(requestCode, resultCode, data)
    }

    /** 알림에서 앱을 열 때 실려 온 동작 (한 번 읽으면 비움) (#429) */
    private var pendingLaunchAction: String? = null

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        captureLaunchAction(intent)
    }

    private fun captureLaunchAction(intent: Intent?) {
        val action = intent?.getStringExtra(AlertWatchService.EXTRA_LAUNCH_ACTION) ?: return
        DiagnosticLog.write(this, "app", "launch action received action=$action")
        // 설정 화면은 네이티브에서 바로 엶 (온보딩 화면이어도 동작)
        if (action == AlertWatchService.LAUNCH_ACTION_LOCATION_SETTINGS) {
            intent.removeExtra(AlertWatchService.EXTRA_LAUNCH_ACTION)
            startActivity(
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null)),
            )
            return
        }
        pendingLaunchAction = action
    }

    override fun onResume() {
        super.onResume()
        // 설정에서 권한을 고치고 돌아온 순간 다시 확인 (감시 서비스가 살아 있을 때)
        if (AlertWatchService.isRunning) {
            startService(
                Intent(this, AlertWatchService::class.java)
                    .setAction(AlertWatchService.ACTION_START_WATCH)
                    .putExtra(AlertWatchService.EXTRA_START_REASON, "app_resumed"),
            )
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // 종료 뒤 최근 앱에서 돌아올 때는 지난 알림의 동작을 다시 실행하지 않음
        val isFromRecents = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (savedInstanceState == null && !isFromRecents) captureLaunchAction(intent)

        // 잠금화면 위에 뜨고 화면을 깨운다 (이슈 #74).
        //
        // 전체화면 알림(FSI)이 이 액티비티를 띄우는 경로에서 필요하다 —
        // 이것이 없으면 잠긴 화면 뒤에서 조용히 실행만 되고 사용자는 아무것도
        // 보지 못한다. API 27 미만은 매니페스트 속성도 이 API 도 없어 그냥
        // 넘어간다(알림과 진동으로 성립한다).
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // 자동 백업 폴더 (#314)
        backupFolder.register(flutterEngine.dartExecutor.binaryMessenger)

        // 하단 한 줄 광고 띠 팩토리 (이슈 #283). Dart NativeAd 의 factoryId 가 이 이름을 찾는다
        // (GoogleNativeStripAdLoader.factoryId 와 같은 값). 엔진 수명과 함께 등록·해제
        GoogleMobileAdsPlugin.registerNativeAdFactory(
            flutterEngine,
            StripNativeAdFactory.FACTORY_ID,
            StripNativeAdFactory(this),
        )

        // Google Maps API 키를 Dart(장소 검색 REST)에 넘긴다.
        // 키의 단일 소스는 .env → 매니페스트 주입이고, 여기서는 그 값을
        // 도로 읽기만 한다 (docs/08-OPERATIONS.md). 키 없이 빌드되면 빈
        // 문자열이 가고, Dart 쪽이 검색을 조용히 비활성화한다.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "kr.suhsaechan.ear_loc_alert/maps_api_key",
        ).setMethodCallHandler { call, result ->
            if (call.method == "getMapsApiKey") {
                val info = packageManager.getApplicationInfo(
                    packageName,
                    PackageManager.GET_META_DATA,
                )
                result.success(
                    info.metaData?.getString("com.google.android.geo.API_KEY") ?: "",
                )
            } else {
                result.notImplemented()
            }
        }

        // 전체화면 알림 권한 (이슈 #74).
        // permission_handler 가 다루지 않아 직접 읽고 설정 화면으로 보낸다.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "kr.suhsaechan.ear_loc_alert/alert_reliability",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "canUseFullScreenIntent" -> result.success(canUseFullScreenIntent())
                "openFullScreenIntentSettings" -> {
                    openFullScreenIntentSettings()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        // 시스템 미디어 볼륨 제어 (이슈 #86).
        //
        // 시스템 볼륨이 0 이면 앱 재생 볼륨을 아무리 올려도 무음이다.
        // 알림 시점에 설정값 수준까지 올리고, 해제되면 되돌린다.
        // 여기서 소리를 내지는 않는다 — 재생 판정은 Dart 에만 있다
        // (docs/10-DECISIONS.md 019). 이 채널이 하는 것은 볼륨 숫자 조정뿐이다.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "kr.suhsaechan.ear_loc_alert/system_volume",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "raiseSystemVolume" -> {
                    raiseSystemVolume(call.argument<Double>("fraction") ?: 0.0)
                    result.success(null)
                }
                "restoreSystemVolume" -> {
                    restoreSystemVolume()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        // 현재 위치 1회 조회 (이슈 #98).
        //
        // 지도의 "내 위치" 버튼을 직접 만들기 위해 필요하다. SDK 기본 버튼은
        // 우상단 고정이라 상태 알약에 가려 잘려 보였다.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "kr.suhsaechan.ear_loc_alert/current_location",
        ).setMethodCallHandler { call, result ->
            if (call.method == "getCurrentLocation") {
                CurrentLocationProvider(this).fetch { location ->
                    if (location == null) {
                        result.success(null)
                    } else {
                        result.success(
                            // accuracy 는 등록 순간 안팎 판정(이슈 #231)이 쓴다
                            mapOf(
                                "latitude" to location.latitude,
                                "longitude" to location.longitude,
                                "accuracy" to location.accuracy.toDouble(),
                            ),
                        )
                    }
                }
            } else {
                result.notImplemented()
            }
        }

        // 빌드 성격 (이슈 #109).
        //
        // `.env` 의 DEV_FLAG 가 인앱 업데이트 포함 여부와 광고 종류를
        // 함께 가른다. Dart 가 앱 시작 시 한 번 읽어 캐시한다.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "kr.suhsaechan.ear_loc_alert/app_config",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isDevBuild" -> result.success(BuildConfig.DEV_FLAG)
                // 로그에 어느 버전인지 남기기 위해서다 (이슈 #127).
                // package_info_plus 를 더하지 않고 이미 있는 채널에 얹는다.
                "versionLabel" -> result.success(
                    "${BuildConfig.VERSION_NAME}(${BuildConfig.VERSION_CODE})",
                )
                // 기기·앱 기본 정보 (이슈 #260) — 진단 기록과 문제 신고 메일에 쓴다
                "deviceInfo" -> result.success(DeviceInfo.summary(this))
                // 진단 보고서용 네이티브 상태 전체 (이슈 #290)
                "debugSnapshot" -> result.success(DebugSnapshot.collect(this))
                else -> result.notImplemented()
            }
        }


        // 감시 서비스 제어 (이슈 #74)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "kr.suhsaechan.ear_loc_alert/alert_window",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "startWatch" -> {
                    sendToWatchService(AlertWatchService.ACTION_START_WATCH)
                    result.success(null)
                }
                // 홈 안내용: 알림과 같은 판단을 씀 (#516)
                "locationAccess" -> result.success(BackgroundLocationGuard.read(this).name)
                "stopWatch" -> {
                    sendToWatchService(AlertWatchService.ACTION_STOP_WATCH)
                    result.success(null)
                }
                // 다시 깨우기 (#562): 떠 있는 감시 서비스에 맡김
                "scheduleSnooze" -> {
                    val payload = (call.arguments as? Map<*, *>)?.let { HashMap(it) }
                    // 서비스가 저장·타이머까지 마친 뒤에 답함
                    val reply = object : ResultReceiver(Handler(Looper.getMainLooper())) {
                        override fun onReceiveResult(resultCode: Int, resultData: Bundle?) {
                            result.success(resultCode == AlertWatchService.SNOOZE_SCHEDULED)
                        }
                    }
                    val intent = Intent(this, AlertWatchService::class.java)
                        .setAction(AlertWatchService.ACTION_SCHEDULE_SNOOZE)
                        .putExtra(AlertWatchService.EXTRA_SNOOZE, payload)
                        .putExtra(AlertWatchService.EXTRA_SNOOZE_REPLY, reply)
                    try {
                        startForegroundService(intent)
                    } catch (error: Exception) {
                        DiagnosticLog.write(this, "snooze", "service start failed $error")
                        result.success(false)
                    }
                }
                "cancelSnooze" -> {
                    sendToWatchService(AlertWatchService.ACTION_CANCEL_SNOOZE)
                    result.success(true)
                }
                "stopAlert" -> {
                    sendToWatchService(AlertWatchService.ACTION_STOP_ALERT)
                    result.success(null)
                }
                // 알림에서 열렸다면 그 동작을 한 번만 돌려준다 (#429)
                "consumeLaunchAction" -> {
                    result.success(pendingLaunchAction)
                    pendingLaunchAction = null
                }
                // 앱이 죽었다 살아났을 때 정리 여부를 판단한다 (이슈 #130)
                "isAlerting" -> result.success(AlertWatchService.alertingNow)
                // 지오펜스 등록 (이슈 #93).
                //
                // 등록 주체가 서비스인 이유는 **앱이 죽어도 등록이 살아있어야**
                // 하기 때문이다. 액티비티가 소유하면 프로세스 회수와 함께 사라진다.
                "syncGeofences" -> {
                    val fences = call.argument<List<Map<String, Any?>>>("geofences")
                        ?: emptyList()
                    // Intent extra 로 넘기려면 Serializable 이어야 한다
                    val payload = ArrayList(fences.map { HashMap(it) })
                    val intent = Intent(this, AlertWatchService::class.java)
                        .setAction(AlertWatchService.ACTION_SYNC_GEOFENCES)
                        .putExtra(AlertWatchService.EXTRA_GEOFENCES, payload)
                    try {
                        startForegroundService(intent)
                    } catch (error: Exception) {
                        // 서비스를 못 띄우면 등록도 못 한다 — 다음 목록 변경에서 재시도된다
                        DiagnosticLog.write(this, "sync", "geofence sync service start failed $error")
                    }
                    result.success(null)
                }
                "registeredPlaceIds" -> result.success(
                    AlertWatchService.registeredPlaceIds(),
                )
                else -> result.notImplemented()
            }
        }
    }


    /**
     * Android 14+ 는 알람·통화 계열이 아닌 앱에 전체화면 알림 권한을 자동으로
     * 주지 않는다. 그 이전 버전은 매니페스트 선언만으로 부여되므로 true 다
     * (docs/10-DECISIONS.md 006 재검토).
     */
    private fun canUseFullScreenIntent(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return true
        val manager = getSystemService(NotificationManager::class.java) ?: return true
        return manager.canUseFullScreenIntent()
    }

    private fun openFullScreenIntentSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return
        try {
            startActivity(
                Intent(
                    Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT,
                    Uri.parse("package:$packageName"),
                ),
            )
        } catch (error: Exception) {
            // 기기가 이 설정 화면을 갖고 있지 않다 — 앱 설정으로 떨어진다
            DiagnosticLog.write(this, "permission", "full screen intent settings unavailable, fallback to app settings $error")
            try {
                startActivity(
                    Intent(
                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.parse("package:$packageName"),
                    ),
                )
            } catch (fallbackError: Exception) {
                // 설정을 못 열어도 온보딩은 계속된다
                DiagnosticLog.write(this, "permission", "app settings open failed $fallbackError")
            }
        }
    }

    /**
     * raiseSystemVolume 이 올리기 전의 볼륨. 원복에 쓴다 (이슈 #86).
     *
     * 올리지 않았으면 null 이고 restore 는 아무것도 하지 않는다 —
     * 사용자가 직접 만진 볼륨을 앱이 멋대로 되돌리면 안 된다.
     */
    private var volumeBeforeRaise: Int? = null

    /**
     * 알람 볼륨을 fraction(0.0~1.0) 수준까지 **올린다**. 이미 그보다
     * 크면 건드리지 않는다 — 크게 듣고 있는 사용자를 낮추면 안 된다.
     *
     * **`STREAM_MUSIC` 을 유지한다** (이슈 #129).
     *
     * 알람 스트림으로 올리면 우선순위는 높아지지만 **이어폰이 연결돼
     * 있어도 스피커로 함께 나가는 기기가 있다.** 이 앱에서 그것은
     * 존재 이유를 잃는 사고라 우선순위와 바꿀 수 없다.
     * 재생 쪽도 같은 이유로 `usage: media` 를 쓴다.
     */
    private fun raiseSystemVolume(fraction: Double) {
        val audio = getSystemService(AudioManager::class.java) ?: return
        try {
            val max = audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            val target = (max * fraction).toInt().coerceIn(0, max)
            val current = audio.getStreamVolume(AudioManager.STREAM_MUSIC)
            if (current >= target) return
            volumeBeforeRaise = current
            // FLAG 없음 — 볼륨 UI 를 띄우지 않는다. 알림 화면이 뜨는 중에
            // 시스템 볼륨 팝업까지 겹치면 소음이다.
            audio.setStreamVolume(AudioManager.STREAM_MUSIC, target, 0)
        } catch (error: Exception) {
            // 방해금지 등에서 SecurityException 이 올 수 있다 —
            // 볼륨을 못 올려도 재생과 진동은 계속된다
            DiagnosticLog.write(this, "volume", "volume raise failed $error")
            volumeBeforeRaise = null
        }
    }

    private fun restoreSystemVolume() {
        val saved = volumeBeforeRaise ?: return
        volumeBeforeRaise = null
        val audio = getSystemService(AudioManager::class.java) ?: return
        try {
            audio.setStreamVolume(AudioManager.STREAM_MUSIC, saved, 0)
        } catch (error: Exception) {
            // 원복 실패는 볼륨이 크게 남는 불편이지 고장이 아니다
            DiagnosticLog.write(this, "volume", "volume restore failed $error")
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        GoogleMobileAdsPlugin.unregisterNativeAdFactory(flutterEngine, StripNativeAdFactory.FACTORY_ID)
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun sendToWatchService(action: String) {
        val intent = Intent(this, AlertWatchService::class.java).setAction(action)
        try {
            if (action == AlertWatchService.ACTION_START_WATCH) {
                startForegroundService(intent)
            } else {
                // 이미 떠 있는 서비스에 보내는 신호다 — 새로 띄우지 않는다
                startService(intent)
            }
        } catch (error: Exception) {
            // 서비스를 못 띄워도 앱은 동작한다 — 알림이 약해질 뿐이다
            DiagnosticLog.write(this, "watch", "service signal failed action=$action $error")
        }
    }
}
