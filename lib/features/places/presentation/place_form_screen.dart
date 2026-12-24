import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/ui/foundation/app_row_icons.dart';
import '../../../core/domain/alert_direction.dart';
import '../../../core/domain/alert_schedule.dart';
import '../../../core/domain/alert_sound.dart';
import '../../../core/diagnostics/diagnostics.dart';
import '../../../core/map/map_corner_mask.dart';
import '../../../core/map/map_reveal_cover.dart';
import '../../../core/map/map_style_guard.dart';
import '../../../core/map/radius_zoom.dart';
import '../../../core/ui/foundation/alert_direction_appearance.dart';
import '../../../core/ui/foundation/app_color_palette.dart';
import '../../../core/ui/foundation/app_semantic_colors.dart';
import '../../../core/ui/foundation/map_style.dart';
import '../../../core/ui/foundation/app_spacing.dart';
import '../../../core/domain/sound_preset_label.dart';
import '../../../core/domain/vibration_pattern.dart';
import '../../../core/domain/vibration_pattern_label.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/text/keep_all.dart';
import '../domain/alert_place.dart';
import '../domain/place_draft.dart';
import '../domain/place_validator.dart';
import 'alert_schedule_editor.dart';
import 'place_card.dart' show showPlaceDeletedSnack;
import 'place_list_controller.dart';
import 'place_empty_state.dart' show placeErrorMessage;
import 'place_map_picker_screen.dart';
import '../../../core/ui/components/section_title_with_trailing_value.dart';
import '../../../core/ui/feedback/app_feedback.dart';
import '../../../core/ui/components/icon_label_segmented_control.dart';
import '../../../core/ui/components/grouped_list_row.dart';
import '../../../core/ui/components/grouped_list_section.dart';

// 화면 조각은 파일을 나눴다 (아키텍처 검수 #276 — 한 파일 1000줄 안팎)
part 'form/place_form_location_preview.dart';
part 'form/place_form_location_section.dart';
part 'form/place_form_alert_sections.dart';
part 'form/place_form_actions.dart';
part 'form/place_form_scaffold.dart';
part 'form/place_form_submit.dart';

/// 장소 등록/편집 폼 (docs/06-UX.md)
///
/// 위치는 **지도에서 고르는 것이 기본**이다. 좌표 직접 입력은 접어둔
/// 보조 수단으로 남긴다 — 지도 API 키가 없는 빌드에서도 장소를 등록할 수
/// 있어야 하고, 좌표를 정확히 아는 경우가 드물게 있다.
class PlaceFormScreen extends ConsumerStatefulWidget {
  const PlaceFormScreen({
    this.existing,
    this.onSaved,
    this.onPlaceLimitReached,
    this.onDeleted,
    this.onPickOnMap,
    this.onPickSound,
    this.onDescribeSound,
    this.onPickVibrationPattern,
    this.isRingsOnceUnlocked = true,
    this.onUnlockRingsOnce,
    super.key,
  });

  /// null 이면 신규 등록
  final AlertPlace? existing;
  final VoidCallback? onSaved;

  /// 등록 상한에 걸려 저장이 거절됐을 때 (#294). 무료면 결제 안내, 프로면 기기 한도 안내를 라우터가 정한다
  /// true = 그 자리에서 프로가 됨 > 저장 재시도 (#366)
  final Future<bool> Function()? onPlaceLimitReached;

  /// 삭제가 끝났을 때 (이슈 #205). 화면 전환은 라우터가 한다 — `onSaved` 와
  /// 같은 방식이다.
  final VoidCallback? onDeleted;

  /// 지도 화면을 열고 선택 결과를 돌려준다.
  ///
  /// 화면 전환은 라우터가 한다 — 폼이 `Navigator` 를 직접 부르지 않는다
  /// (docs/02-ARCHITECTURE.md).
  final Future<MapPickResult?> Function(MapPickArgs args)? onPickOnMap;

  /// 알림음 선택 시트를 열고 고른 값을 돌려준다 (이슈 #121).
  ///
  /// 콜백인 이유는 `places` 가 `sounds` 를 import 할 수 없기 때문이다
  /// (규칙 1). 배선은 라우터가 한다 — `onPickOnMap` 과 같은 방식이다.
  final Future<AlertSound?> Function(AlertSound current)? onPickSound;

  /// 알림음의 표시 이름을 얻는다 (이슈 #121).
  ///
  /// **프리셋은 폼이 직접 알지만 사용자 음원의 파일명은 모른다** —
  /// 그 이름은 `sounds` 의 저장소에 있고, `places` 는 그것을 볼 수 없다.
  /// 없으면 "내 음원" 으로 표시한다.
  final Future<String> Function(AlertSound sound)? onDescribeSound;

  /// 진동 패턴 시트를 열고 결과를 돌려줌 (#311). null = 취소, pattern null = 기본 따르기.
  /// alert feature 시트라 라우터가 배선
  final Future<({VibrationPattern? pattern})?> Function(
    VibrationPattern? current,
  )?
  onPickVibrationPattern;

  /// "한 번만" 을 고를 수 있는가 (#328). 잠겨 있으면 [onUnlockRingsOnce] 로 프로 안내
  final bool isRingsOnceUnlocked;
  final VoidCallback? onUnlockRingsOnce;

  @override
  ConsumerState<PlaceFormScreen> createState() => _PlaceFormScreenState();
}

class _PlaceFormScreenState extends ConsumerState<PlaceFormScreen> {
  // part 파일의 확장에서 화면을 다시 그릴 때 씀
  void _update(VoidCallback change) => setState(change);

  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  // 좌표 칸은 소수 6자리로 보여준다 (이슈 #228). 지도에서 고른 값이
  // `37.49789989126091` 처럼 그대로 들어가 칸을 넘쳤다. 6자리면 약 10cm 라
  // 지오펜스 판정에 차이가 없다
  late final _latitude = TextEditingController(
    text: _formatCoordinate(widget.existing?.latitude),
  );
  late final _longitude = TextEditingController(
    text: _formatCoordinate(widget.existing?.longitude),
  );

  /// 칸에 줄여 보여준 좌표의 원래 값.
  ///
  /// **사용자가 칸을 고치지 않았으면 원래 정밀도로 저장한다** — 줄인 값을
  /// 저장하면 편집 화면을 열기만 해도 좌표가 바뀐 것으로 잡혀 "저장하지 않고
  /// 나갈까요?" 가 떴다.
  late double? _preciseLatitude = widget.existing?.latitude;
  late double? _preciseLongitude = widget.existing?.longitude;

  /// 이름 칸 포커스 — 저장이 거절되면 그 칸으로 올라가 키보드를 띄운다 (이슈 #228)
  final _nameFocus = FocusNode();

  /// 폼 스크롤 — 거절된 칸까지 되돌아갈 때 쓴다
  final _scroll = ScrollController();

  /// 위치 칸 — 좌표가 없어 거절되면 여기로 스크롤한다
  final _locationKey = GlobalKey();

  /// 이름 칸 아래에 붙는 오류. 토스트만으로는 어느 칸이 문제인지 몰랐다
  String? _nameError;

  late double _radius =
      (widget.existing?.radiusMeters ?? PlaceDraft.defaultRadiusMeters)
          .toDouble();
  late AlertDirection _direction =
      widget.existing?.direction ?? PlaceDraft.defaultDirection;
  late bool _soundEnabled =
      widget.existing?.soundEnabled ?? PlaceDraft.defaultSoundEnabled;
  late AlertSound _sound = widget.existing?.sound ?? AlertSound.fallback;

  /// null 이면 기본 패턴 설정 따름 (#311)
  late VibrationPattern? _vibrationPattern = widget.existing?.vibrationPattern;

  late bool _ringsOnce = widget.existing?.ringsOnce ?? false;

  /// 조회로 얻은 알림음 이름. null 이면 잠정값을 쓴다.
  ///
  /// 잠정값은 번역이 필요해 `BuildContext` 가 있어야 만들 수 있다 —
  /// initState 에서는 못 만들므로 build 에서 채운다.
  String? _soundLabel;

  /// 빈 목록이면 항상 알림 (이슈 #81)
  late List<AlertSchedule> _schedules =
      widget.existing?.schedules ?? const <AlertSchedule>[];

  bool _saving = false;

  /// 저장 버튼으로 나가는 중인가 (이슈 #112).
  ///
  /// 저장이 끝나면 폼과 저장된 값이 같아지지만, 그 판정을 기다리지 않고
  /// 곧바로 화면이 닫히므로 이 깃발로 확인 창을 건너뛴다.
  bool _leavingAfterSave = false;

  @override
  void initState() {
    super.initState();
    // **입력이 바뀌면 다시 그린다** (이슈 #112).
    //
    // `PopScope.canPop` 은 빌드 시점에 평가되므로, 텍스트를 고쳐도
    // 리빌드되지 않으면 "바꾼 것 없음"으로 남아 확인 없이 나가버린다.
    // 필드마다 `onChanged` 를 다는 대신 컨트롤러를 한 곳에서 듣는다 —
    // 필드를 추가할 때 빠뜨릴 여지를 없앤다.
    for (final controller in [_name, _latitude, _longitude]) {
      controller.addListener(_onFieldChanged);
    }
    _refreshSoundLabel();
  }

  /// 프리셋은 여기서 바로 알 수 있다. 사용자 음원은 이름을 모르므로
  /// 조회 콜백이 채워줄 때까지 이 값이 쓰인다.
  static String _fallbackLabel(AppLocalizations l10n, AlertSound sound) =>
      switch (sound) {
        PresetSound(:final preset) => preset.localizedLabel(l10n),
        CustomSoundRef() => l10n.placeFormCustomSound,
      };

  Future<void> _refreshSoundLabel() async {
    final describe = widget.onDescribeSound;
    if (describe == null) return;
    try {
      final label = await describe(_sound);
      if (mounted) setState(() => _soundLabel = label);
    } on Object catch (error) {
      // 이름을 못 읽어도 잠정값이 남는다 — 화면이 비지 않는다
      Diagnostics.log('sound', 'label read failed error=$error');
    }
  }

  /// 진동 패턴 고르기 (#311): 취소면 그대로
  Future<void> _pickVibrationPattern() async {
    final pick = widget.onPickVibrationPattern;
    if (pick == null) return;
    final choice = await pick(_vibrationPattern);
    if (choice == null || !mounted) return;
    setState(() => _vibrationPattern = choice.pattern);
  }

  /// 알림 횟수 고르기 (#328): 잠긴 상태의 "한 번만" 은 프로 안내. 이미 고른 값은 유지
  void _selectRingsOnce(bool ringsOnce) {
    if (ringsOnce && !_ringsOnce && !widget.isRingsOnceUnlocked) {
      widget.onUnlockRingsOnce?.call();
      return;
    }
    setState(() => _ringsOnce = ringsOnce);
  }

  Future<void> _pickSound() async {
    final pick = widget.onPickSound;
    if (pick == null) return;
    final picked = await pick(_sound);
    if (picked == null || !mounted) return;
    setState(() {
      _sound = picked;
      // 조회가 끝나기 전에도 무언가 보여야 한다 — 잠정값으로 되돌린다
      _soundLabel = null;
    });
    await _refreshSoundLabel();
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final controller in [_name, _latitude, _longitude]) {
      controller.removeListener(_onFieldChanged);
    }
    _name.dispose();
    _nameFocus.dispose();
    _scroll.dispose();
    _latitude.dispose();
    _longitude.dispose();
    super.dispose();
  }

  /// 저장하지 않은 변경이 있는가 (이슈 #112) — 판정은 [PlaceDraft]
  bool get _hasUnsavedChanges => PlaceDraft(
    name: _name.text,
    latitude: _latitudeValue,
    longitude: _longitudeValue,
    hasCoordinateInput:
        _latitude.text.trim().isNotEmpty || _longitude.text.trim().isNotEmpty,
    radiusMeters: _radius.round(),
    direction: _direction,
    soundEnabled: _soundEnabled,
    sound: _sound,
    schedules: _schedules,
    vibrationPattern: _vibrationPattern,
    ringsOnce: _ringsOnce,
  ).hasUnsavedChangesFrom(widget.existing);

  /// 나가도 되는지 묻는다 (이슈 #112).
  ///
  /// **기본 선택은 "계속 편집"이다.** 실수로 나가려던 사용자가 다시
  /// 실수로 버리는 것을 막는다.
  Future<bool> _confirmDiscard() async {
    return showConfirmDialog(
      context,
      title: context.l10n.placeFormLeaveTitle,
      body: context.l10n.placeFormLeaveBody,
      cancelLabel: context.l10n.placeFormKeepEditing,
      confirmLabel: context.l10n.placeFormLeave,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.existing == null;

    return PopScope(
      // 바꾼 것이 없으면 그냥 나간다 — 안 바꿨는데 묻는 것은 방해다
      canPop: !_hasUnsavedChanges || _leavingAfterSave,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        // 다이얼로그를 열기 전에 Navigator 를 잡아둔다 — 확인을 기다리는
        // 사이 이 위젯이 사라질 수 있고, 그때 context 를 쓰면 안 된다
        final navigator = Navigator.of(context);
        if (!await _confirmDiscard()) return;
        if (!mounted) return;
        navigator.pop();
      },
      child: _buildPlaceFormScaffold(isNew),
    );
  }

  /// 칸에 보이는 좌표를 숫자로 읽는다. 줄여 보여준 값 그대로면 원래 값을 쓴다
  double? get _latitudeValue => _readCoordinate(_latitude, _preciseLatitude);
  double? get _longitudeValue => _readCoordinate(_longitude, _preciseLongitude);

  static double? _readCoordinate(
    TextEditingController controller,
    double? precise,
  ) {
    final text = controller.text.trim();
    if (precise != null && text == _formatCoordinate(precise)) return precise;
    return double.tryParse(text);
  }

  /// 칸에 넣을 좌표 문자열 — 소수 6자리 (이슈 #228)
  static String _formatCoordinate(double? value) =>
      value == null ? '' : value.toStringAsFixed(6);

  /// 칸 바깥을 누르면 키보드를 내린다 (이슈 #228). iOS 는 기본으로 내려주지
  /// 않아 키보드가 저장 버튼을 덮은 채 남았다
  void _dismissKeyboard(PointerDownEvent _) =>
      FocusManager.instance.primaryFocus?.unfocus();

  /// 좌표를 화면에 보여줄 때만 만든다 — 로그에는 남기지 않는다
  /// (docs/04-CONVENTIONS.md)
  String get _coordinateSummary {
    final latitude = _latitudeValue;
    final longitude = _longitudeValue;
    if (latitude == null || longitude == null) return '';
    return '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
  }
}
