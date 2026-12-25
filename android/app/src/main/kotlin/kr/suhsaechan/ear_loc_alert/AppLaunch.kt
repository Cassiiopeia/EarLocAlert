package kr.suhsaechan.ear_loc_alert

import android.app.PendingIntent
import android.content.Context
import android.content.Intent

// 앱을 전면으로 여는 인텐트: 감시 알림, 도착 알림, 화면 승격이 같이 씀

internal fun Context.appLaunchIntent(): Intent? {
    return packageManager.getLaunchIntentForPackage(packageName)?.apply {
        addFlags(
            Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_REORDER_TO_FRONT,
        )
    }
}

internal fun Context.appLaunchPendingIntent(): PendingIntent? {
    val intent = appLaunchIntent() ?: return null
    return PendingIntent.getActivity(
        this,
        0,
        intent,
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )
}
