part of '../place_map_home_screen.dart';

// 장소 시트 최대 단계: 목록 내용 높이까지만

/// 이보다 작은 차이는 무시 (화면 높이 비율, 다시 그리기 반복 방지)
const double _sheetFitTolerance = 0.002;

extension _HomeSheetFit on _PlaceMapHomeScreenState {
  /// 레이아웃 중에 불림 > 다음 프레임에 반영
  void _fitSheetMaxSize(double content, double viewport) {
    if (!_sheet.isAttached) return;
    // 머리(손잡이·칩 줄) 높이 = 시트 높이 - 목록 보이는 높이
    final fitted = _sheet
        .pixelsToSize(_sheet.pixels - viewport + content)
        .clamp(
          _PlaceMapHomeScreenState._sheetMaxFloor,
          _PlaceMapHomeScreenState._sheetMax,
        );
    // 지금 값이 아니라 마지막 요청 값과 비교 (반영 전에 온 두 번째 측정이 버려지지 않게)
    if ((fitted - _sheetFitTarget).abs() < _sheetFitTolerance) return;
    _sheetFitTarget = fitted;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // 그 사이 새 측정이 있으면 그쪽에 맡김
      if (!mounted || !_sheet.isAttached || fitted != _sheetFitTarget) return;
      // 지금 높이가 새 최대보다 크면 먼저 부드럽게 내림 (바로 줄이면 튐)
      if (_sheet.size > fitted + _sheetFitTolerance) {
        await _sheet.animateTo(
          fitted,
          duration: _sheetSnapDuration,
          curve: Curves.easeOutCubic,
        );
      }
      if (mounted && fitted == _sheetFitTarget) _sheetMaxSize.value = fitted;
    });
  }
}
