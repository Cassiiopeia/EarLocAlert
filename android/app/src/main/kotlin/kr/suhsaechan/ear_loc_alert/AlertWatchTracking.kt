package kr.suhsaechan.ear_loc_alert

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.location.Location
import android.os.Build
import android.os.SystemClock
import kr.suhsaechan.ear_loc_alert.AlertWatchService.Companion.GUARD_TICK_REASON
import kr.suhsaechan.ear_loc_alert.AlertWatchService.Companion.MID_SCHEDULE_MARGIN_MIN
import kr.suhsaechan.ear_loc_alert.AlertWatchService.Companion.PRECISE_START_MARGIN_M
import kr.suhsaechan.ear_loc_alert.AlertWatchService.Companion.PRECISE_TIMEOUT_MS
import kr.suhsaechan.ear_loc_alert.AlertWatchService.Companion.SCREEN_CHECK_THROTTLE_MS
import kr.suhsaechan.ear_loc_alert.AlertWatchService.Companion.TIER_GUARD_INTERVAL_MS

// 위치 단계 감시: 중간 단계·정밀 감시 켜고 끄기, 측정값 판정, 화면 켜짐 점검, 처리 완료 장소

/**
 * 중간 단계 위치 감시를 켜고 끌지 정한다.
 *
 * **켜는 조건** — 바깥 원 안에 있고, 그 장소의 알림 시간대가 열려 있거나
 * [MID_SCHEDULE_MARGIN_MIN] 분 안에 열린다. 둘 중 하나라도 어긋나거나 정밀 감시 중이면 끈다.
 *
 * 이벤트가 올 때마다, 장소 목록이 바뀔 때마다, 그리고 주기적으로 부른다.
 * 주기 호출은 "아직 안 열렸던 시간대가 열렸는가"를 잡는다 — 바깥 원
 * 이벤트는 시간대와 무관하게 한 번만 오기 때문이다.
 */
internal fun AlertWatchService.reconcileMid(reason: String) {
    val nowMs = System.currentTimeMillis()
    val inside = places.filter { it.id in outerPlaces }
    val eligible = inside.filter { it.isScheduleActive(nowMs, MID_SCHEDULE_MARGIN_MIN) }

    // 정밀 감시 중이면 균형 전력 스트림은 중복 — 정밀이 멈출 때 다시 확인 (#318)
    if (eligible.isNotEmpty() && !tracker.isRunning) {
        if (!midTracker.isRunning) {
            val started = midTracker.start { location -> handleFix(location, "mid") }
            if (started) {
                midStartedElapsedMs = SystemClock.elapsedRealtime()
                midFixCount = 0
                DiagnosticLog.write(
                    this,
                    "mid",
                    "mid tracking started reason=$reason " +
                        "targets=${eligible.joinToString(",") { it.shortId }} " +
                        "outer_inside=${inside.size} ${DeviceState.snapshot(this)}",
                )
            } else {
                DiagnosticLog.write(this, "mid", "mid tracking start failed reason=permission_missing")
            }
        }
    } else {
        if (midTracker.isRunning) {
            midTracker.stop()
            val ranS = (SystemClock.elapsedRealtime() - midStartedElapsedMs) / 1000
            val stopReason = when {
                eligible.isNotEmpty() -> "precise_running"
                inside.isEmpty() -> "left_outer_ring"
                else -> "outside_schedule"
            }
            DiagnosticLog.write(
                this,
                "mid",
                "mid tracking stopped reason=$stopReason " +
                    "trigger=$reason fixes=$midFixCount ran_s=$ranS ${DeviceState.snapshot(this)}",
            )
        } else if (eligible.isEmpty() && inside.isNotEmpty() && reason != GUARD_TICK_REASON) {
            // 바깥 원 안인데 시간대가 아니라 안 켜는 경우 — 안 울린 이유를 남긴다
            DiagnosticLog.write(
                this,
                "mid",
                "mid tracking idle reason=outside_schedule trigger=$reason " +
                    "outer_inside=${inside.joinToString(",") { it.shortId }}",
            )
        }
    }

    scheduleTierGuard()
}

/** 정밀 > 중간 단계 순서로 다시 판단 (정밀 상태가 중간 단계 켜짐을 좌우) */
internal fun AlertWatchService.reconcileTiers(reason: String) {
    reconcilePrecise(reason)
    reconcileMid(reason)
}

/** 바깥 원·근접 원 안에 있는 동안 시간대 변화를 계속 지켜본다 */
internal fun AlertWatchService.scheduleTierGuard() {
    handler.removeCallbacks(tierGuardTask)
    if (outerPlaces.isNotEmpty() || proximityPlaces.isNotEmpty()) {
        handler.postDelayed(tierGuardTask, TIER_GUARD_INTERVAL_MS)
    }
}

/**
 * 위치 한 건을 처리한다 — 중간 단계 측정·화면 켜짐·서비스 시작 때 공통이다.
 *
 * 하는 일: ① 바깥 원 소속을 실측으로 바로잡고 ② 근접 원 근처면 정밀
 * 감시 대상에 넣고 ③ 기존 판정기에 넘긴다. **알림 여부는 ③ 이 정한다.**
 */
internal fun AlertWatchService.handleFix(location: Location, source: String) {
    if (source == "mid") midFixCount++
    val nowMs = System.currentTimeMillis()
    val ageS = (SystemClock.elapsedRealtimeNanos() - location.elapsedRealtimeNanos) / 1_000_000_000L

    // 장소별 거리 — 안 울린 이유를 사후에 가리려면 거리가 전부 있어야 한다
    val distances = places.associateWith { it.distanceTo(location.latitude, location.longitude) }
    DiagnosticLog.write(
        this,
        "mid",
        "fix source=$source lat=${location.latitude} lng=${location.longitude} " +
            "acc=${location.accuracy.toInt()}m age_s=$ageS provider=${location.provider} " +
            "mid_fixes=$midFixCount " +
            distances.entries.joinToString(" ") { (place, dist) ->
                "${place.shortId}:dist=${dist.toInt()}m" +
                    "(actual=${place.radiusMeters.toInt()} prox=${place.proximityRadiusMeters.toInt()} " +
                    "outer=${place.outerRadiusMeters.toInt()} " +
                    "schedule=${place.isScheduleActive(nowMs, MID_SCHEDULE_MARGIN_MIN)})"
            },
    )

    // ① 바깥 원 소속을 실측으로 맞춘다 — OS 이벤트가 늦거나 없어도 어긋나지 않게
    var membershipChanged = false
    for ((place, dist) in distances) {
        if (place.outerRadiusMeters <= 0f) continue
        val inside = dist <= place.outerRadiusMeters
        if (inside && outerPlaces.add(place.id)) membershipChanged = true
        if (!inside && outerPlaces.remove(place.id)) membershipChanged = true
    }
    if (membershipChanged) {
        DiagnosticLog.write(
            this,
            "tier",
            "outer membership corrected by fix source=$source outer_inside=${outerPlaces.size}",
        )
    }

    // ② 근접 원 근처(여유 포함)면 정밀 감시로 올린다. 시간대 밖이면 올리지 않는다
    val near = distances.filter { (place, dist) ->
        dist <= place.proximityRadiusMeters + PRECISE_START_MARGIN_M &&
            place.isScheduleActive(nowMs, MID_SCHEDULE_MARGIN_MIN)
    }.keys.map { it.id }
    val newlyNear = near.filter { it !in proximityPlaces }
    if (newlyNear.isNotEmpty()) {
        DiagnosticLog.write(
            this,
            "tier",
            "precise start requested by fix source=$source " +
                "targets=${newlyNear.joinToString(",") { it.take(8) }}",
        )
        proximityPlaces += newlyNear
    }
    releaseSettledByFix(location, source)

    // ③ 기존 판정기에 넘긴다 — 중복 발화는 상태 전이가 막는다
    evaluateFix(location)

    reconcileTiers("fix_$source")
}

internal fun AlertWatchService.evaluateFix(location: Location) {
    engine.evaluatePosition(
        latitude = location.latitude,
        longitude = location.longitude,
        accuracyMeters = location.accuracy.toDouble(),
        timestampMs = location.time,
        onDecision = ::handleDecision,
    )
}

/**
 * 현재 위치를 1회 조회해 [handleFix] 로 처리한다.
 *
 * **GPS 를 켜지 않는다.** 균형 전력으로 최근 값(1분 이내)을 우선 쓰고,
 * 없으면 짧게(5초) 기다린다. 화면 켜짐마다 불리므로 가벼워야 한다.
 */
internal fun AlertWatchService.checkNow(reason: String) {
    val nowMs = System.currentTimeMillis()
    if (places.none { it.isScheduleActive(nowMs, MID_SCHEDULE_MARGIN_MIN) }) {
        DiagnosticLog.write(
            this,
            "mid",
            "one-shot check skipped reason=$reason cause=no_active_schedule places=${places.size}",
        )
        return
    }
    if (alerting) {
        DiagnosticLog.write(this, "mid", "one-shot check skipped reason=$reason cause=alerting")
        return
    }
    locationProvider.fetch(
        priority = com.google.android.gms.location.Priority.PRIORITY_BALANCED_POWER_ACCURACY,
        durationMs = 5_000L,
        maxAgeMs = 60_000L,
    ) { location ->
        if (location == null) {
            DiagnosticLog.write(this, "mid", "one-shot check failed reason=$reason cause=no_location")
        } else {
            handleFix(location, reason)
        }
    }
}

internal fun AlertWatchService.registerScreenReceiver() {
    if (screenReceiverRegistered) return
    try {
        val filter = IntentFilter(Intent.ACTION_SCREEN_ON)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(screenReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(screenReceiver, filter)
        }
        screenReceiverRegistered = true
    } catch (error: Exception) {
        // 등록 실패는 기능이 하나 줄 뿐이다 — 기록만 남기고 감시는 계속한다
        DiagnosticLog.write(this, "screen", "screen receiver register failed $error")
    }
}

internal fun AlertWatchService.onScreenOn() {
    // 위치 확인 간격 제한과 무관하게 권한은 매번 (#473)
    if (checkBackgroundLocation("screen_on")) startWatchForeground()
    val now = SystemClock.elapsedRealtime()
    val sinceLastS =
        if (lastScreenCheckElapsedMs == 0L) "first" else ((now - lastScreenCheckElapsedMs) / 1000).toString()
    if (lastScreenCheckElapsedMs != 0L && now - lastScreenCheckElapsedMs < SCREEN_CHECK_THROTTLE_MS) {
        DiagnosticLog.write(this, "screen", "screen on, check skipped cause=throttled since_last_s=$sinceLastS")
        return
    }
    lastScreenCheckElapsedMs = now
    DiagnosticLog.write(
        this,
        "screen",
        "screen on, checking position since_last_s=$sinceLastS " +
            "mid_running=${midTracker.isRunning} precise_running=${tracker.isRunning} " +
            "alerting=$alerting places=${places.size} ${DeviceState.snapshot(this)}",
    )
    checkNow("screen_on")
}

/**
 * 정밀 감시 켜기·끄기 (#318): 대상 = 근접 원 안 + 시간대 활성 + 처리 완료 아님
 * 대상이 비면 GPS 만 멈추고 근접 원 소속은 유지 > 시간대가 열리면 주기 점검이 다시 켬
 */
internal fun AlertWatchService.reconcilePrecise(reason: String) {
    val nowMs = System.currentTimeMillis()
    logSettleReleased(settledPlaces.releaseOutsideSchedule(places, nowMs), "schedule_closed")
    val targets = PreciseWatchPolicy.eligibleTargets(places, proximityPlaces, settledPlaces.placeIds, nowMs)

    if (targets.isNotEmpty()) {
        if (!tracker.isRunning) startPreciseTracking(targets, reason)
    } else if (tracker.isRunning) {
        pausePreciseTracking(idleCauseOf(), reason)
    } else if (proximityPlaces.isNotEmpty() && reason != GUARD_TICK_REASON) {
        // 근접 원 안인데 안 켜는 경우 — 안 울린 이유를 남긴다
        DiagnosticLog.write(
            this,
            "precise",
            "precise tracking deferred cause=${idleCauseOf()} trigger=$reason " +
                "proximity=${proximityPlaces.joinToString(",") { it.take(8) }}",
        )
    }
    scheduleTierGuard()
}

/** 근접 원 안인데 대상이 없는 이유: left_proximity · already_alerted · outside_schedule */
internal fun AlertWatchService.idleCauseOf(): String = when {
    proximityPlaces.isEmpty() -> "left_proximity"
    proximityPlaces.all { it in settledPlaces.placeIds } -> "already_alerted"
    else -> "outside_schedule"
}

internal fun AlertWatchService.startPreciseTracking(targets: List<WatchPlace>, reason: String) {
    preciseSession.reset()
    // 첫 위치 전에는 거리를 모름 > 경계 근처 주기로 시작, 첫 위치에서 조정
    tracker.start(PreciseWatchPolicy.NEAR_INTERVAL_MILLISECONDS, ::handlePreciseFix)
    if (!tracker.isRunning) return

    handler.removeCallbacks(preciseTimeoutTask)
    handler.postDelayed(preciseTimeoutTask, PRECISE_TIMEOUT_MS)
    DiagnosticLog.write(
        this,
        "precise",
        "precise tracking started trigger=$reason targets=${targets.joinToString(",") { it.shortId }} " +
            "interval_ms=${tracker.intervalMilliseconds}",
    )
    reconcileMid("precise_started")
}

/**
 * 정밀 위치 1건: 처리 완료 해제 확인 > 판정 생략 여부 > 판정 > 주기 조정
 * 판정 생략은 경계에서 먼 위치만 (안/밖 바뀜·하트비트는 항상 판정)
 */
internal fun AlertWatchService.handlePreciseFix(location: Location) {
    releaseSettledByFix(location, "precise")
    val targets = PreciseWatchPolicy.eligibleTargets(
        places, proximityPlaces, settledPlaces.placeIds, System.currentTimeMillis(),
    )
    val nearestBoundaryMeters = targets.minOfOrNull {
        PreciseWatchPolicy.distanceToBoundary(it, location.latitude, location.longitude)
    }
    val shouldEvaluate = preciseSession.recordFix(
        places, nearestBoundaryMeters, location.latitude, location.longitude,
    )
    if (shouldEvaluate) evaluateFix(location)

    if (targets.isEmpty()) {
        reconcilePrecise("precise_fix")
        return
    }
    val previousIntervalMs = tracker.intervalMilliseconds
    val nextIntervalMs = PreciseWatchPolicy.intervalFor(nearestBoundaryMeters)
    if (tracker.updateInterval(nextIntervalMs)) {
        DiagnosticLog.write(
            this,
            "precise",
            "precise interval changed ${previousIntervalMs}ms -> ${nextIntervalMs}ms " +
                "nearest_boundary=${nearestBoundaryMeters?.toInt()}m acc=${location.accuracy.toInt()}m " +
                preciseSession.summary(),
        )
    }
}

/** GPS 만 멈춤 (근접 원 소속 유지) > 중간 단계 재확인 */
internal fun AlertWatchService.pausePreciseTracking(cause: String, reason: String) {
    handler.removeCallbacks(preciseTimeoutTask)
    tracker.stop()
    DiagnosticLog.write(
        this,
        "precise",
        "precise tracking paused cause=$cause trigger=$reason ${preciseSession.summary()}",
    )
    reconcileMid("precise_paused")
}

/** 완전 종료 (상한·감시 중지·장소 없음): 근접 원 소속까지 비움 */
internal fun AlertWatchService.stopPreciseTracking(reason: String, shouldResumeMid: Boolean = true) {
    val wasRunning = tracker.isRunning
    handler.removeCallbacks(preciseTimeoutTask)
    proximityPlaces.clear()
    tracker.stop()
    if (!wasRunning) return
    DiagnosticLog.write(this, "precise", "precise tracking stopped reason=$reason ${preciseSession.summary()}")
    if (shouldResumeMid) reconcileMid("precise_stopped")
}

/** 알림이 울린 enter·exit 전용 장소 > 정밀 감시 대상에서 제외 */
internal fun AlertWatchService.settleAfterAlert(decision: AlertDecision) {
    val place = places.firstOrNull { it.id == decision.placeId } ?: return
    if (!settledPlaces.settle(place)) return
    DiagnosticLog.write(this, "precise", "place settled after alert place=${place.shortId} direction=${place.direction}")
    reconcilePrecise("alert_settled")
}

internal fun AlertWatchService.releaseSettledByTransition(placeId: String, entered: Boolean) {
    val place = places.firstOrNull { it.id == placeId } ?: return
    if (settledPlaces.releaseByTransition(place, entered)) logSettleReleased(listOf(place), "os_transition")
}

internal fun AlertWatchService.releaseSettledByFix(location: Location, source: String) {
    val released = settledPlaces.releaseByFix(places, location.latitude, location.longitude, location.accuracy)
    logSettleReleased(released, "fix_$source")
}

internal fun AlertWatchService.logSettleReleased(released: List<WatchPlace>, reason: String) {
    for (place in released) {
        DiagnosticLog.write(this, "precise", "place settle released place=${place.shortId} reason=$reason")
    }
}
