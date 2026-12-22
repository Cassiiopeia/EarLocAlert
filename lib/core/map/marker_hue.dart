import 'package:flutter/painting.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../domain/alert_direction.dart';

/// 방향별 기본 마커 색 (hue): 출발은 주황, 그 외는 원과 같은 색 (강조 색 #329)
///
/// 기본 마커는 hue 만 지정 가능. **알림 화면과 지도 홈이 같은 규칙**
double markerHueFor(AlertDirection direction, Color circleColor) =>
    direction == AlertDirection.exit
    ? BitmapDescriptor.hueOrange
    : HSVColor.fromColor(circleColor).hue;
