package kr.suhsaechan.ear_loc_alert

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context

/** 감시 채널(무음): 상시 감시 알림, 판정 연속 실패 안내 */
internal class WatchNotifications(private val context: Context) {

    fun createChannel() {
        val notificationManager = context.getSystemService(NotificationManager::class.java) ?: return
        val text = AppLocale.localized(context)
        // **이미 있어도 다시 만든다.** OS 는 채널 이름과 설명을 만든 시점의 언어로
        // 굳히지만, 같은 아이디로 다시 만들면 이름과 설명만 갱신되고 진동과 소리
        // 같은 사용자 설정은 그대로 남는다. 언어를 바꾼 뒤에도 설정 화면의 채널
        // 이름이 바뀐 언어로 보이게 하려는 것이다 (이슈 #164)
        val channel = NotificationChannel(
            AlertWatchService.WATCH_CHANNEL_ID,
            text.getString(R.string.watch_channel_name),
            // 상시 표시되는 알림이다 — 소리도 헤드업도 없어야 한다
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = text.getString(R.string.watch_channel_description)
            setShowBadge(false)
            enableVibration(false)
            setSound(null, null)
        }
        notificationManager.createNotificationChannel(channel)
    }

    fun build(): Notification {
        val text = AppLocale.localized(context)
        return Notification.Builder(context, AlertWatchService.WATCH_CHANNEL_ID)
            .setContentTitle(text.getString(R.string.watch_notification_title))
            .setContentText(
                text.getString(
                    if (BackgroundLocationGuard.isGranted(context)) {
                        R.string.watch_notification_text
                    } else {
                        R.string.watch_notification_text_permission_lowered
                    },
                ),
            )
            .setSmallIcon(context.applicationInfo.icon)
            .setOngoing(true)
            .setContentIntent(context.appLaunchPendingIntent())
            .build()
    }

    /** 판정 연속 실패 안내: 무음 알림 1건, 누르면 앱이 열리며 감시를 다시 켠다 (#429) */
    fun postDecisionFailure(title: String, body: String) {
        val notificationManager = context.getSystemService(NotificationManager::class.java) ?: return
        val intent = context.appLaunchIntent()?.putExtra(AlertWatchService.EXTRA_LAUNCH_ACTION, AlertWatchService.LAUNCH_ACTION_RESTART_WATCH)
        val contentIntent = intent?.let {
            PendingIntent.getActivity(
                context,
                REQUEST_CODE_RESTART_WATCH,
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
        val notification = Notification.Builder(context, AlertWatchService.WATCH_CHANNEL_ID)
            .setContentTitle(title)
            .setContentText(body)
            .setSmallIcon(context.applicationInfo.icon)
            .setAutoCancel(true)
            .setContentIntent(contentIntent)
            .build()
        try {
            notificationManager.notify(DECISION_FAILURE_NOTIFICATION_ID, notification)
            DiagnosticLog.write(context, "notify", "decision failure notification posted")
        } catch (error: SecurityException) {
            // 알림 권한이 없으면 OS 가 막는다 — 홈 화면 표시가 대신한다
            DiagnosticLog.write(context, "notify", "decision failure notification blocked error=$error")
        }
    }

    private companion object {
        // 판정 연속 실패 안내 알림 (#429): 감시 채널(무음)에 올림
        private const val DECISION_FAILURE_NOTIFICATION_ID = 3002
        private const val REQUEST_CODE_RESTART_WATCH = 2
    }
}
