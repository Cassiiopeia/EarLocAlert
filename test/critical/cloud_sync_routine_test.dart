import 'dart:convert';

import 'package:ear_loc_alert/core/domain/alert_direction.dart';
import 'package:ear_loc_alert/features/places/domain/alert_place.dart';
import 'package:ear_loc_alert/features/places/domain/cloud_sync_document.dart';
import 'package:ear_loc_alert/features/places/domain/cloud_sync_merge.dart';
import 'package:ear_loc_alert/features/places/domain/cloud_sync_routine_merge.dart';
import 'package:ear_loc_alert/features/places/domain/place_routine.dart';
import 'package:flutter_test/flutter_test.dart';

// 루틴 동기화 (#394): 장소와 같은 파일에 실린다. 병합이 틀리거나 옛 앱이 파일을 다시 쓰면
// 다른 기기의 루틴이 조용히 사라진다
void main() {
  final now = DateTime.utc(2026, 11, 26, 12);
  final earlier = DateTime.utc(2026, 11, 25);
  final later = DateTime.utc(2026, 11, 27);

  AlertPlace place(String id) => AlertPlace(
    id: id,
    name: 'Place $id',
    latitude: 37.5,
    longitude: 127,
    radiusMeters: 150,
    direction: AlertDirection.enter,
    createdAt: DateTime.utc(2026),
  );

  PlaceRoutine routine(
    String id, {
    String name = 'Commute',
    List<String> placeIds = const ['a'],
  }) => PlaceRoutine(
    id: id,
    name: name,
    placeIds: placeIds,
    isExclusive: false,
    createdAt: DateTime.utc(2026, 10),
  );

  SyncLedgerEntry ledgerOf(PlaceRoutine item, DateTime updatedAt) =>
      SyncLedgerEntry(
        syncId: item.id,
        signature: CloudSyncRoutineMerge.signatureOf(item),
        updatedAt: updatedAt,
      );

  CloudSyncRoutineEntry remoteOf(PlaceRoutine item, DateTime updatedAt) =>
      CloudSyncRoutineEntry(
        syncId: item.id,
        updatedAt: updatedAt,
        routine: item,
      );

  group('merge', () {
    test('newer local edit wins over remote', () {
      final mine = routine('r1', placeIds: ['a', 'b']);
      final theirs = routine('r1', placeIds: ['a']);

      final mergeResult = CloudSyncRoutineMerge.merge(
        local: [ledgerOf(mine, later)],
        localRoutines: [mine],
        remote: [remoteOf(theirs, earlier)],
      );

      expect(mergeResult.toSave, isEmpty);
      expect(mergeResult.hasLocalChanges, isTrue);
      expect(mergeResult.mergedEntries.single.routine?.placeIds, ['a', 'b']);
    });

    test('newer remote delete removes the local routine', () {
      final mine = routine('r1');

      final mergeResult = CloudSyncRoutineMerge.merge(
        local: [ledgerOf(mine, earlier)],
        localRoutines: [mine],
        remote: [
          CloudSyncRoutineEntry(
            syncId: 'r1',
            updatedAt: later,
            isDeleted: true,
          ),
        ],
      );

      expect(mergeResult.toDelete, ['r1']);
      expect(mergeResult.ledger.single.isDeleted, isTrue);
    });

    test('routine deleted locally becomes a tombstone', () {
      final gone = routine('r1');

      final ledger = CloudSyncRoutineMerge.trackLocal(
        routines: const [],
        previous: [ledgerOf(gone, earlier)],
        nowUtc: now,
      );
      final mergeResult = CloudSyncRoutineMerge.merge(
        local: ledger,
        localRoutines: const [],
        remote: [remoteOf(gone, earlier)],
      );

      expect(mergeResult.mergedEntries.single.isDeleted, isTrue);
      expect(mergeResult.hasLocalChanges, isTrue);
      expect(mergeResult.toSave, isEmpty);
    });
  });

  group('document', () {
    test('file written by an older app has no routines and still reads', () {
      final root =
          jsonDecode(
                  CloudSyncDocument(
                    updatedAt: now,
                    deviceLabel: 'Old',
                    entries: [
                      CloudSyncEntry(
                        syncId: 'a',
                        updatedAt: now,
                        place: place('a'),
                      ),
                    ],
                  ).toJson(),
                )
                as Map<String, Object?>
            ..remove('routines');

      final decoded =
          CloudSyncDocument.fromJson(jsonEncode(root)) as CloudSyncDecodedOk;

      expect(decoded.document.placeCount, 1);
      expect(decoded.document.routineEntries, isEmpty);
    });
  });
}
