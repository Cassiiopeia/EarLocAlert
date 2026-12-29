import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/domain/alert_direction.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/map/map_style_guard.dart';
import '../../../core/map/map_corner_mask.dart';
import '../../../core/map/radius_zoom.dart';
import '../../../core/ui/foundation/alert_direction_appearance.dart';
import '../../../core/ui/foundation/app_color_palette.dart';
import '../../../core/ui/foundation/app_semantic_colors.dart';
import '../../../core/ui/foundation/app_spacing.dart';
import '../../../core/ui/foundation/map_style.dart';
import '../../../core/text/keep_all.dart';
import '../domain/alert_session.dart';
import '../domain/audio_route.dart';
import '../../../core/text/two_digits.dart';
import '../../../core/map/marker_hue.dart';

part 'alert_dismiss_button.dart';
part 'snooze_button.dart';
part 'snooze_waiting_view.dart';
part 'alert_place_map_card.dart';

/// 지도 카드 높이 = 화면 높이(안전 영역 안) x 비율, 위아래 한도 안 (이슈 #142, #303)
///
/// 고정 400 이면 남은 높이에 장소 정보가 밀려 들어가 통째로 축소됐다 — 소리 상태 칩까지 작아졌다
const double _mapCardHeightRatio = 0.33;
const double _mapCardMinHeight = 200;
const double _mapCardMaxHeight = 400;

/// 지도가 있을 때의 해제 버튼 높이.
///
/// **이 값이 이 화면의 안전 하한이다.** 더 줄이면 보기는 좋아지지만
/// 버스에서 화면을 보지 않고 누를 때 빗나간다. 테스트가 이 값을 지킨다.
const double _dismissHeightWithMap = 84;

/// 지도가 없을 때의 해제 버튼 높이 — 남는 자리를 버튼이 가져간다
const double _dismissHeightAlone = 260;

/// 알림 화면 (docs/06-UX.md)
///
/// **이 앱의 사용 시간 99% 가 이 화면이다.**
///
/// 설계 전제:
/// - 버스 안, 한 손으로, 졸다 깬 직후
/// - 주변에 사람이 있어 소리를 낼 수 없다
/// - 몇 초 안에 꺼야 한다는 압박
///
/// 그래서 **누를 수 있는 것이 해제 버튼 하나뿐**이다. 스와이프를 쓰지
/// 않는다 (docs/10-DECISIONS.md 016).
///
/// 가운데에 장소 지도를 둔다 (이슈 #142). 장소명만으로는 어디에 도착했는지
/// 감이 오지 않는다는 요청이었다. 그만큼 해제 버튼을 줄였지만 **보이는
/// 크기와 터치 영역을 분리해** 급할 때 빗나가지 않게 했다.
class AlertScreen extends StatelessWidget {
  const AlertScreen({
    required this.session,
    required this.onDismiss,
    this.soundFailed = false,
    this.cardBuilder,
    this.snoozeSlot,
    super.key,
  });

  final AlertSession session;
  final VoidCallback onDismiss;

  /// 지도 자리를 바꿔 쓸 카드 (#516 블루투스 기기 질문). 받은 것은 지도(없으면 빈칸)
  final Widget Function(Widget map)? cardBuilder;

  /// `알림 끄기` 위의 다시 깨우기 자리 (#562). 도착 알림에만
  final Widget? snoozeSlot;

  /// 소리를 내려 했으나 실패해 진동으로 떨어졌는가
  final bool soundFailed;

  bool get _isExit => session.direction == AlertDirection.exit;

  /// 카드는 화면의 이 비율까지만 — 큰 글자에서는 안에서 스크롤 (장소명과 해제 버튼 자리를 지킴)
  static const double _cardMaxHeightRatio = 0.45;

  Widget _card(Widget map, double screenHeight) {
    final builder = cardBuilder;
    if (builder == null) return map;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: screenHeight * _cardMaxHeightRatio,
      ),
      child: SingleChildScrollView(child: builder(map)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final semantic = Theme.of(context).extension<AppSemanticColors>()!;
    final accent = session.direction.colorFrom(semantic);

    return Scaffold(
      backgroundColor: context.appColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Column(
            children: [
              Expanded(
                child: _AlertInfo(
                  session: session,
                  accent: accent,
                  isExit: _isExit,
                  soundFailed: soundFailed,
                ),
              ),
              _card(
                session.hasMapLocation
                    ? _PlaceMapCard(
                        session: session,
                        accent: accent,
                        // 기본 마커는 빨간색이라 이 화면의 색과 부딪힌다.
                        // 진입·이탈 색과 결이 맞는 것으로 고른다
                        markerHue: markerHueFor(session.direction, accent),
                        height: (constraints.maxHeight * _mapCardHeightRatio)
                            .clamp(_mapCardMinHeight, _mapCardMaxHeight),
                      )
                    : const SizedBox.shrink(),
                constraints.maxHeight,
              ),
              // **지도가 없으면 버튼이 원래 크기로 돌아간다.** 카드가 빠진
              // 자리에 회색 사각형이나 오류 문구를 두지 않는다 — 알림
              // 화면에서 사용자가 읽어야 할 것은 장소와 끄는 방법뿐이다.
              ?snoozeSlot,
              _DismissButton(
                onPressed: onDismiss,
                height: session.hasMapLocation
                    ? _dismissHeightWithMap
                    : _dismissHeightAlone,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlertInfo extends StatelessWidget {
  const _AlertInfo({
    required this.session,
    required this.accent,
    required this.isExit,
    required this.soundFailed,
  });

  final AlertSession session;
  final Color accent;
  final bool isExit;
  final bool soundFailed;

  @override
  Widget build(BuildContext context) {
    // **자리가 모자라면 이 영역 전체를 줄인다** (이슈 #145 QA).
    //
    // 지도 카드와 해제 버튼은 크기가 정해져 있고, 남은 높이에 이 영역이
    // 들어가야 한다. 장소명이 두 줄이 되면 넘쳤는데, 넘친 자리가 하필 맨
    // 아래 소리 상태 칩이라 "소리가 새지 않았다"는 표시만 조용히 사라졌다.
    // 해제 버튼을 줄이는 것은 안 되고(#142 안전선), 칩을 빼는 것도 안
    // 되므로 넘칠 때만 비율을 유지한 채 축소한다. 넉넉하면 그대로다.
    //
    // 폭은 고정해서 넘긴다 — FittedBox 는 자식에게 무한 폭을 주므로
    // 그대로 두면 장소명이 줄바꿈 없이 한 줄로 늘어난 뒤 작게 줄어든다
    return LayoutBuilder(
      builder: (context, constraints) => FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(width: constraints.maxWidth, child: _content(context)),
      ),
    );
  }

  Widget _content(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 색만으로 구분하지 않는다 — 아이콘·텍스트를 함께 쓴다 (색각 이상 대응)
          Icon(
            // 장소 카드·등록 폼과 같은 아이콘을 쓴다 (#276)
            (isExit ? AlertDirection.exit : AlertDirection.enter).outlinedIcon,
            size: AppIconSize.hero,
            color: accent,
          ),
          const SizedBox(height: AppSpacing.md),

          // 가장 큰 글자 — 여러 곳을 등록했으면 "어디인지"가 첫 정보다
          Text(
            context.keepAllText(session.placeName),
            style: context.appTextStyles.alertPlaceName,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            isExit
                ? context.l10n.alertScreenLeft
                : context.l10n.alertScreenArrived,
            style: context.appTextStyles.screenTitle.copyWith(color: accent),
          ),
          const SizedBox(height: AppSpacing.sm),
          // **언제 울렸는지는 장소 다음으로 중요하다** (이슈 #142).
          // caption 이라 눈에 안 들어온다는 지적을 받고 키웠다.
          Text(
            _formatTime(context, session.startedAt),
            style: context.appTextStyles.alertTime,
          ),

          const SizedBox(height: AppSpacing.md),
          _AudioRouteBadge(route: session.audioRoute, soundFailed: soundFailed),
        ],
      ),
    );
  }

  /// 표시 직전에만 로컬 시각으로 바꾼다 (docs/04-CONVENTIONS.md)
  String _formatTime(BuildContext context, DateTime utc) {
    final local = utc.toLocal();
    final hour = local.hour;
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    final minute = twoDigits(local.minute);
    // 오전/오후 위치가 언어마다 달라 문구 통째로 번역한다
    final l10n = context.l10n;
    return hour < 12
        ? l10n.alertScreenTimeAm(displayHour.toString(), minute)
        : l10n.alertScreenTimePm(displayHour.toString(), minute);
  }
}

/// 오디오 경로 표시.
///
/// **이 앱을 쓰는 이유가 이것이다.** 사용자는 소리가 스피커로 새지 않았다는
/// 것을 확인하고 싶어 한다 (docs/06-UX.md).
class _AudioRouteBadge extends StatelessWidget {
  const _AudioRouteBadge({required this.route, required this.soundFailed});

  /// 칩 위아래 여백 — 간격 토큰 xs(8)와 sm(16) 사이, 손가락 한 마디 높이(약 48)
  static const double _badgeVerticalPadding = 12;

  final AudioRoute route;
  final bool soundFailed;

  @override
  Widget build(BuildContext context) {
    final semantic = Theme.of(context).extension<AppSemanticColors>()!;
    final isHeadphones = route == AudioRoute.headphones;

    final label = switch ((isHeadphones, soundFailed)) {
      (true, _) => context.l10n.alertScreenRouteHeadphones,
      (false, true) => context.l10n.alertScreenRouteSoundFailed,
      (false, false) => context.l10n.alertScreenRouteVibrationOnly,
    };

    return Container(
      // 이 앱의 핵심 표시라 본문 크기로 둔다 — caption 이면 축소가 겹칠 때 읽히지 않았다 (#303)
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: _badgeVerticalPadding,
      ),
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isHeadphones ? Icons.headphones_outlined : Icons.vibration_outlined,
            size: AppIconSize.standard,
            color: isHeadphones
                ? semantic.audioBluetooth
                : context.appColors.textSecondary,
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              context.keepAllText(label),
              style: context.appTextStyles.body.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
