package kr.suhsaechan.ear_loc_alert

import android.Manifest
import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build

/**
 * "항상 허용"이 꺼진 것을 앱을 열지 않아도 알림: 권한 확인 > 낮아졌으면 알림 1건 > 다시 허용되면 거둠 (#473)
 * 새 주기 작업 없음. 감시 서비스 시작, 화면 켜짐, 주기 점검이 깨어날 때만 확인
 */
object BackgroundLocationGuard {

    private const val PREFERENCES_NAME = "background_location_guard"
    // 직전 확인 때 "항상 허용"이었는가. true > false 로 바뀔 때만 알림
    private const val KEY_WAS_GRANTED = "was_granted"
    private const val NOTIFICATION_ID = 3003

    /** 백그라운드 위치를 읽을 수 있는가 (위치 + Android 10 부터는 "항상 허용") */
    fun isGranted(context: Context): Boolean {
        val hasLocation = granted(context, Manifest.permission.ACCESS_FINE_LOCATION) ||
            granted(context, Manifest.permission.ACCESS_COARSE_LOCATION)
        return hasLocation &&
            (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q ||
                granted(context, Manifest.permission.ACCESS_BACKGROUND_LOCATION))
    }

    /**
     * 지금 권한을 직전 값과 비교
     * [channelId] 는 무음 감시 채널 (알림에서 소리를 내지 않음)
     * 반환: 직전과 달라졌는가 (상시 알림 문구를 다시 그릴 때)
     */
    fun check(context: Context, channelId: String, reason: String): Boolean {
        val preferences = context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
        val wasGranted = preferences.getBoolean(KEY_WAS_GRANTED, false)
        val isNowGranted = isGranted(context)
        if (wasGranted == isNowGranted) return false

        // 알림을 먼저 내고 기록 (중간에 죽으면 다음 확인에서 다시 시도)
        val notificationManager = context.getSystemService(NotificationManager::class.java)
        if (isNowGranted) {
            notificationManager?.cancel(NOTIFICATION_ID)
        } else {
            post(context, notificationManager, channelId)
        }
        preferences.edit().putBoolean(KEY_WAS_GRANTED, isNowGranted).apply()
        DiagnosticLog.write(
            context,
            "permission",
            "background location changed granted=$isNowGranted reason=$reason",
        )
        return true
    }

    private fun post(context: Context, notificationManager: NotificationManager?, channelId: String) {
        if (notificationManager == null) return
        val text = AppLocale.localized(context)
        // 누르면 앱이 열리고 "항상 허용" 안내 화면이 뜸
        val contentIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)?.let {
            PendingIntent.getActivity(
                context,
                NOTIFICATION_ID,
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
        val body = text.getString(R.string.permission_lowered_body)
        val notification = Notification.Builder(context, channelId)
            .setContentTitle(text.getString(R.string.permission_lowered_title))
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setSmallIcon(context.applicationInfo.icon)
            .setAutoCancel(true)
            .setContentIntent(contentIntent)
            .build()
        try {
            notificationManager.notify(NOTIFICATION_ID, notification)
            DiagnosticLog.write(context, "notify", "permission lowered notification posted")
        } catch (error: SecurityException) {
            // 알림 권한이 없으면 OS 가 막음. 앱을 열면 안내 화면이 대신
            DiagnosticLog.write(context, "notify", "permission lowered notification blocked error=$error")
        }
    }

    private fun granted(context: Context, permission: String): Boolean =
        context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
}
