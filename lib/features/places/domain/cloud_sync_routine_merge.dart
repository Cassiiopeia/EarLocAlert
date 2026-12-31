import 'dart:convert';

import 'cloud_sync_document.dart';
import 'cloud_sync_merge_core.dart';
import 'place_routine.dart';
import 'place_routine_json.dart';

/// 루틴 병합 결과 (#394): 로컬에 저장·삭제할 것, Drive 에 쓸 항목, 새 장부, 변화 여부
class CloudSyncRoutineMergeResult {
  const CloudSyncRoutineMergeResult({
    required this.toSave,
    required this.toDelete,
    required this.mergedEntries,
    required this.ledger,
    required this.hasLocalChanges,
  });

  /// 원격이 이겨 로컬에 저장할 루틴 (새로 가져옴 포함)
  final List<PlaceRoutine> toSave;

  /// 원격 삭제가 이겨 로컬에서 지울 루틴 id
  final List<String> toDelete;

  /// Drive 에 쓸 전체 루틴 항목
  final List<CloudSyncRoutineEntry> mergedEntries;

  /// 병합 뒤 로컬 루틴 장부
  final List<SyncLedgerEntry> ledger;

  /// Drive 를 다시 써야 함 (로컬이 이긴 루틴 있음)
  final bool hasLocalChanges;

  /// 로컬이 바뀜 (저장·삭제 있음)
  bool get hasRemoteChanges => toSave.isNotEmpty || toDelete.isNotEmpty;
}

/// 루틴 동기화 병합 (#394): 규칙은 장소와 같음 ([CloudSyncMergeCore]), 상한 없음
abstract final class CloudSyncRoutineMerge {
  /// 루틴 내용 서명 (동기화 파일과 같은 필드 > id·생성 시각 제외)
  static String signatureOf(PlaceRoutine routine) => jsonEncode(
    PlaceRoutineJson.encode(routine, placeReferences: routine.placeIds),
  );

  /// 로컬 루틴 변화 감지. 장부에 없던 루틴은 [unknownRoutinesUpdatedAt] (기본 지금)
  static List<SyncLedgerEntry> trackLocal({
    required List<PlaceRoutine> routines,
    required List<SyncLedgerEntry> previous,
    required DateTime nowUtc,
    DateTime? unknownRoutinesUpdatedAt,
    DateTime? lastUploadedAtUtc,
  }) => CloudSyncMergeCore.trackLocal(
    signatureById: {
      for (final routine in routines) routine.id: signatureOf(routine),
    },
    previous: previous,
    nowUtc: nowUtc,
    unknownItemsUpdatedAt: unknownRoutinesUpdatedAt,
    lastUploadedAtUtc: lastUploadedAtUtc,
  );

  /// 로컬 장부·루틴 <-> 원격 루틴 항목 병합
  static CloudSyncRoutineMergeResult merge({
    required List<SyncLedgerEntry> local,
    required List<PlaceRoutine> localRoutines,
    required List<CloudSyncRoutineEntry> remote,
  }) {
    final routineById = {
      for (final routine in localRoutines) routine.id: routine,
    };
    final mergeResult = CloudSyncMergeCore.merge<CloudSyncRoutineEntry>(
      local: local,
      remote: remote,
      recordFromLocal: (mine) {
        final routine = routineById[mine.syncId];
        return CloudSyncRoutineEntry(
          syncId: mine.syncId,
          updatedAt: mine.updatedAt,
          isDeleted: mine.isDeleted || routine == null,
          routine: mine.isDeleted ? null : routine,
        );
      },
      signatureOfRecord: _signatureOfEntry,
    );
    return CloudSyncRoutineMergeResult(
      toSave: [for (final entry in mergeResult.imports) entry.routine!],
      toDelete: mergeResult.toDelete,
      mergedEntries: mergeResult.merged,
      ledger: [
        for (final entry in mergeResult.merged)
          CloudSyncMergeCore.ledgerFrom(entry, _signatureOfEntry),
      ],
      hasLocalChanges: mergeResult.hasLocalChanges,
    );
  }

  static String _signatureOfEntry(CloudSyncRoutineEntry entry) =>
      signatureOf(entry.routine!);
}
