part of '../place_map_home_screen.dart';

extension _HomeMapCamera on _PlaceMapHomeScreenState {
  /// 장소가 없을 때 지도를 내 위치에서 시작한다 (이슈 #218).
  ///
  /// 기본 위치(한국은 서울시청)는 위치를 모를 때의 자리표시일 뿐이다. 권한이 있으면
  /// 사용자가 "내 위치" 버튼을 찾아 누르기 전에 지도가 내 주변을 보여줘야 한다.
  /// 실패해도 안내하지 않는다 — 사용자가 요청한 동작이 아니다. 사유는 채널이 남긴다.
  Future<void> _startAtCurrentLocation() async {
    if (_didTryStartAtCurrentLocation) return;
    _didTryStartAtCurrentLocation = true;

    final location = (await widget.locationService.current()).location;
    if (!mounted || location == null) return;

    // 조회하는 사이 장소가 불러와졌거나 사용자가 이미 지도를 맞췄으면 그쪽이 우선이다
    final hasPlaces =
        (ref.read(placeListProvider).valueOrNull ?? const <AlertPlace>[])
            .isNotEmpty;
    if (!shouldStartAtCurrentLocation(
      hasPlaces: hasPlaces,
      didFitCamera: _didFitCamera,
    )) {
      return;
    }

    Diagnostics.log('location', 'home started at current location');
    await _map?.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(location.latitude, location.longitude),
        15,
      ),
    );
  }

  /// 현재 위치로 지도를 옮긴다 (이슈 #98).
  ///
  /// 실패하면 **이유를 알려준다.** 아무 일도 일어나지 않으면 사용자는
  /// 버튼이 고장 났다고 생각하고 계속 누른다.
  Future<void> _moveToCurrentLocation() async {
    // 이미 그 위치라 지도가 움직이지 않아도 눌렸다는 걸 알려준다 (이슈 #218)
    unawaited(HapticFeedback.selectionClick());
    final location = await fetchCurrentLocationOrShowReason(
      context,
      widget.locationService,
      screenName: 'home',
    );
    if (location == null) return;

    await _map?.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(location.latitude, location.longitude),
        16,
      ),
    );
  }

  Set<Marker> _markers(List<AlertPlace> places, AppSemanticColors semantic) {
    return {
      for (final place in places)
        Marker(
          markerId: MarkerId(place.id),
          position: LatLng(place.latitude, place.longitude),
          // 비활성 장소는 흐리게 — 지도에서 지워버리면 "왜 안 보이지"가 된다
          alpha: place.enabled ? 1 : 0.45,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            _markerHue(place, semantic),
          ),
          // **정보 말풍선을 띄우지 않는다** (이슈 #228). SDK 말풍선은 흰 바탕
          // 고정이라 다크 지도 위에서 혼자 튀었다. 마커를 누르면 시트의 카드가
          // 강조되고 원이 굵어져 같은 정보(이름·방향·반경)를 이미 보여준다
          onTap: () => _onMarkerTapped(place),
        ),
    };
  }

  Set<Circle> _circles(List<AlertPlace> places, AppSemanticColors semantic) {
    return {
      for (final place in places)
        Circle(
          circleId: CircleId(place.id),
          center: LatLng(place.latitude, place.longitude),
          radius: place.radiusMeters.toDouble(),
          strokeWidth: _selectedPlaceId == place.id ? 3 : 2,
          strokeColor: _directionColor(
            place,
            semantic,
          ).withValues(alpha: place.enabled ? 1 : 0.4),
          fillColor: _directionColor(
            place,
            semantic,
          ).withValues(alpha: place.enabled ? 0.12 : 0.05),
        ),
    };
  }

  /// 마커를 누르면 그 장소를 지목하고 시트를 연다.
  ///
  /// 편집으로 바로 보내지 않는 이유는, 마커를 누르는 동작이 대개
  /// "이게 뭐지"를 확인하려는 것이지 고치려는 게 아니기 때문이다.
  void _onMarkerTapped(AlertPlace place) {
    _select(place.id);
    _map?.animateCamera(
      CameraUpdate.newLatLng(LatLng(place.latitude, place.longitude)),
    );
    if (_sheet.isAttached &&
        _sheet.size < _PlaceMapHomeScreenState._sheetInitial) {
      _sheet.animateTo(
        _PlaceMapHomeScreenState._sheetInitial,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  void _select(String? placeId) {
    if (_selectedPlaceId == placeId) return;
    _update(() => _selectedPlaceId = placeId);
  }

  /// 등록된 장소가 모두 한 화면에 들어오게 맞춘다.
  ///
  /// 첫 장소가 화면 밖에 있으면 "등록이 안 됐나" 싶어진다.
  Future<void> _fitCamera(List<AlertPlace> places) async {
    final map = _map;
    if (map == null || places.isEmpty || _didFitCamera) return;
    _didFitCamera = true;

    if (places.length == 1) {
      final place = places.first;
      await map.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(place.latitude, place.longitude),
          // 홈은 "어디쯤인지"를 보여주는 화면이라 한 단계 넓게 잡는다
          zoomForRadiusWider(place.radiusMeters.toDouble()),
        ),
      );
      return;
    }

    var minLat = places.first.latitude;
    var maxLat = places.first.latitude;
    var minLng = places.first.longitude;
    var maxLng = places.first.longitude;
    for (final place in places) {
      minLat = math.min(minLat, place.latitude);
      maxLat = math.max(maxLat, place.latitude);
      minLng = math.min(minLng, place.longitude);
      maxLng = math.max(maxLng, place.longitude);
    }

    try {
      await map.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(minLat, minLng),
            northeast: LatLng(maxLat, maxLng),
          ),
          AppSpacing.lg,
        ),
      );
    } on Object catch (error) {
      // 지도 크기가 아직 확정되지 않으면 실패한다. 기본 위치로 둔다
      Diagnostics.log('map', 'fit places camera failed error=$error');
    }
  }
}
