part of '../place_form_screen.dart';

// 위치 칸: 지도에서 고르기, 고른 자리 미리보기, 좌표 직접 입력

/// 폼의 위치 칸 (#285 로 화면에서 떼어냈다).
///
/// 값은 들고 있지 않는다. 좌표 칸 컨트롤러와 상태는 폼이 갖고, 이 위젯은
/// 받은 값을 그리고 누름을 돌려줄 뿐이다.
class _PlaceFormLocationSection extends StatelessWidget {
  const _PlaceFormLocationSection({
    required this.titleKey,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    required this.coordinateSummary,
    required this.latitudeController,
    required this.longitudeController,
    required this.onTapOutside,
    required this.onCoordinateChanged,
    required this.onPickOnMap,
  });

  /// 좌표가 없어 저장이 거절되면 폼이 이 제목까지 스크롤한다
  final Key titleKey;

  /// 칸에 보이는 좌표를 숫자로 읽은 값. 둘 중 하나라도 null 이면 위치가 없다
  final double? latitude;
  final double? longitude;
  final double radiusMeters;

  /// 펼치기 제목에 보일 정확한 좌표
  final String coordinateSummary;
  final TextEditingController latitudeController;
  final TextEditingController longitudeController;
  final TapRegionCallback onTapOutside;
  final VoidCallback onCoordinateChanged;

  /// null 이면 지도 선택을 쓸 수 없다 (버튼이 흐려지고 미리보기는 눌리지 않는다)
  final VoidCallback? onPickOnMap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final latitude = this.latitude;
    final longitude = this.longitude;
    final hasCoordinates = latitude != null && longitude != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      // 목록 칸과 같은 너비로 편다 — 떼어내기 전처럼 버튼이 가로로 꽉 찬다
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitleWithTrailingValue(
          l10n.placeFormLocationLabel,
          key: titleKey,
        ),
        OutlinedButton.icon(
          onPressed: onPickOnMap,
          icon: const Icon(Icons.map_outlined),
          label: Text(
            hasCoordinates
                ? l10n.placeFormRepickOnMap
                : l10n.placeFormPickOnMap,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),

        // **고른 자리를 지도로 확인시킨다** (이슈 #155).
        //
        // 좌표 숫자는 "여기가 맞나"에 답하지 않는다. 확인하려면 지도를
        // 다시 열어야 했고, 반경을 바꿔도 그 범위가 어디까지인지
        // 보이지 않았다.
        //
        // **좌표가 없으면 그리지 않는다** — 지도 키 없이 빌드된
        // 경우에도 폼은 동작해야 한다 (알림 화면과 같은 규칙).
        if (latitude != null && longitude != null)
          _LocationPreview(
            latitude: latitude,
            longitude: longitude,
            radiusMeters: radiusMeters,
            onTap: onPickOnMap,
          )
        else
          Text(
            context.keepAllText(l10n.placeFormNoLocation),
            style: context.appTextStyles.caption,
          ),

        // 좌표를 직접 아는 경우와, 지도 키 없이 빌드된 경우의 보조 경로.
        // 기본 경로가 아니므로 접어둔다
        ExpansionTile(
          // 지도 카드가 "어디인가"에 답하므로, 펼치기 제목에는
          // **정확한 값**을 보여준다 — 둘의 역할이 다르다
          title: Text(
            hasCoordinates
                ? l10n.placeFormCoordinates(coordinateSummary)
                : l10n.placeFormCoordinatesManual,
            style: context.appTextStyles.caption,
          ),
          tilePadding: EdgeInsets.zero,
          // 펼칠 때 머티리얼 기본 구분선이 위아래로 생겨 지도 카드 밑에
          // 선이 붙었다 (이슈 #228). 폼의 다른 칸에는 구분선이 없다
          shape: const Border(),
          collapsedShape: const Border(),
          childrenPadding: const EdgeInsets.only(bottom: AppSpacing.xs),
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: latitudeController,
                    decoration: InputDecoration(
                      labelText: l10n.placeFormLatitude,
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    onTapOutside: onTapOutside,
                    onChanged: (_) => onCoordinateChanged(),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: TextField(
                    controller: longitudeController,
                    decoration: InputDecoration(
                      labelText: l10n.placeFormLongitude,
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    onTapOutside: onTapOutside,
                    onChanged: (_) => onCoordinateChanged(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
