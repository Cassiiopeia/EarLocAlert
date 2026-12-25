package kr.suhsaechan.ear_loc_alert

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.drawable.Icon

/** 도착·출발 알림(무음 채널): 표시, 지움, 시간 초과 뒤 지울 수 있게 다시 달기, "끄기" 버튼 */
internal class ArrivalNotification(private val context: Context) {

    /**
     * 도착·출발 알림을 띄운다 (이슈 #102).
     *
     * **소리는 내지 않는다.** 채널을 무음으로 만든다 — 이어폰 연결 판정은
     * Dart 에만 있고, 여기서 소리가 나가면 그 판정을 우회해 스피커로 샌다
     * (docs/03-DOMAIN.md 규칙 5, docs/10-DECISIONS.md 019).
     *
     * 전체화면 인텐트를 건다. 화면이 꺼졌거나 잠겨 있으면 알림 화면이
     * 바로 올라오고, 켜져 있으면 OS 가 헤드업으로 강등한다 — 그 경우는
     * [AlertWatchService] 의 화면 승격이 담당한다. Android 14+ 에서 권한이 없으면
     * 조용히 헤드업으로 떨어질 뿐 알림 자체는 뜬다.
     */
    fun show(decision: AlertDecision) {
        try {
            createArrivalChannel()
            val notificationManager = context.getSystemService(NotificationManager::class.java)
            if (notificationManager == null) {
                DiagnosticLog.write(context, "alert", "notification post skipped reason=no_manager")
                return
            }
            notificationManager.notify(
                ARRIVAL_NOTIFICATION_ID,
                buildArrivalNotification(decision, ongoing = true),
            )
        } catch (error: Exception) {
            // 알림 권한이 없으면 여기서 막힌다 — 진동과 화면 승격은 계속된다.
            // 무엇이 막혔는지는 남긴다. 아무것도 안 뜨는 이유가 이것일 수 있다
            DiagnosticLog.write(context, "alert", "notification post failed $error")
        }
    }

    /** 사용자가 알림의 "끄기"로 끝냄 > 알림 제거 */
    fun cancel() {
        try {
            val notificationManager = context.getSystemService(NotificationManager::class.java)
            if (notificationManager == null) {
                DiagnosticLog.write(context, "alert", "notification cancel skipped reason=no_manager")
                return
            }
            notificationManager.cancel(ARRIVAL_NOTIFICATION_ID)
        } catch (error: Exception) {
            DiagnosticLog.write(context, "alert", "notification cancel failed error=$error")
        }
    }

    /** 시간 초과 후 스와이프로 지울 수 있게 다시 단다 */
    fun release(decision: AlertDecision?) {
        try {
            val notificationManager = context.getSystemService(NotificationManager::class.java) ?: return
            notificationManager.notify(
                ARRIVAL_NOTIFICATION_ID,
                buildArrivalNotification(decision, ongoing = false),
            )
        } catch (error: Exception) {
            // 실패하면 지울 수 없는 알림이 남는다 — 앱을 열면 정리된다
            DiagnosticLog.write(context, "alert", "notification release failed $error")
        }
    }

    private fun createArrivalChannel() {
        val notificationManager = context.getSystemService(NotificationManager::class.java) ?: return
        val text = AppLocale.localized(context)
        // 이미 있어도 다시 만든다 — 이름과 설명만 갱신된다 ([WatchNotifications.createChannel] 참조, 이슈 #164)
        val channel = NotificationChannel(
            ARRIVAL_CHANNEL_ID,
            text.getString(R.string.arrival_channel_name),
            // 헤드업으로 뜨려면 HIGH 이상이어야 한다
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = text.getString(R.string.arrival_channel_description)
            // 진동은 서비스가 직접 건다 — 채널 진동과 겹치면 패턴이 어긋난다
            enableVibration(false)
            // **소리 없음.** 이어폰 판정을 우회할 수 없어야 한다
            setSound(null, null)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }
        notificationManager.createNotificationChannel(channel)
    }

    private fun buildArrivalNotification(
        decision: AlertDecision?,
        ongoing: Boolean,
    ): Notification {
        val text = AppLocale.localized(context)
        val title = decision?.placeName?.takeIf { it.isNotBlank() }
            ?: text.getString(R.string.arrival_default_title)
        val body = text.getString(
            if (decision?.direction == "exit") R.string.arrival_body_exit
            else R.string.arrival_body_enter,
        )
        val pending = context.appLaunchPendingIntent()

        return Notification.Builder(context, ARRIVAL_CHANNEL_ID)
            .setContentTitle(title)
            .setContentText(body)
            .setSmallIcon(context.applicationInfo.icon)
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(pending)
            // **스와이프로 지워지지 않는다** (이슈 #84 와 같은 이유).
            // 울리는 중에 알림을 잃으면 끌 방법이 사라진다.
            .setOngoing(ongoing)
            .setAutoCancel(!ongoing)
            .apply {
                // 화면이 꺼졌거나 잠겼을 때 알림 화면을 직접 띄운다.
                // 시간 초과 후에는 화면을 깨울 이유가 없다
                if (ongoing && pending != null) setFullScreenIntent(pending, true)

                // **끄기 버튼** (이슈 #130).
                //
                // 앱이 죽으면 Dart 가 해제 신호를 보낼 수 없고, 알림을 탭해
                // 앱을 열어도 세션이 없어 알림 화면이 뜨지 않는다. 그러면
                // 사용자에게 남는 선택지가 강제 중지뿐이다 — 실제로 그런
                // 일이 있었다.
                //
                // 이 버튼은 **서비스로 직접 간다.** Dart 를 거치지 않으므로
                // 앱이 죽어 있어도 멈춘다.
                if (ongoing) {
                    addAction(
                        Notification.Action.Builder(
                            Icon.createWithResource(
                                context,
                                android.R.drawable.ic_menu_close_clear_cancel,
                            ),
                            text.getString(R.string.arrival_action_dismiss),
                            stopAlertPendingIntent(),
                        ).build(),
                    )
                }
            }
            .build()
    }

    /**
     * 알림의 "끄기" 버튼이 보낼 신호 (이슈 #130).
     *
     * `getService` 라 **앱 프로세스와 무관하게** [AlertWatchService] 가 직접 받는다.
     * 진동을 멈추고 알림까지 지운다.
     */
    private fun stopAlertPendingIntent(): PendingIntent {
        val intent = Intent(context, AlertWatchService::class.java)
            .setAction(AlertWatchService.ACTION_DISMISS_ALERT)
        return PendingIntent.getService(
            context,
            REQUEST_CODE_STOP_ALERT,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private companion object {
        /**
         * 도착·출발 알림 채널 (이슈 #102)
         *
         * **왜 새 채널인가** — Dart `BackgroundAlertNotifier` 의
         * `ear_loc_alert_geofence` 는 채널 진동이 켜져 있다. 앱 프로세스가
         * 없는 iOS·구 경로에서는 그것 말고 진동 수단이 없기 때문이다.
         * 여기서는 서비스가 직접 반복 진동을 걸므로 채널 진동이 겹치면
         * 패턴이 어긋난다. 채널 설정은 최초 생성 시 고정되어 나중에 못
         * 바꾸므로, 공유하지 않고 나눈다.
         */
        private const val ARRIVAL_CHANNEL_ID = "ear_loc_alert_arrival"

        /**
         * **Dart `BackgroundAlertNotifier.notificationId` 와 같은 값이다.**
         *
         * 앱이 승격하거나 정리할 때 이 id 로 취소한다 (`app.dart`
         * `_cancelBackgroundNotification`). 한쪽만 바꾸면 지워지지 않는
         * 알림이 남는다.
         */
        private const val ARRIVAL_NOTIFICATION_ID = 2001

        /**
         * 알림의 "끄기" 버튼용 요청 코드 (이슈 #130).
         *
         * 앱 실행용(0)과 달라야 한다 — 같으면 PendingIntent 가 서로 덮어써
         * 버튼을 눌러도 앱만 열린다.
         */
        private const val REQUEST_CODE_STOP_ALERT = 1
    }
}
