part of '../place_form_screen.dart';

extension _PlaceFormScaffold on _PlaceFormScreenState {
  Widget _buildPlaceFormScaffold(bool isNew) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? l10n.placeFormTitleNew : l10n.placeFormTitleEdit),
      ),
      // 저장 버튼은 막대 없이 버튼만 본문 위에 띄운다 (이슈 #254 후속).
      // 하단 막대를 두면 스크롤할 때 막대 배경이 잘려 내려간다. 키보드가
      // 올라오면 Scaffold 가 본문을 줄여 버튼도 그 위에 붙는다
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: ListView(
              controller: _scroll,
              // 떠 있는 저장 버튼 아래로 마지막 칸이 가려지지 않게 비운다
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md * 2 + AppControlSize.primaryButton,
              ),
              // 폼을 훑어 내리면 키보드가 비켜준다 (이슈 #228). iOS 숫자 자판에는
              // 닫기 키가 없어 좌표를 입력하면 키보드를 내릴 방법이 없었다
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                TextField(
                  controller: _name,
                  focusNode: _nameFocus,
                  decoration: InputDecoration(
                    labelText: l10n.placeFormNameLabel,
                    hintText: l10n.placeFormNameHint,
                    errorText: _nameError,
                  ),
                  textInputAction: TextInputAction.done,
                  onTapOutside: _dismissKeyboard,
                  onChanged: (_) {
                    // 고치기 시작하면 오류를 거둔다 — 다 쓸 때까지 빨간 글씨가
                    // 남아 있으면 아직 틀린 것처럼 보인다
                    if (_nameError != null) _update(() => _nameError = null);
                  },
                ),
                const SizedBox(height: AppSpacing.md),

                _PlaceFormLocationSection(
                  titleKey: _locationKey,
                  latitude: _latitudeValue,
                  longitude: _longitudeValue,
                  radiusMeters: _radius,
                  coordinateSummary: _coordinateSummary,
                  latitudeController: _latitude,
                  longitudeController: _longitude,
                  onTapOutside: _dismissKeyboard,
                  onCoordinateChanged: () => _update(() {}),
                  onPickOnMap: widget.onPickOnMap == null ? null : _pickOnMap,
                ),
                const SizedBox(height: AppSpacing.md),

                // 반경 — 슬라이더 값이 즉시 보여야 한다.
                // 지도가 붙으면 반경 원이 실시간으로 함께 커진다 (docs/06-UX.md)
                //
                // 제목은 다른 칸(위치·알림 시점)과 같은 작은 회색, 값만 오른쪽에
                // 굵게 둔다 — 예전엔 이 제목만 굵은 흰 글자라 위계가 섞였다
                // (디자인 리뷰 #155). 알림음 크기 시트와 같은 배치다
                SectionTitleWithTrailingValue(
                  l10n.placeFormRadiusLabel,
                  trailing: l10n.placeFormRadiusValue(_radius.round()),
                ),
                Slider(
                  value: _radius,
                  min: PlaceValidator.minRadiusMeters.toDouble(),
                  max: PlaceValidator.maxRadiusMeters.toDouble(),
                  divisions: 39,
                  onChanged: (value) => _update(() => _radius = value),
                ),
                const SizedBox(height: AppSpacing.md),

                SectionTitleWithTrailingValue(l10n.placeFormTimingLabel),
                _PlaceFormTimingControl(
                  selected: _direction,
                  onChanged: (value) => _update(() => _direction = value),
                ),
                const SizedBox(height: AppSpacing.md),

                // 알림 시점(무엇을) 바로 아래에 시간대(언제)를 둔다 — 두 축이
                // 이어져 읽힌다 (이슈 #81)
                AlertScheduleEditor(
                  schedules: _schedules,
                  onChanged: (next) => _update(() => _schedules = next),
                ),
                const SizedBox(height: AppSpacing.md),

                _PlaceFormSoundSection(
                  soundEnabled: _soundEnabled,
                  onSoundEnabledChanged: (value) =>
                      _update(() => _soundEnabled = value),
                  soundLabel:
                      _soundLabel ??
                      _PlaceFormScreenState._fallbackLabel(l10n, _sound),
                  onPickSound: widget.onPickSound == null ? null : _pickSound,
                ),
                const SizedBox(height: AppSpacing.md),
                _PlaceFormRepeatSection(
                  ringsOnce: _ringsOnce,
                  onChanged: _selectRingsOnce,
                ),
                if (widget.onPickVibrationPattern != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  _PlaceFormVibrationSection(
                    patternLabel:
                        _vibrationPattern?.localizedLabel(l10n) ??
                        l10n.vibrationPatternFollowDefault,
                    onPickPattern: _pickVibrationPattern,
                  ),
                ],
                // 삭제는 편집 중인 장소에만 있다. 저장 버튼은 하단 고정 막대로 올라갔고,
                // 삭제는 폼 맨 끝에 옅게 둔다 — 주 동작과 같은 무게로 놓으면 저장하려다
                // 누른다 (이슈 #205). 스와이프를 모르는 사용자도 여기서 찾을 수 있다
                if (!isNew) ...[
                  const SizedBox(height: AppSpacing.lg),
                  const SizedBox(height: AppSpacing.xs),
                  _PlaceFormDeleteButton(onPressed: _saving ? null : _delete),
                ],
              ],
            ),
          ),
          const _PlaceFormSaveButtonScrim(),
          _PlaceFormFloatingSaveButton(
            label: isNew ? l10n.placeFormSubmitNew : l10n.placeFormSubmitSave,
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    );
  }
}
