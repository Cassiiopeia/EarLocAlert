/// 문제 신고 첨부에서 위치를 알 수 있는 값 가리기 (#524)
///
/// 조립이 끝난 보고서 글 전체에 적용: 앱 상태·저장된 설정·네이티브·로그(이미 쌓인 줄 포함)
/// 남기는 값: 시각, 장소 id, 반경, 거리, 정확도, 방향, 판정 결과
abstract final class ReportRedactor {
  static const _mask = '***';

  // 좌표: `lat=37.5` · `pending_alert.latitude=37.5` · `"longitude": 127.0`
  static final _coordinateField = RegExp(
    r'((?:latitude|longitude|lat|lng|lon)"?\s*[=:]\s*)-?\d+(?:\.\d+)?',
    caseSensitive: false,
  );

  // 이름 없이 붙은 좌표 쌍: `37.55012,126.98821` (소수점 3자리 이상, 거리·정확도는 쌍이 아님)
  static final _coordinatePair = RegExp(
    r'-?\d{1,3}\.\d{3,},\s*-?\d{1,3}\.\d{3,}',
  );

  // `name="회사"` · `place="회사"`
  static final _quotedName = RegExp(
    r'((?:name|place|previous)=)"([^"\n]*)"',
    caseSensitive: false,
  );

  // 따옴표 없는 이름: 다음 `key=`, 상태 전이, 가린 좌표, 줄 끝까지 (공백 든 이름 포함)
  static final _plainName = RegExp(
    r'((?:name|place|previous)=)(?!["*])(.+?)'
    r'(?=,?\s+[A-Za-z_]+=|\s+(?:unknown|inside|outside) -> |\s+\*\*\*|\)?$)',
    caseSensitive: false,
    multiLine: true,
  );

  // 장소 id(UUID 또는 앞 8자)·빈 값은 이름이 아님
  static final _identifier = RegExp(r'^(?:[0-9a-f]{8}[0-9a-f-]*|none|\?|-)$');

  static final _email = RegExp(r'[\w.+-]+@[\w-]+(?:\.[\w-]+)+');

  // 이보다 짧은 이름은 본문 전체 치환에서 제외 (`name=` 자리만 가림)
  static const _minimumReplaceableNameLength = 2;

  /// 계정 이메일 가리기 (위치 포함 여부와 무관, 처리방침: 기기 안에만 저장)
  static String redactAccount(String report) =>
      report.replaceAll(_email, _mask);

  /// 좌표와 장소 이름 가리기
  static String redactPlaceLocation(String report) {
    final withoutCoordinates = report
        .replaceAllMapped(_coordinateField, (match) => '${match[1]}$_mask')
        .replaceAll(_coordinatePair, '$_mask,$_mask');

    // 이름 자리에서 본 이름은 다른 자리(오류 문구 등)에서도 가림
    final names = <String>{};
    String maskName(Match match, {required String quote}) {
      final value = match[2]!;
      if (value.isEmpty || _identifier.hasMatch(value)) return match[0]!;
      if (value.length >= _minimumReplaceableNameLength) names.add(value);
      return '${match[1]}$quote$_mask$quote';
    }

    var redacted = withoutCoordinates
        .replaceAllMapped(_quotedName, (match) => maskName(match, quote: '"'))
        .replaceAllMapped(_plainName, (match) => maskName(match, quote: ''));

    // 긴 이름 먼저 (한 이름이 다른 이름을 품는 경우)
    final longestFirst = names.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final name in longestFirst) {
      redacted = redacted.replaceAll(name, _mask);
    }
    return redacted;
  }
}
