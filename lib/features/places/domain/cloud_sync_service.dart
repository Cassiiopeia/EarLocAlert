import 'dart:async';

import '../../../core/diagnostics/diagnostics.dart';
import 'alert_place.dart';
import 'cloud_sync.dart';
import 'cloud_sync_document.dart';
import 'cloud_sync_merge.dart';
import 'cloud_sync_routine_merge.dart';
import 'place_repository.dart';
import 'place_routine.dart';

/// 동기화 결과: 맞춤, 바뀐 것 없음, 프로 아님, 연결 안 됨, 읽기·쓰기 실패, 새 파일 버전, 빈 목록이라 안 올림, 가져오기 확인 대기
enum CloudSyncOutcome {
  synced,
  unchanged,
  notPro,
  notConnected,
  readFailed,
  writeFailed,
  newerSchema,
  skippedEmpty,
  awaitingImport,
}

/// 연결 결과: 취소, 가져오기 확인 필요, 연결 후 동기화 결과
sealed class CloudSyncConnectResult {
  const CloudSyncConnectResult();
}

final class CloudSyncConnectCancelled extends CloudSyncConnectResult {
  const CloudSyncConnectCancelled();
}

/// 이 기기엔 장소가 없고 Drive 엔 있음 > 사용자에게 물음
final class CloudSyncConnectNeedsImport extends CloudSyncConnectResult {
  const CloudSyncConnectNeedsImport({
    required this.remotePlaceCount,
    required this.deviceLabel,
    required this.savedAtUtc,
  });

  final int remotePlaceCount;
  final String deviceLabel;
  final DateTime savedAtUtc;
}

final class CloudSyncConnectDone extends CloudSyncConnectResult {
  const CloudSyncConnectDone(this.outcome);

  final CloudSyncOutcome outcome;
}

/// 구글 드라이브 동기화 흐름 (#330): 프로 확인 > 연결 확인 > 읽기 > 변경 감지·병합 > 적용 > 쓰기
///
/// 읽지 못하면 쓰지 않음. 연결 끊기와 동기화는 겹치지 않음. 로컬 장소 0개면 올리지 않음. 첫 읽기 전엔 빈 기기에 묻고 기다림
class CloudSyncService {
  CloudSyncService({
    required this.account,
    required this.remote,
    required this.store,
    required this.repository,
    required this.routineRepository,
    required this.isPro,
    required this.nowUtc,
    required this.maximumPlaces,
    required this.deviceLabel,
  });

  final CloudSyncAccount account;
  final CloudSyncRemote remote;
  final CloudSyncStateStore store;
  final PlaceRepository repository;

  /// 루틴도 같은 파일로 맞춤 (#394)
  final PlaceRoutineRepository routineRepository;
  final bool Function() isPro;
  final DateTime Function() nowUtc;
  final int Function() maximumPlaces;

  /// 이 기기를 부르는 이름 (다른 기기의 가져오기 시트에 표시)
  final String deviceLabel;

  /// 진행 중 동기화 (겹쳐 돌면 장부가 엉킴 > 하나로 묶음)
  Future<CloudSyncOutcome>? _running;

  /// 진행 중 동기화 뒤에 한 번 더 돌 예약 (#468)
  Future<CloudSyncOutcome>? _followUp;

  /// 끊는 중: 새 동기화는 시작하지 않고, 진행 중인 것은 적용·쓰기 전에 멈춤
  bool _isDisconnecting = false;

  // 진행 중 동기화의 결과를 함께 쓰는 사유 (로컬 변화 없음)
  static const _joinableReasons = {'resumed', 'manual'};

  /// 동기화 1회. 겹친 호출: 진행 중 결과 공유, 로컬 변화 사유는 끝난 뒤 한 번 더
  Future<CloudSyncOutcome> sync({required String reason}) {
    if (_isDisconnecting) {
      return Future.value(CloudSyncOutcome.notConnected);
    }
    final running = _running;
    if (running != null) {
      if (_joinableReasons.contains(reason)) return running;
      return _followUp ??= running.then((_) {
        _followUp = null;
        return sync(reason: reason);
      });
    }
    final next = _syncOnce(reason).whenComplete(() => _running = null);
    _running = next;
    return next;
  }

  /// 연결: 로그인 > 원격 확인 (빈 기기 + 원격 장소 > 확인 요청) > 저장 > 동기화
  Future<CloudSyncConnectResult> connect() async {
    if (!isPro()) return const CloudSyncConnectDone(CloudSyncOutcome.notPro);
    final email = await account.signIn();
    if (email == null) return const CloudSyncConnectCancelled();
    final read = await remote.read();
    // 빈 기기의 첫 읽기 실패 > 연결하지 않음 (연결만 남으면 가져올지 다시 묻지 않음)
    if (read is CloudSyncReadFailed &&
        !await store.hasCompletedFirstRead() &&
        (await repository.findAll()).isEmpty) {
      await store.saveAccountEmail(null);
      await _signOutQuietly();
      Diagnostics.log('cloudsync', 'connect failed reason=first_read');
      return const CloudSyncConnectDone(CloudSyncOutcome.readFailed);
    }
    await store.saveAccountEmail(email);
    Diagnostics.log('cloudsync', 'connected account=${_domainOf(email)}');

    if (read is CloudSyncReadFound) {
      final decoded = CloudSyncDocument.fromJson(read.json);
      final localPlaces = await repository.findAll();
      if (decoded is CloudSyncDecodedOk &&
          decoded.document.placeCount > 0 &&
          localPlaces.isEmpty &&
          !await store.hasCompletedFirstRead()) {
        Diagnostics.log(
          'cloudsync',
          'import confirm needed remote_places=${decoded.document.placeCount}',
        );
        return CloudSyncConnectNeedsImport(
          remotePlaceCount: decoded.document.placeCount,
          deviceLabel: decoded.document.deviceLabel,
          savedAtUtc: decoded.document.updatedAt,
        );
      }
    }
    return CloudSyncConnectDone(await sync(reason: 'connected'));
  }

  /// 가져오기 확인 > 첫 읽기 완료로 표시 > 동기화 (빈 기기라 원격 장소를 전부 가져옴)
  Future<CloudSyncOutcome> confirmImport() async {
    await store.markFirstReadDone();
    Diagnostics.log('cloudsync', 'import confirmed');
    return sync(reason: 'import_confirmed');
  }

  /// 연결 끊기: 진행 중 동기화 대기 > Drive 삭제(선택) > 로그아웃 > 로컬 상태 지움 (장소는 그대로)
  ///
  /// Drive 삭제 실패 > 연결 유지, false, 끊는 동안 버린 동기화를 다시 돌림
  Future<bool> disconnect({required bool deleteRemote}) async {
    _isDisconnecting = true;
    var isDisconnected = false;
    try {
      // 진행 중인 쓰기가 삭제 뒤에 도착하지 않게
      await _running;
      if (deleteRemote && !await _deleteRemoteData()) {
        Diagnostics.log('cloudsync', 'disconnect stopped reason=delete_failed');
        return false;
      }
      // 로컬 상태 먼저 (로그아웃이 실패해도 끊김 > 지운 데이터를 다시 올리지 않음)
      await store.clear();
      isDisconnected = true;
      await _signOutQuietly();
      Diagnostics.log('cloudsync', 'disconnected delete_remote=$deleteRemote');
      return true;
    } finally {
      _isDisconnecting = false;
      if (!isDisconnected) unawaited(sync(reason: 'disconnect_failed'));
    }
  }

  /// Drive 삭제. 로그인이 만료됐으면 연결한 계정으로 다시 로그인한 뒤 삭제
  Future<bool> _deleteRemoteData() async {
    if (await account.authHeaders() == null) {
      final email = await account.signIn();
      if (email == null) return false;
      // 다른 계정 > 그 계정의 Drive 를 지우거나 그곳에 올리지 않게 되돌림
      if (email != await store.accountEmail()) {
        await _signOutQuietly();
        return false;
      }
    }
    return remote.deleteAll();
  }

  /// 로그아웃. 실패는 기록만 (연결 상태는 로컬 저장값이 정함)
  Future<void> _signOutQuietly() async {
    try {
      await account.signOut();
    } on Object catch (error) {
      Diagnostics.log('cloudsync', 'sign out failed error=$error');
    }
  }

  Future<CloudSyncOutcome> _syncOnce(String reason) async {
    try {
      final outcome = await _runSteps();
      Diagnostics.log(
        'cloudsync',
        'sync done reason=$reason result=${outcome.name}',
      );
      return outcome;
    } on Object catch (error) {
      // 동기화 실패가 앱을 멈추면 안 됨 > 기록만
      Diagnostics.log('cloudsync', 'sync error reason=$reason error=$error');
      // 앱이 살아 있으면 바로 정리 (그 뒤의 사용자 수정이 원격에 덮이지 않게)
      try {
        await _recoverInterruptedApply();
      } on Object catch (recoveryError) {
        Diagnostics.log('cloudsync', 'recovery failed error=$recoveryError');
      }
      return CloudSyncOutcome.writeFailed;
    }
  }

  Future<CloudSyncOutcome> _runSteps() async {
    // 검사 (프로, 연결)
    if (!isPro()) return CloudSyncOutcome.notPro;
    if (await store.accountEmail() == null) {
      return CloudSyncOutcome.notConnected;
    }

    await _recoverInterruptedApply();

    // 원격을 못 읽어도 수정·삭제 시각은 지금으로 남김
    await _recordLocalChanges();

    // 원격 읽기 (실패면 여기서 끝, 쓰지 않음)
    final read = await remote.read();
    if (_isDisconnecting) return CloudSyncOutcome.notConnected;
    final CloudSyncDocument? remoteDocument;
    switch (read) {
      case CloudSyncReadFailed():
        return CloudSyncOutcome.readFailed;
      case CloudSyncReadEmpty():
        remoteDocument = null;
      case CloudSyncReadFound(:final json):
        final decoded = CloudSyncDocument.fromJson(json);
        switch (decoded) {
          case CloudSyncDecodedFailure(error: CloudSyncDecodeError.newerSchema):
            return CloudSyncOutcome.newerSchema;
          case CloudSyncDecodedFailure(:final error):
            // 깨진 원격 파일은 덮어쓰지 않음 (사람이 확인할 기회를 남김)
            Diagnostics.log(
              'cloudsync',
              'remote unreadable error=${error.name}',
            );
            return CloudSyncOutcome.readFailed;
          case CloudSyncDecodedOk(:final document):
            remoteDocument = document;
        }
    }

    // 로컬 변화 감지 (첫 읽기 전·장부 유실이면 장부에 없는 장소는 시각 모름 > 원격이 이김)
    final now = nowUtc();
    final localPlaces = await repository.findAll();
    final isFirstRead = !await store.hasCompletedFirstRead();
    final ledger = await _trackPlaces(
      localPlaces,
      nowUtc: now,
      isFirstRead: isFirstRead,
    );

    // 재설치 보호: 첫 읽기 전 빈 기기 + 원격 장소 > 사용자 확인까지 대기
    if (isFirstRead &&
        localPlaces.isEmpty &&
        (remoteDocument?.placeCount ?? 0) > 0) {
      return CloudSyncOutcome.awaitingImport;
    }

    // 병합 > 적용
    final mergeResult = CloudSyncMerge.merge(
      local: ledger,
      localPlaces: localPlaces,
      remote: remoteDocument,
      maximumPlaces: maximumPlaces(),
    );
    // 적용 표시 > 장소 저장·삭제 > 장부 저장 > 표시 해제
    // (장소와 장부 중 어느 쪽을 먼저 저장해도 그 사이에서 끊기면 되살아나거나 사라짐)
    await store.saveApplyingIds({
      for (final place in mergeResult.toSave) place.id,
      ...mergeResult.toDelete,
    });
    await _apply(mergeResult);
    await store.saveLedger(mergeResult.ledger);
    // 루틴 (#394): 장소와 같은 규칙. 장소를 먼저 적용해 루틴이 가리킬 장소가 있게 함
    final routineMergeResult = await _mergeRoutines(
      remoteDocument: remoteDocument,
      now: now,
      isFirstRead: isFirstRead,
    );
    await store.markFirstReadDone();
    await store.saveApplyingIds(const {});

    // 쓰기 (로컬 장소 0개면 절대 올리지 않음)
    final placeCountAfter =
        localPlaces.length +
        mergeResult.toSave.length -
        mergeResult.toDelete.length;
    final shouldWrite =
        mergeResult.hasLocalChanges ||
        routineMergeResult.hasLocalChanges ||
        remoteDocument == null;
    if (shouldWrite && placeCountAfter <= 0) {
      return CloudSyncOutcome.skippedEmpty;
    }
    if (_isDisconnecting) return CloudSyncOutcome.notConnected;
    if (shouldWrite) {
      final document = CloudSyncDocument(
        updatedAt: now,
        deviceLabel: deviceLabel,
        entries: mergeResult.mergedEntries,
        routineEntries: routineMergeResult.mergedEntries,
      ).keepingUnreadableOf(remoteDocument);
      // 깨진 원본이 더 늦어 내 항목을 뺀 경우 등: Drive 와 같으면 쓰지 않음
      if (!document.hasSameEntriesAs(remoteDocument) &&
          !await remote.write(document.toJson())) {
        return CloudSyncOutcome.writeFailed;
      }
    }
    await store.saveLastSyncedAt(now);
    return shouldWrite ||
            mergeResult.hasRemoteChanges ||
            routineMergeResult.hasRemoteChanges
        ? CloudSyncOutcome.synced
        : CloudSyncOutcome.unchanged;
  }

  /// 로컬 수정·삭제를 지금 시각으로 장부에 저장 (첫 읽기 전엔 비교 기준이 없어 남기지 않음)
  Future<void> _recordLocalChanges() async {
    if (!await store.hasCompletedFirstRead()) return;
    final now = nowUtc();
    await store.saveLedger(
      await _trackPlaces(
        await repository.findAll(),
        nowUtc: now,
        isFirstRead: false,
      ),
    );
    await store.saveRoutineLedger(
      await _trackRoutines(
        await routineRepository.findAll(),
        nowUtc: now,
        isFirstRead: false,
      ),
    );
  }

  /// 장소 변화 감지. 첫 읽기 전·장부가 비었으면 장부에 없는 장소는 시각 모름 > 원격이 이김
  Future<List<SyncLedgerEntry>> _trackPlaces(
    List<AlertPlace> places, {
    required DateTime nowUtc,
    required bool isFirstRead,
  }) async {
    final previousLedger = await store.ledger();
    return CloudSyncMerge.trackLocal(
      places: places,
      previous: previousLedger,
      nowUtc: nowUtc,
      unknownPlacesUpdatedAt: isFirstRead || previousLedger.isEmpty
          ? CloudSyncMerge.unknownEditTime
          : null,
      lastUploadedAtUtc:
          await store.lastSyncedAtUtc() ?? CloudSyncMerge.unknownEditTime,
    );
  }

  /// 루틴 변화 감지 (#394): 장소와 같은 규칙
  Future<List<SyncLedgerEntry>> _trackRoutines(
    List<PlaceRoutine> routines, {
    required DateTime nowUtc,
    required bool isFirstRead,
  }) async {
    final previousLedger = await store.routineLedger();
    return CloudSyncRoutineMerge.trackLocal(
      routines: routines,
      previous: previousLedger,
      nowUtc: nowUtc,
      unknownRoutinesUpdatedAt: isFirstRead || previousLedger.isEmpty
          ? CloudSyncMerge.unknownEditTime
          : null,
      lastUploadedAtUtc:
          await store.lastSyncedAtUtc() ?? CloudSyncMerge.unknownEditTime,
    );
  }

  /// 적용이 끊겼으면: 그 항목의 시각을 가장 이른 값으로 장부에 저장 > 표시 해제
  ///
  /// 원격의 수정·삭제를 따름. 한 번만 하므로 그 뒤 사용자가 고친 것은 평소처럼 비교
  Future<void> _recoverInterruptedApply() async {
    final interrupted = await store.applyingIds();
    if (interrupted.isEmpty) return;
    final now = nowUtc();
    final isFirstRead = !await store.hasCompletedFirstRead();
    List<SyncLedgerEntry> distrust(List<SyncLedgerEntry> tracked) => [
      for (final entry in tracked)
        interrupted.contains(entry.syncId)
            ? SyncLedgerEntry(
                syncId: entry.syncId,
                signature: entry.signature,
                updatedAt: CloudSyncMerge.unknownEditTime,
                isDeleted: entry.isDeleted,
              )
            : entry,
    ];
    await store.saveLedger(
      distrust(
        await _trackPlaces(
          await repository.findAll(),
          nowUtc: now,
          isFirstRead: isFirstRead,
        ),
      ),
    );
    await store.saveRoutineLedger(
      distrust(
        await _trackRoutines(
          await routineRepository.findAll(),
          nowUtc: now,
          isFirstRead: isFirstRead,
        ),
      ),
    );
    await store.saveApplyingIds(const {});
    Diagnostics.log('cloudsync', 'interrupted apply recovered');
  }

  /// 루틴 병합 (#394): 변화 감지 > 병합 > 적용(저장, 삭제) > 장부 저장
  Future<CloudSyncRoutineMergeResult> _mergeRoutines({
    required CloudSyncDocument? remoteDocument,
    required DateTime now,
    required bool isFirstRead,
  }) async {
    final localRoutines = await routineRepository.findAll();
    final ledger = await _trackRoutines(
      localRoutines,
      nowUtc: now,
      isFirstRead: isFirstRead,
    );
    final routineMergeResult = CloudSyncRoutineMerge.merge(
      local: ledger,
      localRoutines: localRoutines,
      remote: remoteDocument?.routineEntries ?? const [],
    );
    await store.saveApplyingIds({
      for (final routine in routineMergeResult.toSave) routine.id,
      ...routineMergeResult.toDelete,
    });
    for (final routine in routineMergeResult.toSave) {
      await routineRepository.save(routine);
    }
    for (final routineId in routineMergeResult.toDelete) {
      await routineRepository.delete(routineId);
    }
    await store.saveRoutineLedger(routineMergeResult.ledger);
    Diagnostics.log(
      'cloudsync',
      'routine merge applied imported=${routineMergeResult.toSave.length} '
          'deleted=${routineMergeResult.toDelete.length} '
          'upload=${routineMergeResult.hasLocalChanges}',
    );
    return routineMergeResult;
  }

  /// 병합 결과 적용: 저장(가져옴·원격 수정) > 삭제. 저장소 경로라 지오펜스도 다시 맞춰짐
  Future<void> _apply(CloudSyncMergeResult mergeResult) async {
    for (final AlertPlace place in mergeResult.toSave) {
      await repository.save(place);
    }
    for (final id in mergeResult.toDelete) {
      await repository.delete(id);
    }
    Diagnostics.log(
      'cloudsync',
      'merge applied imported=${mergeResult.toSave.length} '
          'deleted=${mergeResult.toDelete.length} '
          'dropped_over_limit=${mergeResult.droppedOverLimit} '
          'upload=${mergeResult.hasLocalChanges}',
    );
  }

  /// 로그에는 계정 도메인만
  static String _domainOf(String email) {
    final at = email.indexOf('@');
    return at < 0 ? 'unknown' : email.substring(at + 1);
  }
}
