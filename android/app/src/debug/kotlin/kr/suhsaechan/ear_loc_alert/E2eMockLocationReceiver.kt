package kr.suhsaechan.ear_loc_alert

import android.annotation.SuppressLint
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.location.Location
import android.os.SystemClock
import com.google.android.gms.location.LocationServices

/**
 * e2e 전용 모의 위치 주입 (실기기용, 에뮬레이터 geo fix 대체): 융합 위치에 좌표 1개 설정 (#425)
 * 디버그 소스셋에만 있음 > 릴리스 APK 에는 수신기 자체가 없다
 *
 * 준비: appops set kr.suhsaechan.ear_loc_alert android:mock_location allow
 * 호출: am broadcast -n kr.suhsaechan.ear_loc_alert/.E2eMockLocationReceiver --es lat 37.5 --es lng 127.1
 * 해제: am broadcast -n ... --ez off true
 */
class E2eMockLocationReceiver : BroadcastReceiver() {

    @SuppressLint("MissingPermission")
    override fun onReceive(context: Context, intent: Intent) {
        val appContext = context.applicationContext
        val client = LocationServices.getFusedLocationProviderClient(appContext)
        // 해제: 모의 모드 끄기 (기기를 원래 위치로)
        if (intent.getBooleanExtra(EXTRA_OFF, false)) {
            client.setMockMode(false)
                .addOnSuccessListener { DiagnosticLog.write(appContext, TAG, "mock location off") }
                .addOnFailureListener { DiagnosticLog.write(appContext, TAG, "mock location off failed error=${it.message}") }
            return
        }
        val latitude = intent.getStringExtra(EXTRA_LATITUDE)?.toDoubleOrNull()
        val longitude = intent.getStringExtra(EXTRA_LONGITUDE)?.toDoubleOrNull()
        if (latitude == null || longitude == null) {
            DiagnosticLog.write(appContext, TAG, "mock location skipped reason=bad_args")
            return
        }
        val location = Location(MOCK_PROVIDER).apply {
            this.latitude = latitude
            this.longitude = longitude
            accuracy = MOCK_ACCURACY_METERS
            time = System.currentTimeMillis()
            elapsedRealtimeNanos = SystemClock.elapsedRealtimeNanos()
        }
        // 모의 모드 켜기 > 좌표 설정 (실패는 기록만)
        client.setMockMode(true)
            .continueWithTask { client.setMockLocation(location) }
            .addOnSuccessListener { DiagnosticLog.write(appContext, TAG, "mock location set lat=$latitude lng=$longitude") }
            .addOnFailureListener { DiagnosticLog.write(appContext, TAG, "mock location failed error=${it.message}") }
    }

    private companion object {
        const val TAG = "e2e"
        const val EXTRA_LATITUDE = "lat"
        const val EXTRA_LONGITUDE = "lng"
        const val EXTRA_OFF = "off"
        const val MOCK_PROVIDER = "fused"

        // 모의 좌표 정확도 (5m): 정밀 판정 정확도 기준 안쪽
        const val MOCK_ACCURACY_METERS = 5f
    }
}
