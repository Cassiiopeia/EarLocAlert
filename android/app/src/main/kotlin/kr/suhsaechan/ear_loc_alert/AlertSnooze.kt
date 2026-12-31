package kr.suhsaechan.ear_loc_alert

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.drawable.Icon
import android.os.Handler
import android.os.PowerManager
import android.os.SystemClock
import org.json.JSONArray
import org.json.JSONObject

/**
 * 다시 깨우기 예약 (#562): 저장 > 서비스 타이머 + 보조 알람 > 첫 알람과 같은 발화
 *
 * 첫 알람 경로는 그대로 두고 [fire] 만 호출. 문구와 진동 값은 Dart 가 예약할 때 넘김
 */
internal class AlertSnooze(
    private val context: Context,
    private val handler: Handler,
    private val onDue: () -> Unit,
) {
    private val store = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    private val dueTask = Runnable { onDue() }
    private var wakeLock: PowerManager.WakeLock? = null

    val isWaiting: Boolean get() = store.contains(KEY_PAYLOAD)

    /** 저장과 타이머까지 되면 true. 실패하면 아무것도 남기지 않음 */
    fun schedule(payload: Map<*, *>): Boolean = try {
        val json = JSONObject()
        payload.forEach { (key, value) ->
            json.put(key.toString(), if (value is List<*>) JSONArray(value) else value)
        }
        check(store.edit().putString(KEY_PAYLOAD, json.toString()).commit()) { "save failed" }
        cancelMissedNotification()
        check(arm()) { "arm failed" }
        DiagnosticLog.write(context, "snooze", "scheduled")
        true
    } catch (error: Exception) {
        DiagnosticLog.write(context, "snooze", "schedule failed $error")
        clear()
        false
    }

    /** 재부팅·앱 교체·서비스 재시작 뒤 다시 걺. 지난 시각은 바로 [onDue] 가 판단 */
    fun restore() {
        if (!isWaiting) return
        DiagnosticLog.write(context, "snooze", "restored")
        arm()
    }

    /** 저장된 값 (없거나 깨졌으면 null) */
    fun payload(): Map<String, Any?>? {
        val raw = store.getString(KEY_PAYLOAD, null) ?: return null
        return try {
            val json = JSONObject(raw)
            json.keys().asSequence().associateWith { key ->
                when (val value = json.get(key)) {
                    is JSONArray -> List(value.length()) { value.get(it) }
                    else -> value
                }
            }
        } catch (error: Exception) {
            DiagnosticLog.write(context, "snooze", "stored value unreadable $error")
            null
        }
    }

    /** 타이머·알람·대기 알림을 걷고 저장 값을 지움 */
    fun clear() {
        store.edit().remove(KEY_PAYLOAD).apply()
        release()
        alarmManager()?.cancel(dueIntent())
        notificationManager()?.cancel(WAITING_NOTIFICATION_ID)
    }

    /** 서비스 종료: 저장 값은 두고 타이머만 걷음 */
    fun release() {
        handler.removeCallbacks(dueTask)
        wakeLock?.takeIf { it.isHeld }?.release()
        wakeLock = null
    }

    /** 30분 넘게 늦음: 울리지 않고 놓친 것을 알림 */
    fun showMissed(payload: Map<String, Any?>) {
        val notification = builder(payload)
            .setContentText(payload["missedText"] as? String)
            .setAutoCancel(true)
            .build()
        post(MISSED_NOTIFICATION_ID, notification)
    }

    private fun arm(): Boolean {
        val payload = payload() ?: return false
        val dueAt = (payload["dueAtMs"] as? Number)?.toLong() ?: return false
        val delay = (dueAt - System.currentTimeMillis()).coerceAtLeast(0L)

        release()
        // 화면이 꺼져도 타이머가 제시간에 돌게 붙잡음 (최대 5분 설정 + 여유)
        wakeLock = context.getSystemService(PowerManager::class.java)
            ?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "ear_loc_alert:snooze")
            ?.apply { acquire(delay + WAKE_LOCK_MARGIN_MS) }
        handler.postDelayed(dueTask, delay)
        // 프로세스가 죽었을 때의 보조. 정확 알람 권한 없이 쓰므로 몇 분 늦을 수 있음
        alarmManager()?.setAndAllowWhileIdle(
            AlarmManager.ELAPSED_REALTIME_WAKEUP,
            SystemClock.elapsedRealtime() + delay + BACKUP_DELAY_MS,
            dueIntent(),
        )
        showWaiting(payload, dueAt)
        return true
    }

    // 화면을 꺼도 남은 시간이 보이는 진행 알림 + 끄기
    private fun showWaiting(payload: Map<String, Any?>, dueAt: Long) {
        val cancel = PendingIntent.getService(
            context,
            REQUEST_CODE_CANCEL,
            Intent(context, AlertWatchService::class.java)
                .setAction(AlertWatchService.ACTION_CANCEL_SNOOZE),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val notification = builder(payload)
            .setContentText(payload["waitingText"] as? String)
            .setOngoing(true)
            .setUsesChronometer(true)
            .setChronometerCountDown(true)
            .setShowWhen(true)
            .setWhen(dueAt)
            .addAction(
                Notification.Action.Builder(
                    Icon.createWithResource(context, android.R.drawable.ic_menu_close_clear_cancel),
                    payload["stopLabel"] as? String,
                    cancel,
                ).build(),
            )
            .build()
        post(WAITING_NOTIFICATION_ID, notification)
    }

    private fun builder(payload: Map<String, Any?>): Notification.Builder =
        Notification.Builder(context, AlertWatchService.WATCH_CHANNEL_ID)
            .setContentTitle(payload["title"] as? String)
            .setSmallIcon(context.applicationInfo.icon)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(context.appLaunchPendingIntent())

    private fun post(id: Int, notification: Notification) {
        try {
            notificationManager()?.notify(id, notification)
        } catch (error: Exception) {
            // 알림 권한이 없어도 타이머와 발화는 계속
            DiagnosticLog.write(context, "snooze", "notification post failed $error")
        }
    }

    private fun cancelMissedNotification() {
        notificationManager()?.cancel(MISSED_NOTIFICATION_ID)
    }

    private fun dueIntent(): PendingIntent = PendingIntent.getForegroundService(
        context,
        REQUEST_CODE_DUE,
        Intent(context, AlertWatchService::class.java)
            .setAction(AlertWatchService.ACTION_SNOOZE_DUE),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun alarmManager() = context.getSystemService(AlarmManager::class.java)

    private fun notificationManager() = context.getSystemService(NotificationManager::class.java)

    private companion object {
        const val PREFS_NAME = "alert_snooze"
        const val KEY_PAYLOAD = "payload"
        const val WAITING_NOTIFICATION_ID = 3011
        const val MISSED_NOTIFICATION_ID = 3012
        // 0 앱 열기, 1 알림 끄기, 4001 주기 점검과 겹치지 않는 값
        const val REQUEST_CODE_CANCEL = 5001
        const val REQUEST_CODE_DUE = 5002
        const val WAKE_LOCK_MARGIN_MS = 30_000L
        // 서비스 타이머가 먼저 돌게 늦춰 둠
        const val BACKUP_DELAY_MS = 5_000L
    }
}
