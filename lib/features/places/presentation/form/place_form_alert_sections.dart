part of '../place_form_screen.dart';

// 알림 방식 칸: 알림 시점, 소리, 진동

/// 알림 시점(도착·출발·둘 다) 고르기 (#285 로 화면에서 떼어냈다)
class _PlaceFormTimingControl extends StatelessWidget {
  const _PlaceFormTimingControl({
    required this.selected,
    required this.onChanged,
  });

  final AlertDirection selected;
  final ValueChanged<AlertDirection> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // 도착은 핀, 출발은 나아가는 화살표, 둘 다는 오가는 화살표 —
    // 선형 아이콘으로 통일해 작은 칸에서도 깔끔하게 (이슈 #272)
    return IconLabelSegmentedControl<AlertDirection>(
      selected: selected,
      onChanged: onChanged,
      segments: [
        IconLabelSegment(
          value: AlertDirection.enter,
          icon: AlertDirection.enter.outlinedIcon,
          label: l10n.placeFormTimingEnter,
        ),
        IconLabelSegment(
          value: AlertDirection.exit,
          icon: AlertDirection.exit.outlinedIcon,
          label: l10n.placeFormTimingExit,
        ),
        IconLabelSegment(
          value: AlertDirection.both,
          icon: AlertDirection.both.outlinedIcon,
          label: l10n.placeFormTimingBoth,
        ),
      ],
    );
  }
}

/// 소리 켜기와 음원 고르기 (#285 로 화면에서 떼어냈다).
///
/// 소리 칸도 다른 칸과 같은 제목 줄을 쓴다 (이슈 #228). 예전엔 이
/// 칸만 굵은 흰 제목이라 폼 안에서 위계가 갈렸다 — 제목은 회색
/// 칸 제목, 스위치 줄에는 무엇이 켜지는지를 적는다.
/// 소리 켜기와 음원 고르기는 한 묶음이다 — iOS 설정처럼 한 카드에
/// 담는다 (이슈 #272). 소리를 켠 다음에 무슨 소리인지 고르는 순서다
/// (이슈 #121). 꺼져 있어도 숨기지 않는다 — 숨기면 스위치를 켤 때
/// 화면이 튄다.
class _PlaceFormSoundSection extends StatelessWidget {
  const _PlaceFormSoundSection({
    required this.soundEnabled,
    required this.onSoundEnabledChanged,
    required this.soundLabel,
    required this.onPickSound,
  });

  final bool soundEnabled;
  final ValueChanged<bool> onSoundEnabledChanged;

  /// 고른 음원의 표시 이름
  final String soundLabel;

  /// null 이면 음원 고르기 줄을 두지 않는다 (라우터가 배선하지 않은 경우)
  final VoidCallback? onPickSound;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final onPickSound = this.onPickSound;
    return GroupedListSection(
      header: l10n.placeFormSoundTitle,
      dividerIndent: AppSpacing.sm,
      // 위 칸 제목(알림 시점·시간대)과 나란히 맞춘다
      headerIndent: 0,
      children: [
        GroupedListRow.toggle(
          title: l10n.placeFormSoundToggle,
          subtitle: l10n.placeFormSoundDescription,
          value: soundEnabled,
          onChanged: onSoundEnabledChanged,
        ),
        if (onPickSound != null)
          GroupedListRow.navigation(
            icon: Icons.music_note_outlined,
            title: l10n.placeFormSoundLabel,
            subtitle: soundLabel,
            onTap: onPickSound,
            // 소리를 끄면 음원 고르기도 흐려지고 눌리지 않는다
            enabled: soundEnabled,
          ),
      ],
    );
  }
}

/// 장소별 진동 패턴 고르기 (#311, #285 로 화면에서 떼어냈다).
///
/// 진동은 이어폰 여부와 무관하게 늘 오므로 소리 칸과 따로 둔다.
class _PlaceFormVibrationSection extends StatelessWidget {
  const _PlaceFormVibrationSection({
    required this.patternLabel,
    required this.onPickPattern,
  });

  /// 고른 패턴 이름, 고르지 않았으면 "기본 따르기"
  final String patternLabel;
  final VoidCallback onPickPattern;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return GroupedListSection(
      header: l10n.placeFormVibrationTitle,
      headerIndent: 0,
      children: [
        GroupedListRow.navigation(
          icon: Icons.graphic_eq_outlined,
          title: l10n.placeFormVibrationPatternLabel,
          subtitle: patternLabel,
          onTap: onPickPattern,
        ),
      ],
    );
  }
}

/// 알림 횟수: 계속 / 한 번만 (#328). 잠겨 있으면 "한 번만" 은 프로 안내를 연다
class _PlaceFormRepeatSection extends StatelessWidget {
  const _PlaceFormRepeatSection({
    required this.ringsOnce,
    required this.onChanged,
  });

  final bool ringsOnce;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.placeFormRepeatTitle, style: context.appTextStyles.body),
        const SizedBox(height: AppSpacing.xs),
        IconLabelSegmentedControl<bool>(
          segments: [
            IconLabelSegment(
              value: false,
              icon: Icons.repeat,
              label: l10n.placeFormRepeatAlways,
            ),
            IconLabelSegment(
              value: true,
              icon: Icons.looks_one_outlined,
              label: l10n.placeFormRepeatOnce,
            ),
          ],
          selected: ringsOnce,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
