import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/diagnostics/diagnostics.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/map/default_map_view.dart';
import '../../../core/map/map_reveal_cover.dart';
import '../../../core/map/map_style_guard.dart';
import '../../../core/map/radius_zoom.dart';
import '../../../core/ui/foundation/alert_direction_appearance.dart';
import '../../../core/ui/foundation/app_color_palette.dart';
import '../../../core/ui/foundation/app_semantic_colors.dart';
import '../../../core/ui/foundation/app_spacing.dart';
import '../../../core/ui/foundation/map_style.dart';
import '../../../core/text/keep_all.dart';
import '../../../core/ui/components/status_bar_icons_following_theme.dart';
import '../../../core/ui/components/coach_mark.dart';
import '../../../core/ui/components/floating_control_button.dart';
import '../../../core/ui/components/locked_content_blur.dart';
import '../../../core/ui/feedback/empty_state_message.dart';
import '../domain/current_location_service.dart';
import '../domain/alert_place.dart';
import 'current_location_message.dart';
import 'place_card.dart';
import 'place_empty_state.dart';
import 'place_list_controller.dart';
import '../../../core/map/marker_hue.dart';
import '../../../core/ui/components/loading_indicator.dart';

// 화면 조각은 파일을 나눴다 (아키텍처 검수 #276 — 한 파일 1000줄 안팎)
import 'routine/place_routine_chip_bar.dart';
import '../../../core/ui/components/app_panel_decoration.dart';
part 'home/home_status_bar.dart';
part 'home/home_status_bubble.dart';
part 'home/home_status_card.dart';
part 'home/home_weak_alert_capsule.dart';
part 'home/home_map_controls.dart';
part 'home/home_place_sheet.dart';
part 'home/home_sheet_drag_area.dart';
part 'home/home_sheet_fit.dart';
part 'home/home_map_camera.dart';
part 'home/home_map_view.dart';

/// 메인 화면 (docs/06-UX.md "메인 화면")
///
/// **상태 바가 이 화면의 존재 이유다.** 지도는 예쁘라고 있는 게 아니라
/// "내가 등록한 게 여기 있고, 지금 감시 중이구나"를 확인시키기 위해 있다.
///
/// 감시 상태·이어폰 상태는 다른 feature 소유라 **값으로 받는다** —
/// 조립은 app 계층이 한다 (docs/02-ARCHITECTURE.md 규칙 1).
class PlaceMapHomeScreen extends ConsumerStatefulWidget {
  const PlaceMapHomeScreen({
    required this.isMonitoring,
    required this.isHeadphoneConnected,
    required this.onAddPlace,
    this.coachMarkRequestId = 0,
    this.onCoachMarksFinished,
    this.isStatusKnown = true,
    this.canAlertReliably = true,
    this.missingReliability = const [],
    this.hasDecisionFailure = false,
    this.shouldOfferProblemReport = false,
    this.onRestartWatching,
    this.onReportProblem,
    this.onEditPlace,
    this.onFixMonitoring,
    this.onFixReliability,
    this.onOpenSettings,
    this.onRefreshStatus,
    this.planBadge,
    this.isPlaceAddLocked = false,
    this.onUnlockPro,
    this.unlockNudgeAlertCount,
    this.onManageRoutines,
    this.onAddRoutine,
    this.routineAddLockedBadge,
    required this.locationService,
    super.key,
  });

  /// OS 지오펜스에 등록된 장소가 있는가
  final bool isMonitoring;

  /// [isMonitoring] 을 실제로 확인했는가 (이슈 #142 QA).
  ///
  /// 확인 전의 false 를 "꺼짐"으로 그리면 멀쩡한데 고장으로 보인다
  final bool isStatusKnown;

  /// 지금 이어폰이 연결되어 있는가 (줄·USB-C·블루투스)
  final bool isHeadphoneConnected;

  final VoidCallback onAddPlace;

  /// 코치마크 요청 번호 — 이전보다 커지면 한 번 보여 준다 (0 이면 없음)
  final int coachMarkRequestId;

  /// 코치마크를 끝까지 봤거나 건너뜀
  final VoidCallback? onCoachMarksFinished;
  final void Function(AlertPlace place)? onEditPlace;

  /// 백그라운드 알림이 놓치기 어려운 형태로 오는가 (이슈 #74).
  ///
  /// 기본값이 true 인 이유는, 모르는 상태에서 경고를 띄우면 정상인
  /// 사용자에게 없는 문제를 보여주기 때문이다.
  final bool canAlertReliably;

  /// 아직 켜지지 않은 신뢰성 권한 이름 (이슈 #115)
  final List<String> missingReliability;

  /// 알림 판정이 연속으로 실패해 알림이 동작하지 않는가 (#429)
  final bool hasDecisionFailure;

  /// 다시 켰는데도 실패가 이어져 "문제 신고"를 함께 보여주는가 (#429)
  final bool shouldOfferProblemReport;

  /// "다시 켜기": 감시를 다시 켜고 결과를 보여준다 (#429)
  final VoidCallback? onRestartWatching;

  /// "문제 신고": 기록을 첨부해 보낸다 (#429)
  final VoidCallback? onReportProblem;

  /// 감시가 꺼져 있을 때 해결 경로로 보낸다 — 권한 화면
  final VoidCallback? onFixMonitoring;

  /// 알림이 약할 때 신뢰성 권한을 다시 권하는 경로 (이슈 #74).
  ///
  /// 온보딩에서 선택 권한을 건너뛴 사용자의 **유일한 재진입 경로** (결정 092).
  final VoidCallback? onFixReliability;

  /// 현재 위치 조회 (이슈 #98) — "내 위치" 버튼이 쓴다.
  /// 테스트에서 갈아끼울 수 있게 주입받는다.
  final CurrentLocationService locationService;

  /// 설정 화면을 연다 (이슈 #98).
  ///
  /// 알림음 크기·진단 기록·알림 미리보기가 전부 여기로 들어갔다.
  /// 상태 바에 아이콘이 셋 늘어서면서 정작 중요한 감시 상태가 묻혔기
  /// 때문이다 — 상태 바는 "지금 감시 중인가"를 보여주는 곳이다.
  final VoidCallback? onOpenSettings;

  /// 앱이 다시 앞으로 왔을 때 상태를 다시 읽는다.
  ///
  /// 사용자가 설정에서 권한을 켜거나 이어폰을 꽂고 돌아오는 흐름이
  /// 실제로 가장 흔하다. 그때 화면이 옛 상태를 들고 있으면 안 된다.
  final VoidCallback? onRefreshStatus;

  /// 상단 오른쪽 등급 칩 (#294) — pro feature 위젯을 app 이 넣는다
  final Widget? planBadge;

  /// 무료 상한에 걸려 장소 추가가 잠겼는가 (#294) — 목록 끝에 흐린 예시 + 열기 버튼
  final bool isPlaceAddLocked;

  /// 잠긴 기능을 눌렀을 때 — 프로 안내
  final VoidCallback? onUnlockPro;

  /// 잠금 안내를 "벌써 N번 울렸어요"로 바꿀 알림 횟수 (#366). null = 기본 문구
  final int? unlockNudgeAlertCount;

  /// 루틴 관리 화면 (#315). 루틴 칩 줄 오른쪽의 관리 버튼
  final VoidCallback? onManageRoutines;

  /// 루틴 칩 줄의 추가 칩 (#394). 프로면 만들기 화면, 무료면 프로 안내
  final VoidCallback? onAddRoutine;

  /// 루틴 만들기가 잠겼을 때 추가 칩에 붙일 표시 (#394). 등급 UI 는 app 계층이 넣음
  final Widget? routineAddLockedBadge;

  @override
  ConsumerState<PlaceMapHomeScreen> createState() => _PlaceMapHomeScreenState();
}

class _PlaceMapHomeScreenState extends ConsumerState<PlaceMapHomeScreen>
    with WidgetsBindingObserver {
  // part 파일의 확장에서 화면을 다시 그릴 때 씀
  void _update(VoidCallback change) => setState(change);

  /// 등록된 장소가 하나도 없을 때의 초기 지도 위치.
  ///
  /// 현재 위치로 시작하는 것이 이상적이지만 권한이 아직 없을 수 있고
  /// 첫 측정까지 시간이 걸린다. 회색 화면을 보여주느니 기기 지역에 맞는
  /// 곳에서 시작하고 "내 위치" 버튼으로 이동하게 둔다 (이슈 #166).
  final DefaultMapView _fallback = currentDefaultMapView();

  static const _sheetMin = 0.14;
  // 0.3 에서 올렸다 (이슈 #191). 하단 배너가 시트가 쓸 높이를 줄여서, 빈 목록의
  // "장소 등록" 버튼 아래쪽이 잘렸다
  static const _sheetInitial = 0.34;
  static const _sheetMax = 0.85;
  // 내용이 짧아도 여기까지는 올라감 (끌어도 반응이 없으면 고장으로 보임)
  static const _sheetMaxFloor = 0.55;

  /// 범위: [_sheetMaxFloor] ~ [_sheetMax]
  final _sheetMaxSize = ValueNotifier<double>(_sheetMax);
  double _sheetFitTarget = _sheetMax;

  GoogleMapController? _map;
  final _sheet = DraggableScrollableController();

  /// 시트가 차지한 화면 비율. FAB 이 시트에 가리지 않게 따라 올라간다
  ///
  /// setState 대신 알림값 — 드래그 프레임마다 지도·시트 전체가 다시 그려지지 않게 버튼만 갱신 (#396)
  final _sheetExtent = ValueNotifier<double>(_sheetInitial);

  /// 상태 물방울이 떠 있는가 — 상단 알약을 누르면 토글 (#306)
  bool _isStatusBubbleOpen = false;

  /// 지도에서 지목된 장소. 시트에서 테두리로 강조된다
  String? _selectedPlaceId;

  /// 카메라 맞추기는 처음 한 번만. 이후에는 사용자의 조작을 존중한다
  bool _didFitCamera = false;

  /// 현재 위치로 시작하는 조회는 화면이 살아 있는 동안 한 번만 (이슈 #218)
  bool _didTryStartAtCurrentLocation = false;

  // 코치마크가 비출 대상 (알약 · 장소 추가 · 장소 목록)
  final _statusPillKey = GlobalKey();
  final _addButtonKey = GlobalKey();
  final _placeSheetKey = GlobalKey();

  /// 이미 보여 준 코치마크 요청 번호
  int _shownCoachMarkRequestId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleCoachMarks();
  }

  @override
  void didUpdateWidget(PlaceMapHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleCoachMarks();
  }

  /// 위에 덮인 화면이 닫히면 미뤄 둔 코치마크를 다시 예약 (#566)
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.of(context)?.isCurrent ?? true) _scheduleCoachMarks();
  }

  /// 새 요청이 있으면 지도와 시트가 자리 잡은 뒤 코치마크를 띄운다
  void _scheduleCoachMarks() {
    final requestId = widget.coachMarkRequestId;
    // 0 = 다 봤음 > 다음 "다시 보기"(1)를 받을 수 있게 비움
    if (requestId == 0) _shownCoachMarkRequestId = 0;
    if (requestId <= _shownCoachMarkRequestId) return;
    _shownCoachMarkRequestId = requestId;
    Future<void>.delayed(const Duration(milliseconds: 900), () async {
      if (!mounted) return;
      // 다른 화면이 덮고 있음 (첫 장소 정하기 등) > 홈으로 돌아온 뒤 다시 (#566)
      if (!(ModalRoute.of(context)?.isCurrent ?? true)) {
        _shownCoachMarkRequestId = 0;
        return;
      }
      await _lowerSheetForCoachMarks();
      if (!mounted) return;
      final l10n = context.l10n;
      final isCompleted = await showCoachMarks(
        context,
        steps: [
          CoachMarkStep(
            targetKey: _statusPillKey,
            title: l10n.coachMarkStatusTitle,
            description: l10n.coachMarkStatusBody,
          ),
          CoachMarkStep(
            targetKey: _addButtonKey,
            title: l10n.coachMarkAddTitle,
            description: l10n.coachMarkAddBody,
          ),
          CoachMarkStep(
            targetKey: _placeSheetKey,
            title: l10n.coachMarkSheetTitle,
            description: l10n.coachMarkSheetBody,
          ),
        ],
      );
      if (isCompleted) {
        widget.onCoachMarksFinished?.call();
      } else {
        // 알림에 접힘 > 알림 뒤 다시 보여 줌
        _shownCoachMarkRequestId = 0;
      }
    });
  }

  /// 올려 둔 시트 > 기본 높이 (추가 버튼이 숨고 말풍선 자리가 없음)
  Future<void> _lowerSheetForCoachMarks() async {
    if (!_sheet.isAttached || _sheet.size <= _sheetInitial) return;
    await _sheet.animateTo(
      _sheetInitial,
      duration: _sheetSnapDuration,
      curve: Curves.easeOutCubic,
    );
    // 버튼이 새 자리에 그려진 뒤 위치를 잼
    await WidgetsBinding.instance.endOfFrame;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sheet.dispose();
    _sheetExtent.dispose();
    _sheetMaxSize.dispose();
    _map?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.onRefreshStatus?.call();
  }

  void _toggleStatusBubble() {
    setState(() => _isStatusBubbleOpen = !_isStatusBubbleOpen);
    Diagnostics.log(
      'home',
      'status bubble ${_isStatusBubbleOpen ? 'opened' : 'closed'} '
          'monitoring=${widget.isMonitoring} '
          'headphones=${widget.isHeadphoneConnected}',
    );
  }

  void _closeStatusBubble() {
    if (_isStatusBubbleOpen) setState(() => _isStatusBubbleOpen = false);
  }

  /// 카드와 같은 색 규칙을 쓴다 (place_card.dart `describeDirection`)
  Color _directionColor(AlertPlace place, AppSemanticColors semantic) =>
      place.direction.colorFrom(semantic);

  double _markerHue(AlertPlace place, AppSemanticColors semantic) =>
      markerHueFor(place.direction, _directionColor(place, semantic));

  @override
  Widget build(BuildContext context) => _buildScreen(context);
}
