import 'dart:io';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/diagnostics/diagnostics.dart';

/// 장소 DB 에 남은 이력을 이력 파일로 옮기고 좌표를 지움 (#524). 한 번만 끝나면 됨
///
/// 순서: 새 파일에 좌표 0 으로 넣기 > 옛 행 삭제 > VACUUM > [marker] 만들기.
/// 어디서 끊겨도 표시 파일이 없어 다음에 처음부터 다시 하고, 같은 id 는 건너뜀.
/// VACUUM: 예전에 지운 행이 남긴 빈 페이지의 좌표까지 없앰.
/// 실패해도 던지지 않음 (감시·앱 시작이 먼저)
Future<void> moveLegacyGeofenceEvents({
  required AppDatabase from,
  required AppDatabase to,
  required File marker,
}) async {
  try {
    if (await marker.exists()) return;
    final rows = await from.select(from.geofenceEvents).get();
    await to.batch((batch) {
      batch.insertAll(to.geofenceEvents, [
        for (final row in rows)
          row.copyWith(latitude: 0, longitude: 0, accuracyMeters: 0),
      ], mode: InsertMode.insertOrIgnore);
    });
    // 지운 자리를 0 으로 덮음 (이 연결에만 적용)
    await from.customStatement('PRAGMA secure_delete = ON');
    await from.delete(from.geofenceEvents).go();
    await from.customStatement('VACUUM');
    // WAL 파일에 남은 옛 페이지 비우기
    await from.customStatement('PRAGMA wal_checkpoint(TRUNCATE)');
    await marker.create(recursive: true);
    Diagnostics.log('history', 'legacy events moved count=${rows.length}');
  } on Object catch (error) {
    Diagnostics.log('history', 'legacy events move failed error=$error');
  }
}
