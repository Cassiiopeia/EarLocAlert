package kr.suhsaechan.ear_loc_alert

import android.content.Context
import android.content.Intent
import android.location.Location
import android.os.PowerManager
import kr.suhsaechan.ear_loc_alert.AlertWatchService.Companion.EXTRA_ACCURACY
import kr.suhsaechan.ear_loc_alert.AlertWatchService.Companion.EXTRA_ENTERED
import kr.suhsaechan.ear_loc_alert.AlertWatchService.Companion.EXTRA_GEOFENCES
import kr.suhsaechan.ear_loc_alert.AlertWatchService.Companion.EXTRA_LATITUDE
import kr.suhsaechan.ear_loc_alert.AlertWatchService.Companion.EXTRA_LONGITUDE
import kr.suhsaechan.ear_loc_alert.AlertWatchService.Companion.EXTRA_OUTER_IDS
import kr.suhsaechan.ear_loc_alert.AlertWatchService.Companion.EXTRA_PLACE_IDS
import kr.suhsaechan.ear_loc_alert.AlertWatchService.Companion.EXTRA_PROXIMITY_IDS
import kr.suhsaechan.ear_loc_alert.AlertWatchService.Companion.lastRegisteredIds

// 지오펜스 등록 동기화, 진입·이탈 이벤트와 판정 결과 처리

/** 앱이 보낸 등록 목록을 OS 에 반영한다 (이슈 #93) */
internal fun AlertWatchService.handleSyncGeofences(intent: Intent) {
    @Suppress("UNCHECKED_CAST", "DEPRECATION")
    val fences = intent.getSerializableExtra(EXTRA_GEOFENCES)
        as? ArrayList<HashMap<String, Any?>>
    if (fences == null) {
        DiagnosticLog.write(this, "sync", "geofence sync skipped reason=invalid_extra")
        return
    }
    applyGeofences(fences)
}

/** 권한 확인 > 다시 갖춰졌으면 저장된 장소를 한 번 재등록 (#473, #516) */
internal fun AlertWatchService.checkBackgroundLocation(reason: String): Boolean {
    val isChanged = BackgroundLocationGuard.check(this, reason)
    // 생성 중에는 엔진이, 등록 중(sync)에는 지금 호출이 등록함
    val isRestored = isChanged && reason != "service_created" && reason != "sync" &&
        BackgroundLocationGuard.read(this) == BackgroundLocationGuard.Access.OK
    if (isRestored) restoreGeofences("permission_restored")
    return isChanged
}

/** 저장된 장소를 다시 등록하고 지금 위치로 한 번 맞춤 (이미 안인 장소는 inside → inside 라 다시 안 울림) */
internal fun AlertWatchService.restoreGeofences(reason: String) {
    val fences = WatchState.loadFences(this)
    if (fences.isEmpty()) return
    DiagnosticLog.write(this, "sync", "registering geofences again reason=$reason places=${fences.size}")
    applyGeofences(fences)
    checkNow(reason)
}

/**
 * 등록 목록을 OS 에 반영한다.
 *
 * 두 경로가 공유한다 — 앱이 보낸 것(`ACTION_SYNC_GEOFENCES`)과 엔진이
 * 재부팅 후 스스로 복원한 것(`WatchEngine.onSyncRequested`).
 */
internal fun AlertWatchService.applyGeofences(fences: List<Map<String, Any?>>) {
    // 등록은 비동기: 실패하면 "감시 중" 표시를 거둠 (#448)
    registrar.sync(fences) {
        lastRegisteredIds = emptyList()
        WatchState.clearRegistered(this)
    }
    lastRegisteredIds = registrar.registeredIds()

    // 서비스가 없어도 복구할 수 있게 네이티브 사본을 남긴다 (이슈 #159)
    WatchState.saveFences(this, fences)
    WatchState.markRegistered(this)

    // 중간 단계 판단용 장소 목록도 같은 시점에 맞춘다 (이슈 #260)
    places = fences.mapNotNull(WatchPlace::fromMap)
    val knownIds = places.map { it.id }.toSet()
    outerPlaces.retainAll(knownIds)
    settledPlaces.retainAll(knownIds)
    DiagnosticLog.write(
        this,
        "tier",
        "tier places synced places=${places.size} " +
            places.joinToString(" ") {
                "${it.shortId}(r=${it.radiusMeters.toInt()} prox=${it.proximityRadiusMeters.toInt()} " +
                    "outer=${it.outerRadiusMeters.toInt()} windows=${it.windows.size} dir=${it.direction})"
            },
    )
    reconcileTiers("sync")

    // 등록 개수가 0 이면 어떤 도착도 감지되지 않는다 (이슈 #95)
    DiagnosticLog.write(
        this,
        "watch",
        "native geofences registered=${lastRegisteredIds.size} requested=${fences.size}",
    )

    // 등록 대상이 사라지면 정밀 감시도 의미가 없다
    if (fences.isEmpty()) stopPreciseTracking("no_places")

    // 처음부터 대략 위치만 허용한 경우: 장소가 생긴 지금 알림 (#516)
    checkBackgroundLocation("sync")
}

/**
 * 지오펜스 이벤트를 처리한다 (이슈 #93).
 *
 * **근접 반경**은 정밀 감시 대상 소속을 바꾼다 — 그 자체로는 알림이 아니다 (켤지는 [reconcilePrecise]).
 * **실제 반경**은 판정 대상이다. 정밀 감시가 죽어 있어도(권한 취소·
 * 스트림 오류) 이 경로로 알림이 나간다.
 *
 * 두 경로가 같은 상태 저장소(Drift)를 보므로 어느 쪽이 먼저 도착하든
 * 두 번째는 전이가 없어 조용히 넘어간다 — 중복 발화가 구조적으로 막힌다.
 */
internal fun AlertWatchService.handleGeofenceEvent(intent: Intent) {
    val entered = intent.getBooleanExtra(EXTRA_ENTERED, false)
    val proximityIds = intent.getStringArrayListExtra(EXTRA_PROXIMITY_IDS).orEmpty()
    val placeIds = intent.getStringArrayListExtra(EXTRA_PLACE_IDS).orEmpty()
    val outerIds = intent.getStringArrayListExtra(EXTRA_OUTER_IDS).orEmpty()
    val latitude =
        if (intent.hasExtra(EXTRA_LATITUDE)) intent.getDoubleExtra(EXTRA_LATITUDE, 0.0)
        else null
    val longitude =
        if (intent.hasExtra(EXTRA_LONGITUDE)) intent.getDoubleExtra(EXTRA_LONGITUDE, 0.0)
        else null
    val accuracyMeters =
        if (intent.hasExtra(EXTRA_ACCURACY)) intent.getDoubleExtra(EXTRA_ACCURACY, 0.0)
        else null

    // 바깥 원은 중간 단계 위치 감시를 켜고 끈다 (이슈 #260)
    if (outerIds.isNotEmpty()) {
        if (entered) outerPlaces += outerIds else outerPlaces -= outerIds.toSet()
        DiagnosticLog.write(
            this,
            "tier",
            "outer ring ${if (entered) "ENTER" else "EXIT"} " +
                "places=${outerIds.joinToString(",") { it.take(8) }} " +
                "outer_inside=${outerPlaces.size} ${DeviceState.snapshot(this)}",
        )
        reconcileMid(if (entered) "outer_enter" else "outer_exit")
    }

    if (proximityIds.isNotEmpty()) {
        DiagnosticLog.write(
            this,
            "tier",
            "proximity ring ${if (entered) "ENTER" else "EXIT"} " +
                "places=${proximityIds.joinToString(",") { it.take(8) }} " +
                "mid_running=${midTracker.isRunning} precise_running=${tracker.isRunning}",
        )
        // 소속만 갱신, 실제 GPS 는 시간대·처리 완료를 보고 정함 (#318)
        if (entered) proximityPlaces += proximityIds else proximityPlaces -= proximityIds.toSet()
        reconcilePrecise(if (entered) "proximity_enter" else "proximity_exit")
    }

    // 장소별 전이 순번 (위치 확인 대기 중 새 전이가 왔는지 구분)
    val sequenceByPlaceId = transitionSequence.advance(placeIds)

    fun evaluatePlaces(confirmedFix: Location?, onPlaceFinished: () -> Unit = {}) {
        for (placeId in placeIds) {
            // 늦은 진입은 버림: 이탈 뒤에 진입을 판정하면 떠난 장소가 울리고 상태가 '안'으로 남음 (#516)
            if (!transitionSequence.isLatest(placeId, sequenceByPlaceId[placeId])) {
                DiagnosticLog.write(
                    this,
                    "geofence",
                    "late enter dropped place=${placeId.take(8)} reason=newer_transition",
                )
                onPlaceFinished()
                continue
            }
            releaseSettledByTransition(placeId, entered)
            engine.evaluateOsTransition(
                placeId, entered, latitude, longitude, accuracyMeters, confirmedFix,
            ) { decision ->
                handleDecision(decision)
                onPlaceFinished()
            }
        }
    }

    // 거친 진입 좌표: 정확한 위치를 짧게 한 번 더 확인하고 판정 (#516). 못 받아도 판정은 함
    if (entered && accuracyMeters != null && isCoarseForAny(placeIds, accuracyMeters)) {
        // 화면이 꺼진 절전 중에도 대기가 늘어지지 않게 CPU 유지: 전 장소 판정 뒤 해제
        val wakeLock = acquireCoarseConfirmWakeLock()
        var remainingPlaceCount = placeIds.size
        locationProvider.fetch(durationMs = COARSE_CONFIRM_TIMEOUT_MS, maxAgeMs = COARSE_CONFIRM_MAX_AGE_MS) { fix ->
            DiagnosticLog.write(this, "geofence", "coarse enter confirm acc=$accuracyMeters fix_acc=${fix?.accuracy}")
            evaluatePlaces(fix) {
                remainingPlaceCount -= 1
                // 상한이 지나 이미 풀린 잠금은 다시 풀지 않음
                if (remainingPlaceCount == 0 && wakeLock.isHeld) wakeLock.release()
            }
        }
    } else {
        evaluatePlaces(null)
    }
}

/** 좌표 오차가 반경보다 크면 거친 좌표 (정밀 판정이 판정을 미루는 기준과 같음) */
private fun AlertWatchService.isCoarseForAny(placeIds: List<String>, accuracyMeters: Double): Boolean =
    placeIds.any { placeId ->
        val radiusMeters = places.firstOrNull { it.id == placeId }?.radiusMeters?.toDouble() ?: 0.0
        accuracyMeters > radiusMeters
    }

// 정확한 위치 확인 상한 시간, 이미 받아 둔 위치를 쓰는 허용 나이
/** 판정이 끝나지 않는 경로(엔진 종료, 대기열 버림)는 상한에서 자동 해제 */
private fun AlertWatchService.acquireCoarseConfirmWakeLock(): PowerManager.WakeLock =
    (getSystemService(Context.POWER_SERVICE) as PowerManager)
        .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, COARSE_CONFIRM_WAKE_LOCK_TAG)
        .apply {
            setReferenceCounted(false)
            acquire(COARSE_CONFIRM_WAKE_LOCK_TIMEOUT_MS)
        }

private const val COARSE_CONFIRM_WAKE_LOCK_TAG = "EarLocAlert:coarseEnterConfirm"
// 확인 상한 8초 + 콜백 여유 1초 + 판정 (12초)
private const val COARSE_CONFIRM_WAKE_LOCK_TIMEOUT_MS = 12_000L
private const val COARSE_CONFIRM_TIMEOUT_MS = 8_000L
private const val COARSE_CONFIRM_MAX_AGE_MS = 5_000L

/** 판정 결과 처리 (OS 전이·중간 단계·정밀 공통): 알림이면 처리 완료 표시 > 발화 */
internal fun AlertWatchService.handleDecision(decision: AlertDecision) {
    if (!decision.shouldAlert) return
    settleAfterAlert(decision)
    beginAlert(decision)
}
