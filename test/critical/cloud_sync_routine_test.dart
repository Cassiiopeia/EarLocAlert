import 'dart:convert';

import 'package:ear_loc_alert/core/domain/alert_direction.dart';
import 'package:ear_loc_alert/features/places/domain/alert_place.dart';
import 'package:ear_loc_alert/features/places/domain/cloud_sync.dart';
import 'package:ear_loc_alert/features/places/domain/cloud_sync_document.dart';
import 'package:ear_loc_alert/features/places/domain/cloud_sync_merge.dart';
import 'package:ear_loc_alert/features/places/domain/cloud_sync_routine_merge.dart';
import 'package:ear_loc_alert/features/places/domain/cloud_sync_service.dart';
import 'package:ear_loc_alert/features/places/domain/place_routine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'cloud_sync_fakes.dart';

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
    test('local only routine is uploaded', () {
      final mine = routine('r1');

      final mergeResult = CloudSyncRoutineMerge.merge(
        local: [ledgerOf(mine, now)],
        localRoutines: [mine],
        remote: const [],
      );

      expect(mergeResult.hasLocalChanges, isTrue);
      expect(mergeResult.mergedEntries.single.routine?.name, 'Commute');
      expect(mergeResult.toSave, isEmpty);
    });

    test('remote only routine is imported', () {
      final theirs = routine('r1', name: 'From phone');

      final mergeResult = CloudSyncRoutineMerge.merge(
        local: const [],
        localRoutines: const [],
        remote: [remoteOf(theirs, now)],
      );

      expect(mergeResult.toSave.single.name, 'From phone');
      expect(mergeResult.hasLocalChanges, isFalse);
      expect(mergeResult.ledger.single.syncId, 'r1');
    });

    test('newer remote edit wins over local', () {
      final mine = routine('r1', placeIds: ['a']);
      final theirs = routine('r1', placeIds: ['a', 'b']);

      final mergeResult = CloudSyncRoutineMerge.merge(
        local: [ledgerOf(mine, earlier)],
        localRoutines: [mine],
        remote: [remoteOf(theirs, later)],
      );

      expect(mergeResult.toSave.single.placeIds, ['a', 'b']);
      expect(mergeResult.hasLocalChanges, isFalse);
    });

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
    test('routines survive encode then decode', () {
      final json = CloudSyncDocument(
        updatedAt: now,
        deviceLabel: 'Android',
        entries: [
          CloudSyncEntry(syncId: 'a', updatedAt: now, place: place('a')),
        ],
        routineEntries: [
          remoteOf(routine('r1', placeIds: ['a', 'missing']), earlier),
          CloudSyncRoutineEntry(
            syncId: 'r2',
            updatedAt: later,
            isDeleted: true,
          ),
        ],
      ).toJson();

      final decoded = CloudSyncDocument.fromJson(json) as CloudSyncDecodedOk;

      final kept = decoded.document.routineEntries.first;
      expect(kept.syncId, 'r1');
      expect(kept.updatedAt, earlier);
      expect(kept.routine?.id, 'r1');
      expect(kept.routine?.placeIds, ['a', 'missing']);
      expect(kept.routine?.createdAt, DateTime.utc(2026, 10));
      expect(decoded.document.routineEntries.last.isDeleted, isTrue);
      expect(decoded.invalidCount, 0);
    });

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

    test('broken routine entry is dropped not fatal', () {
      final root =
          jsonDecode(
                CloudSyncDocument(
                  updatedAt: now,
                  deviceLabel: 'Android',
                  entries: const [],
                  routineEntries: [remoteOf(routine('r1'), now)],
                ).toJson(),
              )
              as Map<String, Object?>;
      (root['routines']! as List<Object?>).add({
        'syncId': 'r2',
        'updatedAt': now.toIso8601String(),
        'deleted': false,
        'routine': {'name': ''},
      });

      final decoded =
          CloudSyncDocument.fromJson(jsonEncode(root)) as CloudSyncDecodedOk;

      expect(decoded.document.routineEntries.single.syncId, 'r1');
      expect(decoded.invalidCount, 1);
    });
  });

  group('service', () {
    late FakeCloudSyncRemote remote;
    late MemoryCloudSyncStateStore store;
    late MemoryPlaceRepository repository;
    late MemoryPlaceRoutineRepository routineRepository;

    CloudSyncService service() => CloudSyncService(
      account: FakeCloudSyncAccount(),
      remote: remote,
      store: store,
      repository: repository,
      routineRepository: routineRepository,
      isPro: () => true,
      nowUtc: () => now,
      maximumPlaces: () => 30,
      deviceLabel: 'Android',
    );

    CloudSyncDocument lastWritten() =>
        (CloudSyncDocument.fromJson(remote.writes.last) as CloudSyncDecodedOk)
            .document;

    setUp(() {
      remote = FakeCloudSyncRemote();
      store = MemoryCloudSyncStateStore()
        ..email = 'user@gmail.com'
        ..isFirstReadDone = true;
      repository = MemoryPlaceRepository()..places['a'] = place('a');
      routineRepository = MemoryPlaceRoutineRepository();
    });

    test('local routine is written next to places', () async {
      routineRepository.routines['r1'] = routine('r1');

      final outcome = await service().sync(reason: 'test');

      expect(outcome, CloudSyncOutcome.synced);
      expect(lastWritten().placeCount, 1);
      expect(lastWritten().routineEntries.single.routine?.name, 'Commute');
      expect(store.routineEntries.single.syncId, 'r1');
    });

    test('remote routine is saved through the routine repository', () async {
      remote.nextRead = CloudSyncReadFound(
        CloudSyncDocument(
          updatedAt: earlier,
          deviceLabel: 'iPhone',
          entries: [
            CloudSyncEntry(syncId: 'a', updatedAt: earlier, place: place('a')),
          ],
          routineEntries: [remoteOf(routine('r9', name: 'Gym'), earlier)],
        ).toJson(),
      );

      final outcome = await service().sync(reason: 'test');

      expect(outcome, CloudSyncOutcome.synced);
      expect(routineRepository.routines['r9']?.name, 'Gym');
    });

    test('routine only change triggers a write', () async {
      await service().sync(reason: 'first');
      final writesBefore = remote.writes.length;
      routineRepository.routines['r1'] = routine('r1');

      final outcome = await service().sync(reason: 'routines_changed');

      expect(outcome, CloudSyncOutcome.synced);
      expect(remote.writes.length, writesBefore + 1);
      expect(lastWritten().routineEntries, hasLength(1));
    });

    test(
      'older app rewriting the file without routines does not delete them',
      () async {
        routineRepository.routines['r1'] = routine('r1');
        await service().sync(reason: 'first');
        // 옛 앱이 routines 없이 다시 씀
        final stripped = jsonDecode(remote.writes.last) as Map<String, Object?>
          ..remove('routines');
        remote.nextRead = CloudSyncReadFound(jsonEncode(stripped));

        final outcome = await service().sync(reason: 'resumed');

        expect(routineRepository.routines.keys, ['r1']);
        expect(outcome, CloudSyncOutcome.synced);
        expect(lastWritten().routineEntries.single.syncId, 'r1');
      },
    );

    test('routine deleted on another device is removed here', () async {
      routineRepository.routines['r1'] = routine('r1');
      await service().sync(reason: 'first');
      final document = lastWritten();
      remote.nextRead = CloudSyncReadFound(
        CloudSyncDocument(
          updatedAt: later,
          deviceLabel: 'iPhone',
          entries: document.entries,
          routineEntries: [
            CloudSyncRoutineEntry(
              syncId: 'r1',
              updatedAt: later,
              isDeleted: true,
            ),
          ],
        ).toJson(),
      );

      await service().sync(reason: 'resumed');

      expect(routineRepository.routines, isEmpty);
    });

    test('second sync with no change writes nothing', () async {
      routineRepository.routines['r1'] = routine('r1');
      await service().sync(reason: 'first');
      final writesBefore = remote.writes.length;

      final outcome = await service().sync(reason: 'again');

      expect(outcome, CloudSyncOutcome.unchanged);
      expect(remote.writes.length, writesBefore);
    });
  });
}
