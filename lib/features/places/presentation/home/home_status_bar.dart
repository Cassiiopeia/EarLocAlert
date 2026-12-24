part of '../place_map_home_screen.dart';

// 상단 감시 상태 막대

/// 고장: 켜진 장소가 있는데 감시가 안 돈다 (확인 전에는 고장이 아님)
bool isStatusBrokenOf({
  required bool isStatusKnown,
  required bool hasEnabledPlaces,
  required bool isMonitoring,
}) => isStatusKnown && hasEnabledPlaces && !isMonitoring;

/// 확인 중: 켜진 장소는 있는데 감시 상태를 아직 읽는 중
bool isStatusCheckingOf({
  required bool isStatusKnown,
  required bool hasEnabledPlaces,
}) => !isStatusKnown && hasEnabledPlaces;

/// 약한 알림: 감시는 도는데 알림이 약하다. 고장이 먼저라 고장이면 띄우지 않는다
bool isAlertWeakOf({
  required bool isBroken,
  required bool canAlertReliably,
  required bool hasFixAction,
}) => !isBroken && !canAlertReliably && hasFixAction;

/// 상단 상태 바 — 이 화면의 존재 이유 (F4.5)
///
/// 감시가 꺼져 있으면 **눈에 띄어야 하고 해결 경로가 있어야 한다.**
/// "안 울린다"는 문제의 대부분이 여기서 미리 잡힌다.
class _StatusBar extends StatelessWidget {
  // 로고 원판 지름 — 알약 높이(48) 안에서 위아래 여백 8
  static const double _logoPlateDiameter = AppSpacing.sm * 2;

  const _StatusBar({
    required this.isMonitoring,
    required this.isStatusKnown,
    required this.hasEnabledPlaces,
    required this.isHeadphoneConnected,
    required this.canAlertReliably,
    this.missingReliability = const [],
    this.hasDecisionFailure = false,
    this.onFixMonitoring,
    this.onFixReliability,
    this.onOpenSettings,
    required this.onStatusTap,
    this.pillKey,
    this.planBadge,
  });

  final bool isMonitoring;

  /// 감시 상태를 실제로 확인했는가 — false 면 "확인 중"
  final bool isStatusKnown;

  /// 켜진 장소가 하나라도 있는가.
  ///
  /// 감시가 안 도는 이유를 가른다 — 켜진 장소가 없으면 **정상 대기**이고,
  /// 있는데도 안 돌면 **고장(권한 등)**이다. 첫 사용자에게 경고를
  /// 들이밀면 안 된다.
  final bool hasEnabledPlaces;

  final bool isHeadphoneConnected;

  /// 백그라운드 알림이 놓치기 어려운 형태로 오는가 (이슈 #74)
  final bool canAlertReliably;

  /// 아직 켜지지 않은 신뢰성 권한 이름 (이슈 #115)
  final List<String> missingReliability;

  /// 알림 판정이 연속 실패해 동작하지 않는가 (#429). 고장과 같은 빨강으로 보인다
  final bool hasDecisionFailure;

  final VoidCallback? onFixMonitoring;
  final VoidCallback? onFixReliability;

  /// 설정 화면 (이슈 #98) — 알림음 크기·진단 기록이 여기 있다
  final VoidCallback? onOpenSettings;

  /// 알약을 눌렀을 때 — 상태 물방울을 토글한다 (#306)
  final VoidCallback onStatusTap;

  /// 코치마크가 비출 알약의 키
  final Key? pillKey;

  /// 등급 칩 (#294) — 설정 버튼 왼쪽
  final Widget? planBadge;

  /// 고장 상태 — 켜진 장소가 있는데 감시가 안 돈다. 해결 경로가 필요하다.
  ///
  /// **확인하기 전에는 고장이 아니다** (이슈 #142 QA) — 모르는 것을
  /// 고장으로 그리면 알림을 끄고 돌아올 때마다 오경보가 뜬다
  bool get _isBroken =>
      hasDecisionFailure ||
      isStatusBrokenOf(
        isStatusKnown: isStatusKnown,
        hasEnabledPlaces: hasEnabledPlaces,
        isMonitoring: isMonitoring,
      );

  /// 켜진 장소는 있는데 감시 상태를 아직 읽는 중이다
  bool get _isChecking => isStatusCheckingOf(
    isStatusKnown: isStatusKnown,
    hasEnabledPlaces: hasEnabledPlaces,
  );

  /// 감시는 도는데 알림이 약하다 (이슈 #74).
  ///
  /// **고장과 구분한다.** 알림은 오고 있으므로 경고색을 쓰지 않고,
  /// 감시가 아예 안 도는 상황에서는 그쪽이 먼저라 띄우지 않는다.
  bool get _isWeak => isAlertWeakOf(
    isBroken: _isBroken,
    canAlertReliably: canAlertReliably,
    hasFixAction: onFixReliability != null,
  );

  @override
  Widget build(BuildContext context) {
    final semantic = Theme.of(context).extension<AppSemanticColors>()!;
    final statusColor = hasDecisionFailure
        ? context.appColors.danger
        : isMonitoring
        ? semantic.statusActive
        : _isBroken
        ? semantic.statusInactive
        : context.appColors.textSecondary; // 정상 대기 — 경고색을 쓰지 않는다

    // 설정 버튼은 보이는 원보다 탭 영역이 크다. 그 차이만큼 바깥 여백에서
    // 빼야 **보이는 원이 예전 자리 그대로** 오른쪽 끝·알약과 같은 높이에
    // 선다 — 안 빼면 #155 에서 맞춘 좌우 여백이 다시 어긋난다
    const overhang = _SettingsButton.slop;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          AppSpacing.sm - overhang,
          AppSpacing.sm - overhang,
          AppSpacing.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // **설정을 알약 밖에 둔다** (이슈 #155).
            //
            // 예전에는 알약 안에 `Spacer()` + `IconButton` 으로 넣었는데
            // 셋이 겹쳤다 — Spacer 가 알약을 화면 폭까지 늘려 가운데가
            // 휑했고, IconButton 의 내부 패딩이 알약 패딩 위에 또 붙어
            // 오른쪽 여백이 왼쪽과 맞지 않았다. 무엇보다 알약 자체가
            // "감시 고장 시 권한 화면" 탭 대상인데 그 안에 성격이 다른
            // 버튼이 또 있어, 어느 쪽을 누르는 것인지 모호했다.
            Row(
              // **`Spacer` 를 쓰지 않는다.** flex 공간을 먼저 가져가서 알약이
              // 눌리고, 로고가 들어온 뒤로는 그대로 넘쳤다(실기기에서 22px).
              // `spaceBetween` 은 알약에 필요한 만큼 주고 남은 공간으로
              // 설정을 오른쪽 끝에 민다.
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: KeyedSubtree(
                    key: pillKey,
                    child: _statusPill(context, semantic, statusColor),
                  ),
                ),
                // 등급 칩과 설정은 한 묶음 — 오른쪽 끝에 붙어 선다 (#294)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (planBadge != null) ...[
                      const SizedBox(width: AppSpacing.xs),
                      planBadge!,
                    ],
                    if (onOpenSettings != null) ...[
                      const SizedBox(width: AppSpacing.xs),
                      _SettingsButton(onPressed: onOpenSettings!),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusPill(
    BuildContext context,
    AppSemanticColors semantic,
    Color statusColor,
  ) {
    return Material(
      color: context.appColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(
          color: context.appColors.outline,
          width: AppStroke.line,
        ),
      ),
      child: InkWell(
        // 누르면 지금 상태를 물방울로 보여준다 (이슈 #306). 고장일 때는 물방울 안 버튼이
        // 해결 경로(권한 화면)다 — 장소가 없어 대기 중인 사용자를 온보딩에 보내면 안 된다
        onTap: onStatusTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        // 높이는 설정 버튼·내 위치 버튼과 같은 40 — 지도 위에 떠 있는
        // 조작 요소는 한 높이로 선다 (docs/06-UX.md)
        child: SizedBox(
          height: AppControlSize.floating,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Row(
              // 내용만큼만 차지한다 — 늘어나면 가운데가 휑해진다
              mainAxisSize: MainAxisSize.min,
              children: [
                // **로고를 알약 안에 둔다** (이슈 #155).
                //
                // 따로 띄우면 지도 위에 떠 있는 덩어리가 하나 늘고 그만큼
                // 지도가 안 보인다. 구글 지도가 검색창 **안쪽** 왼쪽 끝에
                // G 로고를 넣은 것과 같은 구조다.
                //
                // 앱 아이콘에서 딴 그림을 쓴다 — 따로 그리면 아이콘을 바꿨을
                // 때 또 어긋난다 (스플래시가 두 달 그랬다, #150).
                //
                // **여백 없는 판을 쓴다.** 예전에는 스플래시 판을 폭 16 으로
                // 넣었는데, 그 판은 768 에 핀이 468 뿐이라 핀이 7dp 로
                // 쪼그라들어 옆 아이콘의 절반으로 보였다. 높이를 옆 아이콘과
                // 같은 18 로 맞춘다 (이슈 #155 QA)
                //
                // **폭도 정해 둔다** (#278). 높이만 주면 이미지를 디코딩하기 전
                // 폭이 0 이라, 디코딩이 끝나는 순간 알약이 로고 폭만큼 늘어났다
                // (원본 100×144 → 높이 24 에서 폭 약 16.7)
                //
                // **어두운 원판 위에 얹는다** (이슈 #310). 로고 안의 이어폰이 흰색이라
                // 라이트 모드의 흰 알약에서는 사라진다 — 어느 모드에서나 같은 판을 깐다
                Container(
                  width: _logoPlateDiameter,
                  height: _logoPlateDiameter,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColorPalette.dark.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Image.asset(
                    'assets/icon/app_logo_mark.png',
                    height: AppIconSize.control,
                    width: AppIconSize.control * 100 / 144,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                // 로고와 상태를 한 칸 떼어 놓는다 — 붙어 있으면 청록 아이콘 둘이
                // 한 덩어리로 보여 무엇이 로고인지 흐려진다 (디자인 리뷰)
                const SizedBox(width: AppSpacing.sm),
                // 색만으로 구분하지 않는다 — 아이콘과 문구를 함께 쓴다
                Icon(
                  hasDecisionFailure
                      ? Icons.warning_amber_outlined
                      : isMonitoring
                      ? Icons.radar_outlined
                      : _isBroken
                      ? Icons.warning_amber_outlined
                      : _isChecking
                      ? Icons.hourglass_empty_outlined
                      : Icons.pause_circle_outlined,
                  size: AppIconSize.control,
                  color: statusColor,
                ),
                // **글자를 빼고 아이콘만 둔다** (이슈 #306). 폭이 좁은 폰에서 오른쪽의
                // FREE·설정이 삐져나왔고, 영어·일본어·중국어는 글자가 더 길어 #224 처럼
                // 잘렸다. 상태는 아이콘 모양과 색으로 가르고, 눌러서 글로 확인한다
                const SizedBox(width: AppSpacing.sm),
                Icon(
                  isHeadphoneConnected
                      ? Icons.headphones_outlined
                      : Icons.vibration_outlined,
                  size: AppIconSize.control,
                  color: isHeadphoneConnected
                      ? semantic.audioBluetooth
                      : context.appColors.textSecondary,
                ),
                // 판정이 연속 실패하면 빨간 캡슐이 붙는다 (#429)
                if (hasDecisionFailure) ...[
                  const SizedBox(width: AppSpacing.xs),
                  const Flexible(child: _DecisionFailureCapsule()),
                ]
                // 알림이 약할 때만 알약 안에 경고 캡슐이 붙는다 (이슈 #310)
                else if (_isWeak) ...[
                  const SizedBox(width: AppSpacing.xs),
                  const Flexible(child: _WeakAlertCapsule()),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
