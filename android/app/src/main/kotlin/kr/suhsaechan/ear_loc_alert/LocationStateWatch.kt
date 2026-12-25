package kr.suhsaechan.ear_loc_alert

import android.app.Notification
import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.location.LocationManager
import android.os.Build

// 위치를 껐다 켜면 Play 서비스가 지오펜스를 지움 > 다시 켜질 때 전부 재등록 (#516)
// 근거: https://developer.android.com/develop/sensors-and-location/location/geofencing
//   "Re-register geofences only when required" (GEOFENCE_NOT_AVAILABLE)
// 위치 켜짐 브로드캐스트는 암시적 브로드캐스트 예외 목록에 없어 매니페스트 리시버로 못 받음
//   > 감시 서비스가 살아 있는 동안 코드로 등록해 받음
// https://developer.android.com/develop/background-work/background-tasks/broadcasts/broadcast-exceptions

/** 감시 서비스가 들고 있는 위치 켜짐·꺼짐 수신기 */
internal class LocationStateWatch(private val service: AlertWatchService) : BroadcastReceiver() {

    private var wasEnabled = true
    private var wasNetworkEnabled = true
    private var isRegistered = false
    private val restoreTask = Runnable { restore() }

    fun register() {
        val filter = IntentFilter().apply {
            addAction(LocationManager.MODE_CHANGED_ACTION)
            addAction(LocationManager.PROVIDERS_CHANGED_ACTION)
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                service.registerReceiver(this, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                service.registerReceiver(this, filter)
            }
            isRegistered = true
        } catch (error: Exception) {
            DiagnosticLog.write(service, "location", "location state receiver register failed $error")
        }
        // 부팅 때부터 꺼져 있던 경우: 지금 알리고, 켜지면 재등록
        readState("service_created")
    }

    fun unregister() {
        service.handler.removeCallbacks(restoreTask)
        if (!isRegistered) return
        isRegistered = false
        try {
            service.unregisterReceiver(this)
        } catch (error: Exception) {
            DiagnosticLog.write(service, "location", "location state receiver unregister failed $error")
        }
    }

    override fun onReceive(context: Context, intent: Intent) = readState(intent.action.orEmpty())

    /** 상태는 받는 즉시 읽음 (짧게 껐다 켜도 놓치지 않게), 재등록만 잠깐 뒤에 */
    private fun readState(reason: String) {
        val manager = service.getSystemService(Context.LOCATION_SERVICE) as? LocationManager ?: return
        val isEnabled = isLocationOn(manager)
        val isNetworkEnabled = manager.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
        val isTurnedOn = (isEnabled && !wasEnabled) || (isNetworkEnabled && !wasNetworkEnabled)
        val isTurnedOff = !isEnabled && (wasEnabled || reason == "service_created")
        wasEnabled = isEnabled
        wasNetworkEnabled = isNetworkEnabled

        if (isTurnedOff) {
            service.handler.removeCallbacks(restoreTask)
            if (WatchState.loadFences(service).isEmpty()) return
            DiagnosticLog.write(service, "location", "location off, geofences lost reason=$reason")
            // 홈의 "감시 중" 표시를 거둠
            AlertWatchService.lastRegisteredIds = emptyList()
            WatchState.clearRegistered(service)
            WatchStoppedNotice.post(service)
        } else if (isEnabled && (isTurnedOn || isRegistrationLost(reason))) {
            service.handler.removeCallbacks(restoreTask)
            service.handler.postDelayed(restoreTask, RESTORE_DELAY_MS)
        }
    }

    // 켜져 있는데 등록이 비어 있음 (직전 시도 실패)
    private fun isRegistrationLost(reason: String): Boolean =
        reason != "service_created" && AlertWatchService.lastRegisteredIds.isEmpty()

    private fun restore() {
        val fences = WatchState.loadFences(service)
        if (fences.isEmpty()) {
            WatchStoppedNotice.cancel(service)
            return
        }
        DiagnosticLog.write(service, "location", "location on, registering geofences again places=${fences.size}")
        service.applyGeofences(fences)
        service.checkNow("location_restored")
    }

    private fun isLocationOn(manager: LocationManager): Boolean =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            manager.isLocationEnabled
        } else {
            manager.isProviderEnabled(LocationManager.GPS_PROVIDER) ||
                manager.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
        }

    private companion object {
        // 켠 직후에는 네트워크 위치가 아직 준비 중일 수 있음
        private const val RESTORE_DELAY_MS = 3_000L
    }
}

/** "지금은 도착 알림이 울리지 않아요": 무음 감시 채널 1건, 등록에 성공하면 거둠 */
internal object WatchStoppedNotice {

    private const val NOTIFICATION_ID = 3004

    fun post(context: Context) {
        val notificationManager = context.getSystemService(NotificationManager::class.java) ?: return
        // 서비스 없이 불려도 채널이 있게
        WatchNotifications(context).createChannel()
        val text = AppLocale.localized(context)
        val body = text.getString(R.string.watch_stopped_body)
        val notification = Notification.Builder(context, AlertWatchService.WATCH_CHANNEL_ID)
            .setContentTitle(text.getString(R.string.watch_stopped_title))
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setSmallIcon(context.applicationInfo.icon)
            .setAutoCancel(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(context.appLaunchPendingIntent())
            .build()
        try {
            notificationManager.notify(NOTIFICATION_ID, notification)
            DiagnosticLog.write(context, "notify", "watch stopped notification posted")
        } catch (error: SecurityException) {
            DiagnosticLog.write(context, "notify", "watch stopped notification blocked error=$error")
        }
    }

    fun cancel(context: Context) {
        context.getSystemService(NotificationManager::class.java)?.cancel(NOTIFICATION_ID)
    }
}
