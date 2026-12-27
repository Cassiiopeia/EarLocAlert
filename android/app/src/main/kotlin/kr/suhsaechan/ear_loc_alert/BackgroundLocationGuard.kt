package kr.suhsaechan.ear_loc_alert

import android.Manifest
import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build

/**
 * 지오펜스에 필요한 위치 권한이 모자란 것을 앱을 열지 않아도 알림 (#473, #516)
 * 상태 확인 > 모자라면 알림 1건(사유별 문구) > 다시 갖춰지면 거둠
 * 새 주기 작업 없음. 감시 서비스 시작·등록, 화면 켜짐, 주기 점검, 앱으로 돌아올 때만 확인
 */
object BackgroundLocationGuard {

    /** OK, MISSING 위치 권한 없음, BACKGROUND_OFF "항상 허용" 꺼짐, PRECISE_OFF 대략 위치만 허용 */
    // turnedOffBodyId 켰다가 꺼진 경우, neverOnBodyId 켠 적 없는 경우
    enum class Access(val turnedOffBodyId: Int, val neverOnBodyId: Int, val watchTextId: Int) {
        OK(0, 0, R.string.watch_notification_text),
        MISSING(
            R.string.permission_missing_body,
            R.string.permission_missing_never_on_body,
            R.string.watch_notification_text_permission_missing,
        ),
        BACKGROUND_OFF(
            R.string.permission_lowered_body,
            R.string.permission_background_never_on_body,
            R.string.watch_notification_text_permission_lowered,
        ),
        PRECISE_OFF(
            R.string.permission_precise_off_body,
            R.string.permission_precise_never_on_body,
            R.string.watch_notification_text_precise_off,
        ),
    }

    private const val PREFERENCES_NAME = "background_location_guard"
    // 직전에 알린 상태 (Access 이름)
    private const val KEY_LAST_ACCESS = "last_access"
    // 모두 갖춰진 적이 있는가 (알림 문구 구분)
    private const val KEY_HAS_BEEN_OK = "has_been_ok"
    // 옛 판 기록: 직전 확인 때 "항상 허용"이었는가
    private const val KEY_WAS_GRANTED = "was_granted"
    private const val NOTIFICATION_ID = 3003

    /** 지오펜스는 정확한 위치(FINE)가 필요, 대략 위치만으로는 등록 실패 */
    fun read(context: Context): Access {
        val hasFine = granted(context, Manifest.permission.ACCESS_FINE_LOCATION)
        if (!hasFine && !granted(context, Manifest.permission.ACCESS_COARSE_LOCATION)) return Access.MISSING
        val hasBackground = Build.VERSION.SDK_INT < Build.VERSION_CODES.Q ||
            granted(context, Manifest.permission.ACCESS_BACKGROUND_LOCATION)
        if (!hasBackground) return Access.BACKGROUND_OFF
        return if (hasFine) Access.OK else Access.PRECISE_OFF
    }

    /**
     * 지금 상태를 직전에 알린 상태와 비교
     * 처음부터 허용한 적 없는 사용자는 알리지 않음(온보딩이 안내), 대략 위치만 허용하고 장소가 있으면 알림
     * 반환: 상태가 바뀌어 반영했는가
     */
    fun check(context: Context, reason: String): Boolean {
        val previous = lastAccess(context)
        val access = read(context)
        if (access == previous) return false
        if (access == Access.OK) {
            context.getSystemService(NotificationManager::class.java)?.cancel(NOTIFICATION_ID)
            remember(context, access)
        } else {
            val shouldNotify = previous != null ||
                (access == Access.PRECISE_OFF && WatchState.loadFences(context).isNotEmpty())
            if (!shouldNotify) return false
            post(context, access)
        }
        DiagnosticLog.write(context, "permission", "location access changed access=$access reason=$reason")
        return true
    }

    /** 등록 실패: 권한이 원인이면 권한 알림 1건만, 아니면 감시 중단 알림 (둘이 쌓이지 않게) */
    fun reportRegistrationFailure(context: Context) {
        val access = read(context)
        if (access == Access.OK) {
            WatchStoppedNotice.post(context)
        } else {
            WatchStoppedNotice.cancel(context)
            // 6시간 점검·동기화마다 실패하므로 상태가 달라졌을 때만 (지운 알림을 다시 띄우지 않음)
            if (access != lastAccess(context)) post(context, access)
        }
    }

    private fun lastAccess(context: Context): Access? {
        val preferences = context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
        val stored = preferences.getString(KEY_LAST_ACCESS, null)
        if (stored != null) return Access.entries.firstOrNull { it.name == stored }
        return if (preferences.getBoolean(KEY_WAS_GRANTED, false)) Access.OK else null
    }

    private fun remember(context: Context, access: Access) {
        val editor = context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
            .edit().putString(KEY_LAST_ACCESS, access.name)
        if (access == Access.OK) editor.putBoolean(KEY_HAS_BEEN_OK, true)
        editor.apply()
    }

    private fun hasBeenOk(context: Context): Boolean {
        val preferences = context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
        return preferences.getBoolean(KEY_HAS_BEEN_OK, false) || preferences.getBoolean(KEY_WAS_GRANTED, false)
    }

    /** 알림을 먼저 내고 기록 (중간에 죽으면 다음 확인에서 다시 시도). 무음 감시 채널, 같은 알림 id */
    private fun post(context: Context, access: Access) {
        val notificationManager = context.getSystemService(NotificationManager::class.java) ?: return
        WatchNotifications(context).createChannel()
        val text = AppLocale.localized(context)
        // 누르면 앱을 거쳐 이 앱의 권한 설정 화면으로, 뒤로 오면 다시 확인
        val contentIntent = context.appLaunchIntent()
            ?.putExtra(AlertWatchService.EXTRA_LAUNCH_ACTION, AlertWatchService.LAUNCH_ACTION_LOCATION_SETTINGS)
            ?.let {
                PendingIntent.getActivity(
                    context,
                    NOTIFICATION_ID,
                    it,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
            }
        val body = text.getString(if (hasBeenOk(context)) access.turnedOffBodyId else access.neverOnBodyId)
        val notification = Notification.Builder(context, AlertWatchService.WATCH_CHANNEL_ID)
            .setContentTitle(text.getString(R.string.permission_lowered_title))
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setSmallIcon(context.applicationInfo.icon)
            .setAutoCancel(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(contentIntent)
            .build()
        try {
            notificationManager.notify(NOTIFICATION_ID, notification)
            DiagnosticLog.write(context, "notify", "permission notification posted access=$access")
        } catch (error: SecurityException) {
            // 알림 권한이 없으면 OS 가 막음. 앱을 열면 안내 화면이 대신
            DiagnosticLog.write(context, "notify", "permission notification blocked error=$error")
        }
        remember(context, access)
    }

    private fun granted(context: Context, permission: String): Boolean =
        context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
}
