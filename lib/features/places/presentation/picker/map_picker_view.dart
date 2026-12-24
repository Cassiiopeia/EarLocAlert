part of '../place_map_picker_screen.dart';

extension _MapPickerView on _PlaceMapPickerScreenState {
  Widget _buildScreen(BuildContext context) {
    final semantic = Theme.of(context).extension<AppSemanticColors>()!;

    return Scaffold(
      backgroundColor: context.appColors.background,
      appBar: AppBar(title: Text(context.l10n.placePickerTitle)),
      body: Stack(
        children: [
          MapRevealCover(
            screen: 'picker',
            builder: (attach) => GoogleMap(
              onMapCreated: (controller) {
                _map = controller;
                // 다크 스타일이 조용히 사라지는 일이 있다 (이슈 #143)
                unawaited(
                  ensureMapStyle(
                    controller,
                    'picker',
                    style: MapStyle.jsonForBrightness(
                      Theme.of(context).brightness,
                    ),
                  ),
                );
                // 다크 타일이 그려질 때까지 밝은 바탕을 가린다 (이슈 #143)
                attach(controller);
                unawaited(_startAtCurrentLocationIfNeeded());
              },
              initialCameraPosition: CameraPosition(
                target: _initialCenter,
                zoom: _initialZoom,
              ),
              style: MapStyle.jsonForBrightness(Theme.of(context).brightness),
              // 원의 중심이 카메라 중심이라, 화면에서는 핀 자리에 고정되어
              // 보이고 반경만 커졌다 작아진다
              circles: {
                Circle(
                  circleId: const CircleId('picking'),
                  center: _center,
                  radius: _radius,
                  strokeWidth: 2,
                  strokeColor: semantic.alertEnter,
                  fillColor: semantic.alertEnter.withValues(alpha: 0.12),
                ),
              },
              onCameraMove: (position) =>
                  _update(() => _center = position.target),
              // 지도를 만지면 검색 키보드를 내린다 (이슈 #228) — 키보드가
              // 지도 아래쪽 절반과 확정 버튼을 덮은 채로 남아 있었다
              onTap: (_) => _dismissKeyboard(),
              onCameraMoveStarted: _dismissKeyboard,
              myLocationEnabled: true,
              // **SDK 기본 버튼을 끈다** (이슈 #152). 홈 화면과 같은 판단이다
              // (#98) — 그 버튼은 우상단 고정이라 검색창과 부딪힌다.
              //
              // 예전에는 부딪힘을 `padding` 으로 피했는데, **`GoogleMap.padding`
              // 은 카메라 중심을 옮긴다.** 위 80 을 주면 저장될 좌표가 화면에서
              // 40px 아래로 내려가는데 중앙 고정 핀은 그걸 모른 채 Stack
              // 중앙에 남아, 사용자가 찍은 곳과 저장되는 곳이 갈라졌다.
              myLocationButtonEnabled: false,
              // 기본 확대 버튼은 다크 테마에 맞지 않고, 핀치로 충분하다
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
              // **padding 을 주지 않는다.** SDK 컨트롤을 전부 껐으므로 피할
              // 대상이 없고, padding 은 카메라 중심을 옮겨 중앙 고정 핀과
              // 어긋나게 만든다 (위 주석 참조, 이슈 #152).
              //
              // 앞으로 padding 이 필요해지면 **핀도 같은 값만큼 함께** 옮겨야
              // 한다. `design_system_test.dart` 가 이 조합을 막는다.
            ),
          ),

          // 중앙 고정 핀. 지도 조작을 가로막지 않아야 한다.
          //
          // **이 핀이 가리키는 곳이 곧 저장되는 좌표다.** 지도에 padding 이
          // 없으므로 Stack 중앙 = 카메라 중심이고, 둘이 같아야만 사용자가
          // 찍은 자리가 그대로 저장된다 (이슈 #152).
          IgnorePointer(
            child: Center(
              child: Padding(
                // 핀 끝이 정중앙을 가리키도록 올린다.
                //
                // 아이콘 높이(40)만큼 올리면 **상자 바닥**이 중앙에 오는데,
                // `place_outlined` 글리프는 24 격자에서 끝이 y=22 라 상자
                // 바닥보다 2/24 위에 있다. 그만큼 핀이 떠서 실기기에서 저장
                // 좌표보다 10px(4dp) 위를 가리켰다 (이슈 #152 QA).
                // Center 가 패딩까지 포함해 가운데 두므로 차이의 두 배를 뺀다
                padding: const EdgeInsets.only(
                  bottom:
                      _PlaceMapPickerScreenState._pinSize -
                      2 *
                          (_PlaceMapPickerScreenState._pinSize *
                              _PlaceMapPickerScreenState._pinTipInset),
                ),
                child: Icon(
                  Icons.place_outlined,
                  size: _PlaceMapPickerScreenState._pinSize,
                  color: semantic.alertEnter,
                ),
              ),
            ),
          ),

          // 내 위치 버튼과 하단 패널을 **한 덩어리로 쌓는다.**
          //
          // 처음엔 `Positioned(bottom: 고정값)` 으로 띄웠다가 패널 뒤로 숨었다.
          // 패널 높이를 숫자로 추정하는 방식은 문구가 한 줄만 늘어도 틀린다 —
          // 쌓아 두면 애초에 가려질 수가 없다.
          Align(
            alignment: Alignment.bottomCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // **오른쪽 배치** — 홈과 같은 자리 (docs/06-UX.md).
                // 떠 있는 버튼은 엄지가 닿는 오른쪽에 모은다.
                // 홈과 같은 원형 버튼 — 크기·모양·탭 범위가 한 규격이다
                // (디자인 리뷰 #155). 넓게 눌리는 만큼 바깥 여백에서 뺐다
                Padding(
                  padding: const EdgeInsets.only(
                    right: AppSpacing.sm - AppSpacing.xs,
                    bottom: AppSpacing.sm - AppSpacing.xs,
                  ),
                  child: FloatingControlButton(
                    icon: Icons.my_location_outlined,
                    onPressed: _moveToCurrentLocation,
                    semanticLabel: context.l10n.placeMyLocation,
                  ),
                ),
                _PickerPanel(
                  radius: _radius,
                  onRadiusChanged: _onRadiusChanged,
                  onRadiusChangeEnd: _onRadiusChangeEnd,
                  onConfirm: _confirm,
                ),
              ],
            ),
          ),

          // 검색은 지도 위에 얹는다 — 핀·반경 조작을 가리지 않게 상단에만
          if (widget.searchService != null)
            _SearchOverlay(
              controller: _searchController,
              focusNode: _searchFocus,
              results: _results,
              searching: _searching,
              unavailable: _searchUnavailable,
              onChanged: _onQueryChanged,
              onResultTapped: _onResultTapped,
            ),
        ],
      ),
    );
  }
}
