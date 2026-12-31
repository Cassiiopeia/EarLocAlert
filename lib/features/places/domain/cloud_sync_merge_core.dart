/// 로컬 변경 장부 한 줄 (#330): 항목별 내용 서명, 마지막 수정·삭제 시각
///
/// 테이블에 수정 시각이 없어 여기서 변화를 감지함 (서명이 바뀐 순간 = 수정)
class SyncLedgerEntry {
  const SyncLedgerEntry({
    required this.syncId,
    required this.signature,
    required this.updatedAt,
    this.isDeleted = false,
  });

  final String syncId;

  /// 항목 내용 서명. 삭제면 빈 문자열
  final String signature;
  final DateTime updatedAt;
  final bool isDeleted;
}

/// 동기화 파일 항목의 공통 비교 값 (장소, 루틴)
abstract interface class SyncRecord {
  String get syncId;

  /// 마지막 수정·삭제 시각 (UTC)
  DateTime get updatedAt;
  bool get isDeleted;
}

/// 한 종류 항목의 병합 결과: 원격에 쓸 전체, 로컬에 반영할 것, 로컬에서 지울 것
class SyncRecordMergeResult<R extends SyncRecord> {
  const SyncRecordMergeResult({
    required this.merged,
    required this.imports,
    required this.toDelete,
    required this.hasLocalChanges,
  });

  /// 원격 파일에 쓸 전체 항목
  final List<R> merged;

  /// 원격이 이겨 로컬에 저장할 항목 (새로 가져옴 포함, 삭제 표시 제외)
  final List<R> imports;

  /// 원격 삭제가 이겨 로컬에서 지울 id
  final List<String> toDelete;

  /// 원격을 다시 써야 함 (로컬이 이긴 항목 있음)
  final bool hasLocalChanges;
}

/// 동기화 병합 공통 규칙 (#330, #394): 항목 단위 최근 수정이 이김, 삭제는 표시로 비교
///
/// 장소와 루틴이 같이 씀. 항목별 차이(서명, 로컬 항목 만들기)는 호출부가 넘김
abstract final class CloudSyncMergeCore {
  /// 삭제 표시 보존 기간 (90일). 그 뒤엔 다른 기기의 옛 사본이 되살릴 수 있음
  static const tombstoneRetention = Duration(days: 90);

  /// 수정 시각을 모르는 항목의 시각 (가장 이른 값 > 원격의 수정·삭제가 항상 이김)
  static final unknownEditTime = DateTime.utc(1970);

  /// 로컬 변화 감지: 서명이 바뀐 항목 > 지금 시각, 사라진 항목 > 삭제 표시, 오래된 삭제 표시 제거
  ///
  /// [signatureById]: 지금 있는 항목 (넣은 순서 유지). 장부에 없던 항목은
  /// [unknownItemsUpdatedAt] (기본 지금)
  static List<SyncLedgerEntry> trackLocal({
    required Map<String, String> signatureById,
    required List<SyncLedgerEntry> previous,
    required DateTime nowUtc,
    DateTime? unknownItemsUpdatedAt,
    DateTime? lastUploadedAtUtc,
  }) {
    final previousById = {for (final entry in previous) entry.syncId: entry};
    final tracked = <SyncLedgerEntry>[];

    // 지금 있는 항목 (그대로면 시각 유지)
    for (final MapEntry(key: syncId, value: signature)
        in signatureById.entries) {
      final before = previousById.remove(syncId);
      final isUnchanged =
          before != null && !before.isDeleted && before.signature == signature;
      tracked.add(
        isUnchanged
            ? before
            : SyncLedgerEntry(
                syncId: syncId,
                signature: signature,
                updatedAt: before == null
                    ? (unknownItemsUpdatedAt ?? nowUtc)
                    : nowUtc,
              ),
      );
    }

    // 사라진 항목 (이미 삭제 표시면 보존 기간만 확인)
    for (final before in previousById.values) {
      if (before.isDeleted) {
        // 아직 못 올린 삭제 표시는 만료하지 않음 (버리면 원격 사본이 되살아남)
        final isExpired =
            (lastUploadedAtUtc ?? nowUtc).difference(before.updatedAt) >
            tombstoneRetention;
        if (!isExpired) tracked.add(before);
        continue;
      }
      tracked.add(
        SyncLedgerEntry(
          syncId: before.syncId,
          signature: '',
          updatedAt: nowUtc,
          isDeleted: true,
        ),
      );
    }
    return tracked;
  }

  /// 로컬 장부 <-> 원격 항목 병합
  ///
  /// [recordFromLocal]: 로컬이 이긴 장부 줄 > 파일 항목. [signatureOfRecord]: 삭제 아닌 항목의 서명
  static SyncRecordMergeResult<R> merge<R extends SyncRecord>({
    required List<SyncLedgerEntry> local,
    required List<R> remote,
    required R Function(SyncLedgerEntry mine) recordFromLocal,
    required String Function(R record) signatureOfRecord,
  }) {
    final localById = {for (final entry in local) entry.syncId: entry};
    final remoteById = {for (final record in remote) record.syncId: record};

    final merged = <R>[];
    final imports = <R>[];
    final toDelete = <String>[];
    var hasLocalChanges = false;

    for (final syncId in {...localById.keys, ...remoteById.keys}) {
      final mine = localById[syncId];
      final theirs = remoteById[syncId];

      // 한쪽에만 있음
      if (theirs == null) {
        merged.add(recordFromLocal(mine!));
        hasLocalChanges = true;
        continue;
      }
      if (mine == null) {
        merged.add(theirs);
        if (!theirs.isDeleted) imports.add(theirs);
        continue;
      }

      // 둘 다 있음: 늦은 쪽이 이김 (같으면 로컬)
      if (theirs.updatedAt.isAfter(mine.updatedAt)) {
        merged.add(theirs);
        if (theirs.isDeleted) {
          if (!mine.isDeleted) toDelete.add(syncId);
        } else if (mine.isDeleted ||
            mine.signature != signatureOfRecord(theirs)) {
          imports.add(theirs);
        }
        continue;
      }
      merged.add(recordFromLocal(mine));
      if (_differs(mine, theirs, signatureOfRecord)) hasLocalChanges = true;
    }

    return SyncRecordMergeResult(
      merged: merged,
      imports: imports,
      toDelete: toDelete,
      hasLocalChanges: hasLocalChanges,
    );
  }

  /// 파일 항목 > 장부 줄
  static SyncLedgerEntry ledgerFrom<R extends SyncRecord>(
    R record,
    String Function(R record) signatureOfRecord,
  ) => SyncLedgerEntry(
    syncId: record.syncId,
    signature: record.isDeleted ? '' : signatureOfRecord(record),
    updatedAt: record.updatedAt,
    isDeleted: record.isDeleted,
  );

  /// 로컬이 이긴 항목이 원격과 다른가 (시각·삭제 여부·내용)
  static bool _differs<R extends SyncRecord>(
    SyncLedgerEntry mine,
    R theirs,
    String Function(R record) signatureOfRecord,
  ) {
    if (mine.isDeleted != theirs.isDeleted) return true;
    if (!mine.updatedAt.isAtSameMomentAs(theirs.updatedAt)) return true;
    if (mine.isDeleted) return false;
    return mine.signature != signatureOfRecord(theirs);
  }
}
