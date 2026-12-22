import 'package:ear_loc_alert/core/domain/alert_direction.dart';
import 'package:ear_loc_alert/features/places/domain/alert_place.dart';
import 'package:ear_loc_alert/features/places/domain/cloud_sync_document.dart';
import 'package:ear_loc_alert/features/places/domain/cloud_sync_merge.dart';
import 'package:flutter_test/flutter_test.dart';

// 동기화 병합 (#330): 지운 장소가 되살아나거나, 빈 목록이 좋은 데이터를 덮으면 장소가 사라진다
void main() {
  final t0 = DateTime.utc(2026, 11, 1);
  final t1 = DateTime.utc(2026, 11, 2);
  final t2 = DateTime.utc(2026, 11, 3);

  AlertPlace place(String id, {String name = 'Place', int radius = 150}) =>
      AlertPlace(
        id: id,
        name: name,
        latitude: 37.5,
        longitude: 127,
        radiusMeters: radius,
        direction: AlertDirection.enter,
        createdAt: t0,
      );

  SyncLedgerEntry ledgerOf(
    AlertPlace value,
    DateTime updatedAt, {
    bool isDeleted = false,
  }) => SyncLedgerEntry(
    syncId: value.id,
    signature: CloudSyncMerge.signatureOf(value),
    updatedAt: updatedAt,
    isDeleted: isDeleted,
  );

  CloudSyncDocument remoteOf(List<CloudSyncEntry> entries) =>
      CloudSyncDocument(updatedAt: t1, deviceLabel: 'other', entries: entries);

  group('trackLocal', () {
    test('removed place becomes tombstone at now', () {
      final before = [ledgerOf(place('a'), t0)];

      final after = CloudSyncMerge.trackLocal(
        places: const [],
        previous: before,
        nowUtc: t2,
      );

      expect(after.single.isDeleted, isTrue);
      expect(after.single.updatedAt, t2);
    });

    test('tombstones older than 90 days are pruned', () {
      final before = [ledgerOf(place('a'), t0, isDeleted: true)];

      final after = CloudSyncMerge.trackLocal(
        places: const [],
        previous: before,
        nowUtc: t0.add(const Duration(days: 91)),
      );

      expect(after, isEmpty);
    });
  });

  group('merge', () {
    test('local only is kept and uploaded', () {
      final home = place('a');
      final mergeResult = CloudSyncMerge.merge(
        local: [ledgerOf(home, t1)],
        localPlaces: [home],
        remote: remoteOf(const []),
        maximumPlaces: 30,
      );

      expect(mergeResult.toSave, isEmpty);
      expect(mergeResult.toDelete, isEmpty);
      expect(mergeResult.hasLocalChanges, isTrue);
      expect(mergeResult.mergedEntries.single.syncId, 'a');
    });

    test('remote only non deleted is imported', () {
      final office = place('b', name: 'Office');
      final mergeResult = CloudSyncMerge.merge(
        local: const [],
        localPlaces: const [],
        remote: remoteOf([
          CloudSyncEntry(syncId: 'b', updatedAt: t1, place: office),
        ]),
        maximumPlaces: 30,
      );

      expect(mergeResult.toSave.single.name, 'Office');
      expect(mergeResult.hasRemoteChanges, isTrue);
      expect(mergeResult.hasLocalChanges, isFalse);
    });

    test('both present newer updatedAt wins', () {
      final localHome = place('a', name: 'Local');
      final remoteHome = place('a', name: 'Remote');

      final remoteWins = CloudSyncMerge.merge(
        local: [ledgerOf(localHome, t0)],
        localPlaces: [localHome],
        remote: remoteOf([
          CloudSyncEntry(syncId: 'a', updatedAt: t1, place: remoteHome),
        ]),
        maximumPlaces: 30,
      );
      final localWins = CloudSyncMerge.merge(
        local: [ledgerOf(localHome, t2)],
        localPlaces: [localHome],
        remote: remoteOf([
          CloudSyncEntry(syncId: 'a', updatedAt: t1, place: remoteHome),
        ]),
        maximumPlaces: 30,
      );

      expect(remoteWins.toSave.single.name, 'Remote');
      expect(localWins.toSave, isEmpty);
      expect(localWins.mergedEntries.single.place?.name, 'Local');
      expect(localWins.hasLocalChanges, isTrue);
    });

    test('local tombstone newer than remote edit deletes', () {
      final home = place('a');
      final mergeResult = CloudSyncMerge.merge(
        local: [ledgerOf(home, t2, isDeleted: true)],
        localPlaces: const [],
        remote: remoteOf([
          CloudSyncEntry(syncId: 'a', updatedAt: t1, place: home),
        ]),
        maximumPlaces: 30,
      );

      expect(mergeResult.toSave, isEmpty);
      expect(mergeResult.mergedEntries.single.isDeleted, isTrue);
      expect(mergeResult.hasLocalChanges, isTrue);
    });

    test('remote edit newer than local tombstone revives', () {
      final home = place('a');
      final mergeResult = CloudSyncMerge.merge(
        local: [ledgerOf(home, t0, isDeleted: true)],
        localPlaces: const [],
        remote: remoteOf([
          CloudSyncEntry(syncId: 'a', updatedAt: t1, place: home),
        ]),
        maximumPlaces: 30,
      );

      expect(mergeResult.toSave.single.id, 'a');
    });
  });
}
