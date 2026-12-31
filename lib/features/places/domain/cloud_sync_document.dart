import 'dart:convert';

import 'alert_place.dart';
import 'cloud_sync_merge_core.dart';
import 'place_backup.dart';
import 'place_routine.dart';
import 'place_routine_json.dart';

/// 동기화 파일 한 건 (#330): 고정 id, 수정 시각, 삭제 표시 (삭제면 장소 없음)
class CloudSyncEntry implements SyncRecord {
  const CloudSyncEntry({
    required this.syncId,
    required this.updatedAt,
    this.isDeleted = false,
    this.place,
  });

  /// 장소 id 그대로 (기기가 달라도 같은 장소를 알아봄)
  @override
  final String syncId;

  /// 마지막 수정·삭제 시각 (UTC)
  @override
  final DateTime updatedAt;
  @override
  final bool isDeleted;
  final AlertPlace? place;
}

/// 동기화 파일의 루틴 한 건 (#394): 고정 id, 수정 시각, 삭제 표시 (삭제면 루틴 없음)
///
/// 루틴의 장소 참조는 장소 id 그대로 (동기화는 장소 id 를 유지함)
class CloudSyncRoutineEntry implements SyncRecord {
  const CloudSyncRoutineEntry({
    required this.syncId,
    required this.updatedAt,
    this.isDeleted = false,
    this.routine,
  });

  /// 루틴 id 그대로
  @override
  final String syncId;
  @override
  final DateTime updatedAt;
  @override
  final bool isDeleted;
  final PlaceRoutine? routine;
}

/// Drive appDataFolder 의 `earlocalert-sync.json` 내용 (#330)
///
/// 장소 필드는 [PlaceBackup.encodePlace], 루틴 필드는 [PlaceRoutineJson] 과 같은 모양 (단일 원본)
class CloudSyncDocument {
  const CloudSyncDocument({
    required this.updatedAt,
    required this.deviceLabel,
    required this.entries,
    this.routineEntries = const [],
    this.unreadablePlaces = const [],
    this.unreadableRoutines = const [],
  });

  /// 우리 동기화 파일 표식
  static const formatName = 'earlocalert-sync';

  /// 지금 쓰고 읽는 모양의 버전
  static const schemaVersion = 1;

  // 루틴 영역 필드 (#394). 버전은 그대로 > 옛 앱은 건너뛰고 장소만 맞춤
  static const _routinesField = 'routines';

  /// Drive 파일 이름
  static const fileName = 'earlocalert-sync.json';

  final DateTime updatedAt;

  /// 마지막으로 쓴 기기 이름 (가져오기 시트에 표시)
  final String deviceLabel;
  final List<CloudSyncEntry> entries;

  /// 루틴 항목 (#394). 옛 앱이 쓴 파일에는 없음
  final List<CloudSyncRoutineEntry> routineEntries;

  /// 검증을 통과하지 못한 항목의 원본. 버리지 않고 다시 씀 (장소, 루틴)
  final List<Object?> unreadablePlaces;
  final List<Object?> unreadableRoutines;

  /// [remote] 의 읽지 못한 항목을 이어받음. 같은 id 는 더 늦은 쪽 하나만 남김
  CloudSyncDocument keepingUnreadableOf(CloudSyncDocument? remote) {
    if (remote == null) return this;
    final places = _settle(entries, remote.unreadablePlaces);
    final routines = _settle(routineEntries, remote.unreadableRoutines);
    return CloudSyncDocument(
      updatedAt: updatedAt,
      deviceLabel: deviceLabel,
      entries: places.entries,
      routineEntries: routines.entries,
      unreadablePlaces: places.unreadable,
      unreadableRoutines: routines.unreadable,
    );
  }

  /// 장소·루틴 항목이 [other] 와 같은가 (순서, 저장 시각, 기기 이름은 보지 않음)
  bool hasSameEntriesAs(CloudSyncDocument? other) =>
      other != null && _entryLines() == other._entryLines();

  String _entryLines() {
    final root = jsonDecode(toJson()) as Map<String, Object?>;
    return [
      for (final field in ['places', _routinesField])
        ((root[field]! as List<Object?>).map(jsonEncode).toList()..sort())
            .join(),
    ].join('|');
  }

  static ({List<E> entries, List<Object?> unreadable})
  _settle<E extends SyncRecord>(List<E> entries, List<Object?> unreadable) {
    final entryById = {for (final entry in entries) entry.syncId: entry};
    final kept = <Object?>[];
    for (final raw in unreadable) {
      final syncId = raw is Map<String, Object?> ? raw['syncId'] : null;
      final mine = entryById[syncId];
      if (mine == null) {
        // 이 기기 것이 없음 (또는 이미 원본을 남긴 id)
        kept.add(raw);
        continue;
      }
      final rawTime = _parseTime((raw as Map<String, Object?>)['updatedAt']);
      if (rawTime != null && rawTime.isAfter(mine.updatedAt)) {
        kept.add(raw);
        entryById.remove(syncId);
      }
    }
    return (
      entries: [
        for (final entry in entries)
          if (entryById.containsKey(entry.syncId)) entry,
      ],
      unreadable: kept,
    );
  }

  /// 살아 있는 장소 수 (삭제 표시 제외)
  int get placeCount => entries.where((entry) => !entry.isDeleted).length;

  String toJson() => jsonEncode({
    'format': formatName,
    'schemaVersion': schemaVersion,
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    'deviceLabel': deviceLabel,
    'places': [
      for (final entry in entries)
        {
          'syncId': entry.syncId,
          'updatedAt': entry.updatedAt.toUtc().toIso8601String(),
          'deleted': entry.isDeleted,
          if (!entry.isDeleted && entry.place != null)
            'place': {
              ...PlaceBackup.encodePlace(entry.place!),
              'createdAt': entry.place!.createdAt.toUtc().toIso8601String(),
            },
        },
      ...unreadablePlaces,
    ],
    _routinesField: [
      for (final entry in routineEntries)
        {
          'syncId': entry.syncId,
          'updatedAt': entry.updatedAt.toUtc().toIso8601String(),
          'deleted': entry.isDeleted,
          if (!entry.isDeleted && entry.routine != null)
            'routine': {
              ...PlaceRoutineJson.encode(
                entry.routine!,
                placeReferences: entry.routine!.placeIds,
              ),
              'createdAt': entry.routine!.createdAt.toUtc().toIso8601String(),
            },
        },
      ...unreadableRoutines,
    ],
  });

  /// 파일 내용 읽기. 던지지 않음: 깨진 파일은 실패, 깨진 항목은 원본을 따로 둠
  static CloudSyncDecoded fromJson(String raw) {
    final Object? root;
    try {
      root = jsonDecode(raw);
    } on FormatException {
      return const CloudSyncDecodedFailure(CloudSyncDecodeError.notJson);
    }
    if (root is! Map<String, Object?> || root['format'] != formatName) {
      return const CloudSyncDecodedFailure(CloudSyncDecodeError.notSyncFile);
    }
    final version = root['schemaVersion'];
    final list = root['places'];
    final updatedAt = _parseTime(root['updatedAt']);
    if (version is! int || list is! List<Object?> || updatedAt == null) {
      return const CloudSyncDecodedFailure(CloudSyncDecodeError.notSyncFile);
    }
    // 새 버전 파일은 모르는 필드가 있을 수 있음 > 잘못 덮어쓰느니 손대지 않음
    if (version > schemaVersion) {
      return const CloudSyncDecodedFailure(CloudSyncDecodeError.newerSchema);
    }

    final entries = <CloudSyncEntry>[];
    final unreadablePlaces = <Object?>[];
    final unreadableRoutines = <Object?>[];
    for (final entryJson in list) {
      final entry = _decodeEntry(entryJson);
      if (entry == null) {
        unreadablePlaces.add(entryJson);
      } else {
        entries.add(entry);
      }
    }
    // 루틴 영역 (#394): 없으면 빈 목록, 깨진 항목은 원본을 따로 둠
    final routineEntries = <CloudSyncRoutineEntry>[];
    final rawRoutines = root[_routinesField];
    if (rawRoutines is List<Object?>) {
      for (final entryJson in rawRoutines) {
        final entry = _decodeRoutineEntry(entryJson);
        if (entry == null) {
          unreadableRoutines.add(entryJson);
        } else {
          routineEntries.add(entry);
        }
      }
    }
    return CloudSyncDecodedOk(
      CloudSyncDocument(
        updatedAt: updatedAt,
        deviceLabel: root['deviceLabel'] is String
            ? root['deviceLabel'] as String
            : '',
        entries: entries,
        routineEntries: routineEntries,
        unreadablePlaces: unreadablePlaces,
        unreadableRoutines: unreadableRoutines,
      ),
      invalidCount: unreadablePlaces.length + unreadableRoutines.length,
    );
  }

  /// 루틴 항목 하나: 필수값(syncId, 시각) 확인 > 삭제면 표시만 > 아니면 루틴 필드 검증
  static CloudSyncRoutineEntry? _decodeRoutineEntry(Object? item) {
    if (item is! Map<String, Object?>) return null;
    final syncId = item['syncId'];
    final updatedAt = _parseTime(item['updatedAt']);
    if (syncId is! String || syncId.isEmpty || updatedAt == null) return null;
    if (item['deleted'] == true) {
      return CloudSyncRoutineEntry(
        syncId: syncId,
        updatedAt: updatedAt,
        isDeleted: true,
      );
    }
    final rawRoutine = item['routine'];
    final fields = PlaceRoutineJson.decode(rawRoutine);
    if (fields == null) return null;
    return CloudSyncRoutineEntry(
      syncId: syncId,
      updatedAt: updatedAt,
      routine: PlaceRoutine(
        id: syncId,
        name: fields.name,
        placeIds: fields.placeReferences,
        isExclusive: fields.isExclusive,
        createdAt:
            _parseTime((rawRoutine as Map<String, Object?>)['createdAt']) ??
            updatedAt,
      ),
    );
  }

  /// 항목 하나: 필수값(syncId, 시각) 확인 > 삭제면 표시만 > 아니면 장소 검증
  static CloudSyncEntry? _decodeEntry(Object? item) {
    if (item is! Map<String, Object?>) return null;
    final syncId = item['syncId'];
    final updatedAt = _parseTime(item['updatedAt']);
    if (syncId is! String || syncId.isEmpty || updatedAt == null) return null;
    if (item['deleted'] == true) {
      return CloudSyncEntry(
        syncId: syncId,
        updatedAt: updatedAt,
        isDeleted: true,
      );
    }
    final rawPlace = item['place'];
    if (rawPlace is! Map<String, Object?>) return null;
    final place = PlaceBackup.decodePlace(
      rawPlace,
      id: syncId,
      createdAt: _parseTime(rawPlace['createdAt']) ?? updatedAt,
    );
    if (place == null) return null;
    return CloudSyncEntry(syncId: syncId, updatedAt: updatedAt, place: place);
  }

  static DateTime? _parseTime(Object? value) =>
      value is String ? DateTime.tryParse(value)?.toUtc() : null;
}

/// 읽기 실패 3가지: JSON 아님, 우리 파일 아님, 이 앱보다 새 버전
enum CloudSyncDecodeError { notJson, notSyncFile, newerSchema }

sealed class CloudSyncDecoded {
  const CloudSyncDecoded();
}

final class CloudSyncDecodedOk extends CloudSyncDecoded {
  const CloudSyncDecodedOk(this.document, {this.invalidCount = 0});

  final CloudSyncDocument document;

  /// 검증을 통과하지 못해 건너뛴 항목 수
  final int invalidCount;
}

final class CloudSyncDecodedFailure extends CloudSyncDecoded {
  const CloudSyncDecodedFailure(this.error);

  final CloudSyncDecodeError error;
}
