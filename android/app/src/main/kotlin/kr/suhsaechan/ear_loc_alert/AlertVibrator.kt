package kr.suhsaechan.ear_loc_alert

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

/** 알림 진동: 판정 세기·파형으로 해제까지 반복, 중단 */
internal class AlertVibrator(private val context: Context) {

    private val vibrator: Vibrator by lazy {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vibratorManager =
                context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            vibratorManager.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
    }

    /**
     * 반복 진동을 시작한다.
     *
     * 세기는 Dart 가 판정 결과에 실어 보낸 값을 쓴다 (이슈 #103).
     * 값이 없거나 기기가 진폭 제어를 지원하지 않으면 **길이만** 반영한다 —
     * 진폭 제어가 없는 기기가 아직 많고, 그런 기기에서 세기 설정이 아무
     * 효과도 없으면 사용자는 설정이 고장 났다고 판단한다.
     */
    fun start(decision: AlertDecision) {
        // 진동 패턴이 실려 왔으면 그 파형으로 (#311), 아니면 기존 단일 진동
        if (startPattern(decision)) return
        try {
            val pulse = decision.vibrationPulseMs.takeIf { it > 0 }?.toLong()
                ?: VIBRATION_PATTERN[1]
            val pattern = longArrayOf(VIBRATION_PATTERN[0], pulse)

            val canControlAmplitude =
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                    vibrator.hasAmplitudeControl() &&
                    decision.vibrationAmplitude > 0

            // repeat = 0 — 취소할 때까지 패턴을 처음부터 반복한다.
            // 한 번만 울리고 마는 것이 이슈 #74 의 증상이었다.
            val effect = if (canControlAmplitude) {
                // 대기 구간은 진폭 0 이어야 한다 — 패턴과 길이가 같아야 하고,
                // 첫 칸에 세기를 주면 쉬는 동안에도 떨린다
                val amplitudes = intArrayOf(0, decision.vibrationAmplitude)
                VibrationEffect.createWaveform(pattern, amplitudes, 0)
            } else {
                VibrationEffect.createWaveform(pattern, 0)
            }
            vibrator.vibrate(effect)
        } catch (error: Exception) {
            // 진동을 못 걸어도 알림과 화면 승격은 계속된다
            DiagnosticLog.write(context, "alert", "vibration start failed $error")
        }
    }

    /**
     * 진동 패턴 파형 반복 (#311): 파형이 없거나 깨졌으면 false (기본 진동으로 진행)
     * 진폭 제어 없는 기기는 길이만 반영
     */
    private fun startPattern(decision: AlertDecision): Boolean {
        val timings = decision.vibrationTimings
        if (timings.size < 2) return false
        if (timings.size != decision.vibrationAmplitudes.size) {
            DiagnosticLog.write(
                context,
                "alert",
                "vibration pattern ignored reason=length_mismatch " +
                    "timings=${timings.size} amplitudes=${decision.vibrationAmplitudes.size}",
            )
            return false
        }
        return try {
            val canControlAmplitude =
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                    vibrator.hasAmplitudeControl()
            // repeat = 0 — 해제할 때까지 파형 처음부터 반복 (#74)
            val effect = if (canControlAmplitude) {
                VibrationEffect.createWaveform(timings, decision.vibrationAmplitudes, 0)
            } else {
                VibrationEffect.createWaveform(timings, 0)
            }
            vibrator.vibrate(effect)
            DiagnosticLog.write(
                context,
                "alert",
                "vibration pattern started segments=${timings.size} amplitude=$canControlAmplitude",
            )
            true
        } catch (error: Exception) {
            // 패턴을 못 걸면 기본 진동으로 진행 (진동 자체는 포기하지 않음)
            DiagnosticLog.write(context, "alert", "vibration pattern failed fallback=standard $error")
            false
        }
    }

    fun stop() {
        try {
            vibrator.cancel()
        } catch (error: Exception) {
            // 중단 실패를 삼킨다 — 해제는 언제나 완료되어야 한다 (기록만 남김)
            DiagnosticLog.write(context, "alert", "vibration stop failed $error")
        }
    }

    private companion object {
        /** 대기 0.4초 · 진동 0.8초 반복 — 주머니 속에서도 놓치기 어렵게 */
        private val VIBRATION_PATTERN = longArrayOf(400, 800)
    }
}
