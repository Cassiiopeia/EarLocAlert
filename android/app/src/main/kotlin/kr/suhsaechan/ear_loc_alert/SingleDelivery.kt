package kr.suhsaechan.ear_loc_alert

/** 결과를 처음 한 번만 전달, 늦게 온 것은 무시 (메인 스레드 전용) */
class SingleDelivery<T>(private val onResult: (T) -> Unit) {
    var isDelivered = false
        private set

    fun deliver(value: T) {
        if (isDelivered) return
        isDelivered = true
        onResult(value)
    }
}
