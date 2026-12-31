import 'dart:convert';

import '../../../core/domain/alert_sound.dart';

import 'alert_place.dart';
import 'cloud_sync_document.dart';
import 'cloud_sync_merge_core.dart';
import 'place_backup.dart';

// 장부 줄은 공통 규칙 파일에 있음 (#394) — 이 파일을 import 하던 곳이 그대로 쓰게 다시 내보냄
export 'cloud_sync_merge_core.dart' show SyncLedgerEntry;

/// 병합 결과: 로컬에 저장·삭제할 것, Drive 에 쓸 항목, 새 장부, 변화 여부
class CloudSyncMergeResult {
  const CloudSyncMergeResult({
    required this.toSave,
    required this.toDelete,
    required this.mergedEntries,
    required this.ledger,
    required this.droppedOverLimit,
    required this.hasRemoteChanges,
    required this.hasLocalChanges,
  });

  /// 원격이 이겨 로컬에 저장할 장소 (새로 가져옴 포함)
  final List<AlertPlace> toSave;

  /// 원격 삭제가 이겨 로컬에서 지울 장소 id
  final List<String> toDelete;

  /// Drive 에 쓸 전체 항목 (상한으로 가져오지 않은 장소도 남김)
  final List<CloudSyncEntry> mergedEntries;

  /// 병합 뒤 로컬 장부
  final List<SyncLedgerEntry> ledger;

  /// 상한 때문에 가져오지 않은 장소 수
  final int droppedOverLimit;

  /// 로컬이 바뀜 (저장·삭제 있음)
  final bool hasRemoteChanges;

  /// Drive 를 다시 써야 함 (로컬이 이긴 항목 있음)
  final bool hasLocalChanges;
}

/// 장소 동기화 병합 (#330): 규칙은 [CloudSyncMergeCore], 여기는 장소 서명과 등록 상한
abstract final class CloudSyncMerge {
  /// 삭제 표시 보존 기간 (90일). 그 뒤엔 다른 기기의 옛 사본이 되살릴 수 있음
  static const tombstoneRetention = CloudSyncMergeCore.tombstoneRetention;

  /// 장소 내용 서명 (백업 파일과 같은 필드 > id·생성 시각 제외)
  static String signatureOf(AlertPlace place) =>
      jsonEncode(PlaceBackup.encodePlace(place));

  /// 수정 시각을 모르는 장소의 시각 (가장 이른 값 > 원격의 수정·삭제가 항상 이김)
  static final unknownEditTime = CloudSyncMergeCore.unknownEditTime;

  /// 로컬 변화 감지: 서명이 바뀐 장소 > 지금 시각, 사라진 장소 > 삭제 표시, 오래된 삭제 표시 제거
  ///
  /// 장부에 없던 장소는 [unknownPlacesUpdatedAt] (기본 지금). 재연결·장부 유실 직후엔
  /// [unknownEditTime] 을 넘겨 옛 사본이 다른 기기의 삭제·수정을 덮지 않게 함
  static List<SyncLedgerEntry> trackLocal({
    required List<AlertPlace> places,
    required List<SyncLedgerEntry> previous,
    required DateTime nowUtc,
    DateTime? unknownPlacesUpdatedAt,
    DateTime? lastUploadedAtUtc,
  }) => CloudSyncMergeCore.trackLocal(
    signatureById: {for (final place in places) place.id: signatureOf(place)},
    previous: previous,
    nowUtc: nowUtc,
    unknownItemsUpdatedAt: unknownPlacesUpdatedAt,
    lastUploadedAtUtc: lastUploadedAtUtc,
  );

  /// 로컬 장부·장소 <-> 원격 문서 병합. [remote] null = Drive 에 파일 없음
  static CloudSyncMergeResult merge({
    required List<SyncLedgerEntry> local,
    required List<AlertPlace> localPlaces,
    required CloudSyncDocument? remote,
    required int maximumPlaces,
  }) {
    final placeById = {for (final place in localPlaces) place.id: place};
    final mergeResult = CloudSyncMergeCore.merge<CloudSyncEntry>(
      local: local,
      remote: remote?.entries ?? const [],
      recordFromLocal: (mine) => _entryFromLocal(mine, placeById[mine.syncId]),
      signatureOfRecord: _signatureOfEntry,
    );
    final imports = mergeResult.imports;
    final toDelete = mergeResult.toDelete;

    // 상한: 이미 있는 장소의 수정은 항상 반영, 새 장소는 남은 자리만큼 최근 수정 순으로
    final edits = [
      for (final entry in imports)
        if (placeById.containsKey(entry.syncId)) entry,
    ];
    final additions = [
      for (final entry in imports)
        if (!placeById.containsKey(entry.syncId)) entry,
    ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final remainingSlots = maximumPlaces - (placeById.length - toDelete.length);
    final keptAdditions = additions.take(
      remainingSlots < 0 ? 0 : remainingSlots,
    );
    final toSave = [
      for (final entry in edits)
        _keepDeviceOnlyFields(
          local: placeById[entry.syncId]!,
          remote: entry.place!,
        ),
      for (final entry in keptAdditions) entry.place!,
    ];
    final droppedOverLimit = additions.length - keptAdditions.length;
    // 가져오지 않은 새 장소는 장부에 넣지 않음 (넣으면 다음 동기화가 삭제로 봄). Drive 에는 남김
    final skippedIds = {
      for (final entry in additions.skip(keptAdditions.length)) entry.syncId,
    };

    return CloudSyncMergeResult(
      toSave: toSave,
      toDelete: toDelete,
      mergedEntries: mergeResult.merged,
      ledger: [
        for (final entry in mergeResult.merged)
          if (!skippedIds.contains(entry.syncId))
            CloudSyncMergeCore.ledgerFrom(entry, _signatureOfEntry),
      ],
      droppedOverLimit: droppedOverLimit,
      hasRemoteChanges: toSave.isNotEmpty || toDelete.isNotEmpty,
      hasLocalChanges: mergeResult.hasLocalChanges,
    );
  }

  /// 원격 수정 적용 때 이 기기에만 있는 값 2개 유지
  ///
  /// - 사용자 음원(#465): 파일에는 기본음으로 실림(옛 버전 앱 포함) > 원격이 기본음이면 유지,
  ///   다른 내장음이면 일부러 바꾼 것이라 원격을 따름
  /// - "울려서 꺼짐" 표시(#470): 원격에서도 꺼진 상태일 때만 유지
  static AlertPlace _keepDeviceOnlyFields({
    required AlertPlace local,
    required AlertPlace remote,
  }) {
    final isCustomSoundKept =
        local.sound is CustomSoundRef && remote.sound == AlertSound.fallback;
    return remote.copyWith(
      sound: isCustomSoundKept ? local.sound : remote.sound,
      hasRung: local.hasRung && !remote.enabled,
    );
  }

  static CloudSyncEntry _entryFromLocal(
    SyncLedgerEntry entry,
    AlertPlace? place,
  ) => CloudSyncEntry(
    syncId: entry.syncId,
    updatedAt: entry.updatedAt,
    isDeleted: entry.isDeleted || place == null,
    place: entry.isDeleted ? null : place,
  );

  static String _signatureOfEntry(CloudSyncEntry entry) =>
      signatureOf(entry.place!);
}
