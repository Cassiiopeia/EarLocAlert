/// 간격 토큰 (docs/06-UX.md)
///
/// 이 네 개만 쓴다. 12·18·32 같은 중간값을 만들지 않는다 —
/// 간격 스케일 제한이 화면 간 통일감의 대부분을 만든다.
abstract final class AppSpacing {
  static const double xs = 8;
  static const double sm = 16;
  static const double md = 24;
  static const double lg = 40;
}

/// 아이콘 크기 토큰 (docs/06-UX.md) — 네 단계만 쓴다
///
/// 예전에는 14·16·18·20·22·24·56·64 여덟 가지가 섞여 있었고, 같은
/// `chevron_right` 가 화면마다 14·20·24 로 달랐다. 간격처럼 단계를 묶어야
/// 화면이 설계된 것처럼 보인다.
abstract final class AppIconSize {
  /// 글자 옆 — 알약·칩·버튼 안처럼 작은 글자와 한 줄에 놓일 때
  static const double inline = 18;

  /// 지도 위 조작 요소(48 높이 알약) 안의 상태 아이콘 — 16 글자와 한 줄
  static const double control = 20;

  /// 기본 — 아이콘 버튼·목록 앞뒤·FAB. `Icon` 의 기본값과 같다
  static const double standard = 24;

  /// 화면 한가운데의 상징 — 빈 화면·알림 방향 표시
  static const double hero = 56;
}

/// 선 굵기 토큰
abstract final class AppStroke {
  /// 판·줄·조작부를 나누는 선
  static const double line = 1;
}

/// 목록 줄 높이 토큰 (#491)
abstract final class AppRowSize {
  /// 설정·목록 한 줄의 최소 높이. 부제가 있으면 내용만큼 늘어남
  static const double minHeight = 48;
}

/// 지도 위에 떠 있는 조작 요소의 크기 (docs/06-UX.md)
abstract final class AppControlSize {
  /// 보조 요소의 보이는 높이 — 상단 알약·설정·검색창·내 위치가 모두
  /// 이 높이로 선다. 구글 지도 검색창과 같은 48 이다 (디자인 리뷰 #155).
  /// 예전 40 은 지도 위에서 작아 보였고 검색창만 42 로 따로 놀았다
  static const double floating = 48;

  /// 주 동작(장소 추가)의 보이는 지름 — 보조보다 한 단계 크다
  static const double primary = 56;

  /// 하단 전체 폭 주 버튼(FilledButton) 높이 — 테마와 그 위로 비우는 여백이 함께 읽음
  static const double primaryButton = 56;
}

/// 등급 표시(PRO·FREE) 알약 크기 2종: 머리(시트 제목·홈 상단) · 줄 옆(설정·목록·칩 안)
///
/// 높이는 글자 크기 + 상하 여백. 좌우 여백은 상하의 약 1.9배
enum AppPlanBadgeSize {
  header(fontSize: 13, horizontalPadding: 13, verticalPadding: 7),
  inline(fontSize: 11, horizontalPadding: 9, verticalPadding: 5);

  const AppPlanBadgeSize({
    required this.fontSize,
    required this.horizontalPadding,
    required this.verticalPadding,
  });

  final double fontSize;
  final double horizontalPadding;
  final double verticalPadding;

  /// 테두리 굵기 (PRO 그라데이션 선)
  static const double strokeWidth = 1.5;
}

/// 모서리 토큰 (docs/06-UX.md)
abstract final class AppRadius {
  /// 줄·입력·작은 조작부
  static const double small = 10;

  /// 판·카드·지도 위 조작부
  static const double card = 12;

  /// 하단 시트·팝업 윗모서리
  static const double sheet = 16;

  /// 배지(태그)
  static const double tag = 6;

  /// pill 버튼용
  static const double pill = 999;
}
