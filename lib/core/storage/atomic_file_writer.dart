import 'dart:io';

/// 파일 원자적 쓰기: 임시 파일 > flush > rename (#430)
///
/// 읽는 쪽은 항상 이전 전체본 또는 새 전체본만 본다 (중간 상태 없음).
/// 임시 파일 이름에 pid·시각을 넣어 여러 isolate 가 동시에 써도 서로의 임시본을 덮지 않음.
Future<void> writeFileAtomically(File target, String contents) async {
  await target.parent.create(recursive: true);
  final temporary = File(
    '${target.path}.${pid}_${DateTime.now().microsecondsSinceEpoch}.tmp',
  );
  try {
    await temporary.writeAsString(contents, flush: true);
    await temporary.rename(target.path);
  } on Object {
    // 실패한 임시본 정리 (실패해도 원본은 그대로)
    if (await temporary.exists()) {
      await temporary.delete();
    }
    rethrow;
  }
}
