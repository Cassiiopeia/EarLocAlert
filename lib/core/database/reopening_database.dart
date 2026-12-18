import 'dart:async';

import 'package:drift/backends.dart';
import 'package:drift/drift.dart';

import '../diagnostics/diagnostics.dart';

/// 열기 실패를 붙잡지 않는 연결: 실패한 연결은 버리고 다음 호출에서 새로 연다 (#425)
///
/// drift 백그라운드 연결(`createInBackground`)은 첫 열기 실패를 캐시해
/// 연결이 살아 있는 동안 모든 쿼리가 같은 오류로 끝난다.
class ReopeningDatabase extends QueryExecutor {
  /// [openExecutor]: 호출마다 새 연결 생성, [connectionLabel]: 로그용 연결 이름
  ReopeningDatabase(this._openExecutor, {required this.connectionLabel});

  final QueryExecutor Function() _openExecutor;
  final String connectionLabel;

  QueryExecutor? _executor;

  /// 열기 실패 후 다시 연 횟수 (로그용)
  int _reopenCount = 0;

  QueryExecutor get _openedExecutor {
    final executor = _executor;
    if (executor == null) {
      throw StateError('ensureOpen() must succeed before running statements');
    }
    return executor;
  }

  @override
  SqlDialect get dialect => SqlDialect.sqlite;

  @override
  Future<bool> ensureOpen(QueryExecutorUser user) async {
    final executor = _executor ??= _openExecutor();
    try {
      return await executor.ensureOpen(user);
    } on Object catch (error) {
      // 동시 호출 중 다른 쪽이 이미 버렸으면 그대로 둠
      if (identical(_executor, executor)) {
        _executor = null;
        _reopenCount++;
        Diagnostics.log(
          'db',
          'open failed label=$connectionLabel reopen_next_call=true '
              'failures=$_reopenCount error=$error',
        );
        unawaited(_closeQuietly(executor));
      }
      rethrow;
    }
  }

  /// 실패한 연결 정리 (백그라운드 isolate 종료, 실패해도 기록만)
  Future<void> _closeQuietly(QueryExecutor executor) async {
    try {
      await executor.close();
    } on Object catch (error) {
      Diagnostics.log(
        'db',
        'failed connection close error label=$connectionLabel error=$error',
      );
    }
  }

  @override
  Future<List<Map<String, Object?>>> runSelect(
    String statement,
    List<Object?> args,
  ) => _openedExecutor.runSelect(statement, args);

  @override
  Future<int> runInsert(String statement, List<Object?> args) =>
      _openedExecutor.runInsert(statement, args);

  @override
  Future<int> runUpdate(String statement, List<Object?> args) =>
      _openedExecutor.runUpdate(statement, args);

  @override
  Future<int> runDelete(String statement, List<Object?> args) =>
      _openedExecutor.runDelete(statement, args);

  @override
  Future<void> runCustom(String statement, [List<Object?>? args]) =>
      _openedExecutor.runCustom(statement, args);

  @override
  Future<void> runBatched(BatchedStatements statements) =>
      _openedExecutor.runBatched(statements);

  @override
  TransactionExecutor beginTransaction() => _openedExecutor.beginTransaction();

  @override
  QueryExecutor beginExclusive() => _openedExecutor.beginExclusive();

  @override
  Future<void> close() async {
    final executor = _executor;
    _executor = null;
    await executor?.close();
  }
}
