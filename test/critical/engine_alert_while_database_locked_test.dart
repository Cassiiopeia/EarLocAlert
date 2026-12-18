// 업데이트 직후 DB 잠김으로 도착 알림이 하루 종일 빠진 사고(#425)의 재발 방지 점검.
// 열기 실패한 연결이 다음 쿼리에서 다시 열리는가 (DB 없이 알림이 나가는지는 alarm_snapshot_decision_test)
import 'dart:io';

import 'package:drift/native.dart';
import 'package:ear_loc_alert/core/database/app_database.dart';
import 'package:ear_loc_alert/core/database/reopening_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('열기 실패한 백그라운드 연결은 다음 쿼리에서 새로 열린다', () async {
    final directory = Directory.systemTemp.createTempSync('earloc_reopen_');
    addTearDown(() => directory.deleteSync(recursive: true));
    final databaseFile = File('${directory.path}/app.sqlite');
    // 표식 파일이 있으면 첫 열기만 잠김으로 실패 (설정은 백그라운드 isolate 에서 실행)
    final failOnceMarkerPath = '${directory.path}/fail_once';
    File(failOnceMarkerPath).writeAsStringSync('1');

    final database = AppDatabase.forTesting(
      ReopeningDatabase(
        () => NativeDatabase.createInBackground(
          databaseFile,
          setup: (Database connection) {
            final marker = File(failOnceMarkerPath);
            if (marker.existsSync()) {
              marker.deleteSync();
              throw SqliteException(261, 'database is locked');
            }
            configureDatabaseConnection(connection);
          },
        ),
        connectionLabel: 'test',
      ),
    );
    addTearDown(database.close);

    await expectLater(
      database.customSelect('SELECT 1').get(),
      throwsA(isA<Object>()),
    );
    final rows = await database.customSelect('SELECT 1 AS one').get();

    expect(rows.single.data['one'], 1);
  });
}
