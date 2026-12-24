part of '../place_form_screen.dart';

extension _PlaceFormSubmit on _PlaceFormScreenState {
  Future<void> _pickOnMap() async {
    // **떠나기 전에 입력 칸의 포커스를 푼다.** 이름을 쓰다가 지도로 가면
    // 돌아올 때 Navigator 가 이 화면이 기억한 칸에 포커스를 되돌려 키보드가
    // 다시 올라왔다 — 방금 고른 위치의 미리보기를 키보드가 덮는다
    // (이슈 #155 QA).
    //
    // `FocusScope.of(context).unfocus()` 로는 안 된다. 화면의 포커스
    // 범위만 비우고 "마지막 칸" 기억은 남겨, 실기기에서 그대로 재현됐다.
    // 칸 자체를 풀어야 기억이 지워진다
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await widget.onPickOnMap!(
      MapPickArgs(
        latitude: _latitudeValue,
        longitude: _longitudeValue,
        radiusMeters: _radius.round(),
      ),
    );
    if (picked == null || !mounted) return;

    // 검색으로 고른 장소 이름을 제안한다 (이슈 #228). **비어 있을 때만** —
    // 사용자가 쓴 이름("회사 앞 정류장")을 검색 결과("강남역")로 덮으면 안 된다
    final suggestedName = picked.placeName?.trim() ?? '';
    final prefillName = suggestedName.isNotEmpty && _name.text.trim().isEmpty;

    _update(() {
      _preciseLatitude = picked.latitude;
      _preciseLongitude = picked.longitude;
      _latitude.text = _PlaceFormScreenState._formatCoordinate(picked.latitude);
      _longitude.text = _PlaceFormScreenState._formatCoordinate(
        picked.longitude,
      );
      // 반경도 지도에서 원을 보며 정한다 — 돌아온 값이 최신이다
      _radius = picked.radiusMeters.toDouble();
      if (prefillName) {
        _name.text = suggestedName;
        _nameError = null;
      }
    });
    Diagnostics.log(
      'place',
      'form location picked ${picked.latitude},${picked.longitude} '
          'radius=${picked.radiusMeters} '
          'namePrefilled=$prefillName suggestedName=${suggestedName.isEmpty ? "none" : suggestedName}',
    );
  }

  /// 편집 화면에서 삭제한다 (이슈 #205).
  ///
  /// 스와이프와 달리 **확인을 한 번 받는다** — 저장하지 않은 편집 내용과
  /// 같은 화면에 있어 버튼이 오탭되기 쉽고, 지운 뒤에는 화면이 닫혀 맥락이
  /// 사라진다. 지운 직후에는 목록에서 "되돌리기"를 준다.
  Future<void> _delete() async {
    final place = widget.existing;
    if (place == null) return;
    final l10n = context.l10n;

    final confirmed = await showConfirmDialog(
      context,
      title: l10n.placeFormDeleteTitle,
      body: l10n.placeFormDeleteBody(place.name),
      cancelLabel: l10n.placeDeleteCancel,
      confirmLabel: l10n.placeSwipeDeleteLabel,
    );
    if (!confirmed || !mounted) return;

    // 화면이 닫힌 뒤에 안내를 띄워야 하므로 지금 잡아둔다
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(placeActionsProvider.notifier);

    _update(() => _saving = true);
    final deleted = await actions.delete(place.id);
    if (!mounted) return;
    _update(() => _saving = false);

    // 지운 장소의 편집 내용은 의미가 없다 — 나갈 때 묻지 않는다
    _leavingAfterSave = true;
    widget.onDeleted?.call();
    if (deleted != null) {
      showPlaceDeletedSnack(messenger, l10n, actions, deleted);
    }
  }

  Future<void> _save() async {
    _update(() => _saving = true);

    final latitude = _latitudeValue;
    final longitude = _longitudeValue;

    // 좌표가 없으면 저장소까지 가지 않는다. 이름도 함께 비었으면 같이
    // 알린다 — 하나 고치고 다시 눌러야 다음 오류를 보는 일이 없게 한다
    // 저장소 예외를 삼키지 않으면 `_saving` 이 true 로 남아 저장 버튼이
    // 영영 비활성이 된다 — 실패해도 버튼은 되살리고 사유를 남긴다
    List<PlaceValidationError> errors;
    try {
      errors = latitude == null || longitude == null
          ? _rejectWithoutCoordinates()
          : await ref
                .read(placeActionsProvider.notifier)
                .save(
                  id: widget.existing?.id,
                  name: _name.text,
                  latitude: latitude,
                  longitude: longitude,
                  radiusMeters: _radius.round(),
                  direction: _direction,
                  soundEnabled: _soundEnabled,
                  sound: _sound,
                  vibrationPattern: _vibrationPattern,
                  ringsOnce: _ringsOnce,
                  schedules: _schedules,
                );
    } on Object catch (error) {
      Diagnostics.log('place', 'place save failed error=$error');
      if (!mounted) return;
      _update(() => _saving = false);
      context.showToast(context.l10n.placeFormSaveFailed);
      return;
    }

    if (!mounted) return;
    _update(() => _saving = false);

    if (errors.isEmpty) {
      // 저장 직후의 이탈은 묻지 않는다 (이슈 #112)
      _leavingAfterSave = true;
      widget.onSaved?.call();
      return;
    }

    final onPlaceLimitReached = widget.onPlaceLimitReached;
    if (errors.contains(PlaceValidationError.limitReached) &&
        onPlaceLimitReached != null) {
      final isUnlocked = await onPlaceLimitReached();
      // 결제로 상한이 풀림 > 다시 누르지 않아도 저장 이어감
      if (isUnlocked && mounted) {
        Diagnostics.log('place', 'place save retried after pro unlock');
        await _save();
      }
      return;
    }

    unawaited(_revealFirstError(errors));
    context.showToast(placeErrorMessage(context.l10n, errors.first));
  }

  List<PlaceValidationError> _rejectWithoutCoordinates() {
    final errors = [
      if (_name.text.trim().isEmpty) PlaceValidationError.emptyName,
      PlaceValidationError.invalidCoordinates,
    ];
    // 저장소를 거치지 않는 거절이라 여기서 남긴다 — 컨트롤러 로그와 같은 형식
    Diagnostics.log(
      'place',
      'place save rejected name=${_name.text} '
          'reason=${errors.map((e) => e.name).join(",")}',
    );
    return errors;
  }

  /// 틀린 칸을 보여준다 (이슈 #228).
  ///
  /// 토스트만 뜨고 칸에는 아무 표시가 없어, 폼을 내려 둔 상태에서는 무엇을
  /// 고쳐야 하는지 찾아 올라가야 했다. 이름 칸에 오류를 붙이고, 화면에서
  /// 첫 번째로 틀린 칸까지 스크롤한다.
  Future<void> _revealFirstError(List<PlaceValidationError> errors) async {
    final nameMissing = errors.contains(PlaceValidationError.emptyName);
    _update(() {
      _nameError = nameMissing
          ? placeErrorMessage(context.l10n, PlaceValidationError.emptyName)
          : null;
    });

    const duration = Duration(milliseconds: 250);
    if (nameMissing) {
      // 이름 칸은 맨 위다. `ensureVisible` 을 쓰지 않는 이유 — 목록이 게으르게
      // 그려져, 저장 버튼까지 내려온 상태에서는 이름 칸이 이미 사라져 찾을 수 없다
      if (_scroll.hasClients) {
        await _scroll.animateTo(0, duration: duration, curve: Curves.easeOut);
      }
      // 돌아온 칸에 바로 쓸 수 있게 키보드를 올린다
      if (mounted) _nameFocus.requestFocus();
      return;
    }

    if (errors.contains(PlaceValidationError.invalidCoordinates)) {
      final location = _locationKey.currentContext;
      if (location != null) {
        await Scrollable.ensureVisible(
          location,
          duration: duration,
          curve: Curves.easeOut,
        );
      } else if (_scroll.hasClients) {
        // 위치 칸도 맨 위 근처라 꼭대기로 올리면 보인다
        await _scroll.animateTo(0, duration: duration, curve: Curves.easeOut);
      }
    }
  }
}
