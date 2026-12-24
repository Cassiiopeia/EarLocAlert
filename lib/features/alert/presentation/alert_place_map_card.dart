part of 'alert_screen.dart';

/// 도착한 장소의 지도 (이슈 #142)
///
/// **조작할 수 없다.** 확대도 이동도 안 되고 탭도 받지 않는다 — 해제
/// 버튼 옆에 새 터치 타겟을 만들면 급할 때 엉뚱한 것을 누른다.
///
/// lite mode 로 그린다. 살아있는 렌더러가 아니라 정적 비트맵 한 장이라
/// 전력을 거의 쓰지 않는다. 이 화면은 알림이 울리는 동안 켜져 있으므로
/// 그 차이가 그대로 배터리로 간다.
class _PlaceMapCard extends StatelessWidget {
  const _PlaceMapCard({
    required this.session,
    required this.accent,
    required this.markerHue,
    required this.height,
  });

  final AlertSession session;
  final Color accent;
  final double markerHue;

  /// 화면 높이 비례로 정해진 카드 높이
  final double height;

  @override
  Widget build(BuildContext context) {
    final target = LatLng(session.latitude!, session.longitude!);
    final radiusMeters = session.radiusMeters!;

    // 위쪽 여백 — 소리 상태 칩이 카드 윗변에 붙어 한 덩어리처럼 보였다 (#229)
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        0,
      ),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: GoogleMap(
                  // 다크 스타일이 조용히 사라지는 일이 있다 (이슈 #143)
                  onMapCreated: (controller) =>
                      unawaited(ensureMapStyle(controller, 'alert')),
                  initialCameraPosition: CameraPosition(
                    target: target,
                    zoom: zoomForRadius(radiusMeters.toDouble()),
                  ),
                  style: MapStyle.dark,
                  liteModeEnabled: true,
                  markers: {
                    Marker(
                      markerId: const MarkerId('alert_place'),
                      position: target,
                      icon: BitmapDescriptor.defaultMarkerWithHue(markerHue),
                    ),
                  },
                  circles: {
                    Circle(
                      circleId: const CircleId('alert_radius'),
                      center: target,
                      radius: radiusMeters.toDouble(),
                      strokeWidth: 2,
                      strokeColor: accent,
                      fillColor: accent.withValues(alpha: 0.16),
                    ),
                  },
                  zoomGesturesEnabled: false,
                  scrollGesturesEnabled: false,
                  rotateGesturesEnabled: false,
                  tiltGesturesEnabled: false,
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: false,
                  // **내 위치를 그린다** (이슈 #144). 반경 원 안에 내가
                  // 들어와 있는지가 보여야 알림을 납득한다 — 반경 밖인데
                  // 울린 적이 있어(#131) 그 확인 수단이 필요하다.
                  myLocationEnabled: true,
                  // 버튼은 넣지 않는다. 해제 버튼 근처에 터치 타겟을
                  // 만들지 않는다는 원칙은 그대로다
                  myLocationButtonEnabled: false,
                ),
              ),
            ),
            // **오른쪽 아래에 둔다.** 왼쪽 아래는 Google 워터마크
            // 자리라 겹치면 둘 다 안 읽힌다 (지울 수도 없다).
            Positioned(
              right: AppSpacing.xs,
              bottom: AppSpacing.xs,
              child: _RadiusChip(radiusMeters: radiusMeters),
            ),

            // **네이티브 지도 뷰에는 ClipRRect 가 먹지 않는다.**
            // 지도는 Flutter 가 그리는 레이어가 아니라 그 위에 얹힌
            // 별도 표면이라 잘리지 않고 직사각형으로 남는다. 모서리
            // 바깥을 배경색으로 덮어 둥글어 보이게 한다.
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: MapCornerMask(
                    color: context.appColors.background,
                    radius: AppRadius.card,
                    // 다크 지도와 배경이 같은 검정이라 윤곽선이 없으면 각져 보인다 (#229)
                    borderColor: context.appColors.elevated,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 반경 표시 — "이만큼 안에 들어왔다"를 숫자로 확인시킨다
class _RadiusChip extends StatelessWidget {
  const _RadiusChip({required this.radiusMeters});

  final int radiusMeters;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: context.appColors.background.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        context.l10n.alertScreenRadius(radiusMeters),
        style: context.appTextStyles.caption,
      ),
    );
  }
}
