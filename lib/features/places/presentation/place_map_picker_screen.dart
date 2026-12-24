import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/diagnostics/diagnostics.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/map/default_map_view.dart';
import '../../../core/map/map_reveal_cover.dart';
import '../../../core/map/map_style_guard.dart';
import '../../../core/map/radius_zoom.dart';
import '../../../core/ui/foundation/app_color_palette.dart';
import '../../../core/ui/foundation/app_semantic_colors.dart';
import '../../../core/ui/foundation/app_spacing.dart';
import '../../../core/ui/foundation/map_style.dart';
import '../../../core/text/keep_all.dart';
import '../../../core/ui/components/floating_control_button.dart';
import '../domain/current_location_service.dart';
import '../domain/place_search.dart';
import '../domain/place_validator.dart';
import 'current_location_message.dart';
import '../../../core/ui/components/section_title_with_trailing_value.dart';
import '../../../core/ui/components/loading_indicator.dart';
import '../../../core/ui/components/app_panel_decoration.dart';

// 화면 조각은 파일을 나눴다 (#285 — 상태·동작은 이 파일, 화면 배치와 지도 위 오버레이·패널은 picker/)
part 'picker/place_picker_search_overlay.dart';
part 'picker/place_picker_panel.dart';
part 'picker/map_picker_view.dart';

/// 지도에서 고른 결과 — 위치와 반경을 함께 돌려준다.
///
/// 반경 슬라이더를 지도 위에 둔 이유는 "100m 가 어느 정도인지" 숫자로
/// 아는 사람이 없기 때문이다 (docs/06-UX.md). 원을 보면서 정해야 한다.
class MapPickResult {
  const MapPickResult({
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    this.placeName,
  });

  final double latitude;
  final double longitude;
  final int radiusMeters;

  /// 검색 결과를 골랐다면 그 이름 (이슈 #228).
  ///
  /// 폼이 이름 칸이 비어 있을 때만 제안으로 채운다 — 좌표는 핀이 정하지만
  /// "강남역"을 검색해 골랐으면 그 이름을 다시 타자할 이유가 없다.
  /// 고른 뒤 핀을 조금 옮겨도 대개 같은 장소라 그대로 넘긴다.
  final String? placeName;
}

/// 지도 화면에 넘기는 초기값
class MapPickArgs {
  const MapPickArgs({
    this.latitude,
    this.longitude,
    required this.radiusMeters,
  });

  /// null 이면 기본 위치에서 시작한다 (신규 등록)
  final double? latitude;
  final double? longitude;
  final int radiusMeters;
}

/// 지도에서 위치 선택 (docs/06-UX.md "위치 추가 / 편집")
///
/// **중앙 고정 핀 방식이다.** 핀을 끌어다 놓는 대신 지도를 움직여 맞춘다 —
/// 버스에서 한 손으로 조작할 때 이쪽이 정확하고 쉽다. 핀이 손가락에
/// 가리지도 않는다.
class PlaceMapPickerScreen extends StatefulWidget {
  const PlaceMapPickerScreen({
    required this.args,
    this.onPicked,
    this.searchService,
    required this.locationService,
    super.key,
  });

  final MapPickArgs args;

  /// 선택 완료. 라우터가 화면을 닫으며 결과를 돌려준다
  final ValueChanged<MapPickResult>? onPicked;

  /// 장소 검색 (F1.2, issue #72). null 이면 검색창을 그리지 않는다 —
  /// 지도·핀·저장은 검색 없이도 전부 동작해야 한다
  final PlaceSearchService? searchService;

  /// 현재 위치 조회. 홈 화면과 같은 서비스·같은 기본값을 쓴다 (이슈 #152).
  ///
  /// 테스트는 `UnavailableCurrentLocationService` 로 바꿔 끼운다.
  final CurrentLocationService locationService;

  /// 지도 초기 위치 — 좌표가 없을 때 쓴다.
  ///
  /// 사용자의 현재 위치로 시작하는 것이 이상적이지만, 위치 권한이 아직
  /// 없을 수 있고 첫 측정까지 시간이 걸린다. 회색 화면을 보여주느니
  /// 기기 지역에 맞는 곳에서 시작하고 "내 위치" 버튼으로 이동하게 둔다.
  /// 서울시청을 모두에게 보이지 않는다 (이슈 #166).

  @override
  State<PlaceMapPickerScreen> createState() => _PlaceMapPickerScreenState();
}

class _PlaceMapPickerScreenState extends State<PlaceMapPickerScreen> {
  // part 파일의 확장에서 화면을 다시 그릴 때 씀
  void _update(VoidCallback change) => setState(change);

  static const double _pinSize = 40;

  /// `Icons.place_outlined` 의 끝이 아이콘 상자 바닥에서 떨어진 비율 (2/24)
  static const double _pinTipInset = 2 / 24;

  late LatLng _center = _initialCenter;
  late double _radius = widget.args.radiusMeters.toDouble();

  GoogleMapController? _map;

  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  Timer? _debounce;

  /// 마지막으로 보낸 질의. 늦게 도착한 옛 응답이 새 결과를 덮지 못하게 한다
  String _inFlightQuery = '';
  List<PlaceSearchResult> _results = const [];
  bool _searching = false;
  bool _searchUnavailable = false;

  /// 마지막으로 고른 검색 결과의 이름 — 확정 시 폼에 제안으로 넘긴다 (이슈 #228)
  String? _pickedResultName;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    _map?.dispose();
    super.dispose();
  }

  LatLng get _initialCenter {
    final latitude = widget.args.latitude;
    final longitude = widget.args.longitude;
    if (latitude == null || longitude == null) return _fallbackView.target;
    return LatLng(latitude, longitude);
  }

  /// 좌표 없이 들어왔을 때의 시작 화면 — 기기 지역으로 정한다
  final DefaultMapView _fallbackView = currentDefaultMapView();

  /// 시작 확대. 세계 지도(도시를 모를 때)는 반경에 맞추지 않는다 —
  /// 바다 한가운데를 200m 로 확대하면 아무것도 보이지 않는다
  double get _initialZoom {
    final hasCoords =
        widget.args.latitude != null && widget.args.longitude != null;
    if (!hasCoords && _fallbackView.isWorld) return _fallbackView.zoom;
    return _fitZoom(_initialCenter);
  }

  void _onQueryChanged(String query) {
    _debounce?.cancel();
    if (query.trim().length < 2) {
      setState(() {
        _results = const [];
        _searching = false;
      });
      return;
    }
    // 타자마다 요청하지 않는다 — 과금 요청 수가 그대로 늘어난다
    _debounce = Timer(const Duration(milliseconds: 400), () => _search(query));
  }

  Future<void> _search(String query) async {
    final service = widget.searchService;
    if (service == null) return;

    setState(() {
      _searching = true;
      _searchUnavailable = false;
    });
    _inFlightQuery = query;

    try {
      // 결과 이름·주소를 화면 언어로 받는다 (이슈 #223)
      final results = await service.search(
        query,
        languageCode: Localizations.localeOf(context).languageCode,
      );
      if (!mounted || _inFlightQuery != query) return;
      setState(() {
        _results = results;
        _searching = false;
      });
    } on PlaceSearchUnavailable catch (error) {
      Diagnostics.log('picker', 'search unavailable reason=${error.reason}');
      if (!mounted || _inFlightQuery != query) return;
      setState(() {
        _results = const [];
        _searching = false;
        _searchUnavailable = true;
      });
    }
  }

  /// 결과를 고르면 **카메라만 옮긴다.** 좌표 확정은 여전히 핀이다 —
  /// 검색 좌표가 출입구 반대편일 수 있고, 최종 판단은 사용자의 눈이다.
  void _onResultTapped(PlaceSearchResult result) {
    _searchFocus.unfocus();
    final name = result.name.trim();
    setState(() {
      _results = const [];
      // 이름 없는 결과는 제안하지 않는다 — 앞서 고른 이름도 지금 위치와 무관해진다
      _pickedResultName = name.isEmpty ? null : name;
    });
    Diagnostics.log(
      'picker',
      'search result picked name=$name '
          '${result.latitude},${result.longitude}',
    );
    _map?.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(result.latitude, result.longitude),
        _fitZoom(LatLng(result.latitude, result.longitude)),
      ),
    );
  }

  void _dismissKeyboard() {
    if (_searchFocus.hasFocus) _searchFocus.unfocus();
  }

  /// 원 지름이 화면 폭의 70% 가 되는 줌 (이슈 #152 QA)
  double _fitZoom(LatLng at) => zoomToFitRadius(
    radiusMeters: _radius,
    latitude: at.latitude,
    widthDp: MediaQuery.sizeOf(context).width,
  );

  void _onRadiusChanged(double value) => setState(() => _radius = value);

  /// **손을 뗄 때 한 번** 원에 맞게 줌을 옮긴다 (이슈 #152 QA).
  ///
  /// 예전에는 반경을 바꿔도 줌이 그대로라 원이 화면을 넘치거나 점처럼
  /// 작아졌다. 끄는 동안 매번 옮기면 지도가 흔들리고 손으로 맞춘 확대도
  /// 덮어쓰므로, 놓았을 때만 맞춘다. 중심은 그대로다 — 핀이 가리키는
  /// 자리가 저장 좌표다
  void _onRadiusChangeEnd(double value) {
    _map?.animateCamera(CameraUpdate.zoomTo(_fitZoom(_center)));
  }

  /// 현재 위치로 카메라를 옮긴다 (이슈 #152). 못 얻으면 이유에 맞는 안내를
  /// 띄운다 — 예전에는 아무 반응이 없어 버튼이 고장 난 것처럼 보였다 (이슈 #227)
  Future<void> _moveToCurrentLocation() async {
    final here = await fetchCurrentLocationOrShowReason(
      context,
      widget.locationService,
      screenName: 'picker',
    );
    if (here == null) return;
    await _map?.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(here.latitude, here.longitude),
        _fitZoom(LatLng(here.latitude, here.longitude)),
      ),
    );
  }

  /// 좌표 없이 들어온 경우, 권한이 있으면 현재 위치로 옮긴다 (이슈 #152).
  ///
  /// **고정 좌표로 먼저 그린 뒤 옮긴다.** 위치를 기다리며 회색 화면을
  /// 보여주지 않기 위해서다 — 못 얻으면 고정 좌표에 그대로 머문다.
  Future<void> _startAtCurrentLocationIfNeeded() async {
    if (widget.args.latitude != null && widget.args.longitude != null) return;
    final here = (await widget.locationService.current()).location;
    if (here == null || !mounted) {
      Diagnostics.log(
        'picker',
        'current location unavailable, starting at the default coordinates',
      );
      return;
    }
    Diagnostics.log(
      'picker',
      'starting at current location ${here.latitude},${here.longitude}',
    );
    setState(() => _center = LatLng(here.latitude, here.longitude));
    await _map?.moveCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(here.latitude, here.longitude),
        _fitZoom(LatLng(here.latitude, here.longitude)),
      ),
    );
  }

  void _confirm() {
    Diagnostics.log(
      'picker',
      'location confirmed ${_center.latitude},${_center.longitude} '
          'radius=${_radius.round()} suggestedName=${_pickedResultName ?? "none"}',
    );
    widget.onPicked?.call(
      MapPickResult(
        latitude: _center.latitude,
        longitude: _center.longitude,
        radiusMeters: _radius.round(),
        placeName: _pickedResultName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _buildScreen(context);
}
