package kr.suhsaechan.ear_loc_alert

/** 장소별 OS 전이 순번: 위치 확인 대기 중 새 전이가 왔는지 구분 (#516) */
class TransitionSequence {
    private val latestByPlaceId = mutableMapOf<String, Int>()

    /** 새 전이 기록 > 장소별 순번 */
    fun advance(placeIds: List<String>): Map<String, Int> =
        placeIds.associateWith { placeId ->
            ((latestByPlaceId[placeId] ?: 0) + 1).also { latestByPlaceId[placeId] = it }
        }

    fun isLatest(placeId: String, sequence: Int?): Boolean = latestByPlaceId[placeId] == sequence
}
