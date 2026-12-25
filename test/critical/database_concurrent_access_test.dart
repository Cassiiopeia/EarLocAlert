// 도착 알림이 DB 잠김으로 취소된 사고(#337)의 재발 방지 점검.
// 두 연결이 같은 파일에 동시에 쓰는 상황을 재현한다 — 몇 초 안에 끝나는 범위만.
import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:ear_loc_alert/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

/// 다른 isolate 에서 쓰기 잠금을 쥔다. 돌려준 함수에 부르면 그때부터 [holdMilliseconds] 뒤에 푼다.
/// 함수의 Future 는 잠금을 풀고 연결을 닫은 뒤에 끝남
///
/// 잠금을 푸는 때를 신호로 정함: 시간으로만 정하면 부하가 있을 때 시험이 넣기 전에 풀림
Future<Future<void> Function(int holdMilliseconds)> _holdWriteLockInOtherIsolate(
  String path,
) async {
  final messages = ReceivePort();
  final replies = StreamIterator<Object?>(messages);
  await Isolate.spawn((List<Object> args) {
    final sendPort = args[0] as SendPort;
    final commands = ReceivePort();
    final database = sqlite3.open(args[1] as String);
    configureDatabaseConnection(database);
    database.execute('BEGIN IMMEDIATE;');
    commands.listen((holdMilliseconds) {
      sleep(Duration(milliseconds: holdMilliseconds as int));
      database.execute('COMMIT;');
      database.dispose();
      commands.close();
      sendPort.send('released');
    });
    sendPort.send(commands.sendPort);
  }, [messages.sendPort, path]);
  await replies.moveNext();
  final commands = replies.current! as SendPort;
  return (holdMilliseconds) async {
    commands.send(holdMilliseconds);
    await replies.moveNext();
    messages.close();
  };
}

void main() {
  late Directory directory;
  late String path;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('earloc_db_lock_');
    path = '${directory.path}/lock.sqlite';
    final database = sqlite3.open(path);
    configureDatabaseConnection(database);
    database.execute('CREATE TABLE t (v INTEGER);');
    database.dispose();
  });

  tearDown(() => directory.deleteSync(recursive: true));

  test('다른 연결이 쓰기 잠금을 쥐어도 대기 설정이 있으면 쓰기가 성공한다', () async {
    final release = await _holdWriteLockInOtherIsolate(path);
    final database = sqlite3.open(path);
    configureDatabaseConnection(database);
    final stopwatch = Stopwatch()..start();
    final released = release(1500); // 보낸 뒤 1.5초 동안 잠겨 있음

    database.execute('INSERT INTO t VALUES (1);');

    expect(stopwatch.elapsedMilliseconds, greaterThan(500)); // 기다렸다 성공
    database.dispose();
    await released;
  });

  test('대조군: 대기 설정이 없으면 같은 상황에서 즉시 잠김 오류가 난다', () async {
    final release = await _holdWriteLockInOtherIsolate(path);
    final database = sqlite3.open(path); // configureDatabaseConnection 없음

    expect(
      () => database.execute('INSERT INTO t VALUES (1);'),
      throwsA(
        isA<SqliteException>().having(
          (error) => error.message,
          'message',
          contains('database is locked'),
        ),
      ),
    );
    database.dispose();
    await release(0); // 풀고 닫은 뒤에 폴더를 지움 (Windows)
  });
}
