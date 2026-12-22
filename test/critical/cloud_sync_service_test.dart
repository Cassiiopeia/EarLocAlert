import 'package:ear_loc_alert/core/domain/alert_direction.dart';
import 'package:ear_loc_alert/features/places/domain/alert_place.dart';
import 'package:ear_loc_alert/features/places/domain/cloud_sync.dart';
import 'package:ear_loc_alert/features/places/domain/cloud_sync_document.dart';
import 'package:ear_loc_alert/features/places/domain/cloud_sync_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'cloud_sync_fakes.dart';

// 동기화 흐름 (#330): 읽지 못한 채 쓰거나, 재설치 직후 빈 목록을 올리면 Drive 의 장소가 사라진다
void main() {
  final now = DateTime.utc(2026, 11, 5, 12);

  AlertPlace place(String id, {String name = 'Place'}) => AlertPlace(
    id: id,
    name: name,
    latitude: 37.5,
    longitude: 127,
    radiusMeters: 150,
    direction: AlertDirection.enter,
    createdAt: DateTime.utc(2026),
  );

  String remoteJson(List<AlertPlace> places, {DateTime? updatedAt}) =>
      CloudSyncDocument(
        updatedAt: updatedAt ?? DateTime.utc(2026, 11, 4),
        deviceLabel: 'Pixel 8',
        entries: [
          for (final localPlace in places)
            CloudSyncEntry(
              syncId: localPlace.id,
              updatedAt: updatedAt ?? DateTime.utc(2026, 11, 4),
              place: localPlace,
            ),
        ],
      ).toJson();

  late FakeCloudSyncAccount account;
  late FakeCloudSyncRemote remote;
  late MemoryCloudSyncStateStore store;
  late MemoryPlaceRepository repository;
  late MemoryPlaceRoutineRepository routineRepository;
  var isPro = true;

  CloudSyncService service() => CloudSyncService(
    account: account,
    remote: remote,
    store: store,
    repository: repository,
    routineRepository: routineRepository,
    isPro: () => isPro,
    nowUtc: () => now,
    maximumPlaces: () => 30,
    deviceLabel: 'Android',
  );

  setUp(() {
    account = FakeCloudSyncAccount();
    remote = FakeCloudSyncRemote();
    store = MemoryCloudSyncStateStore();
    repository = MemoryPlaceRepository();
    routineRepository = MemoryPlaceRoutineRepository();
    isPro = true;
  });

  test('read failure does not write', () async {
    store.email = 'user@gmail.com';
    store.isFirstReadDone = true;
    repository.places['a'] = place('a');
    remote.nextRead = const CloudSyncReadFailed('offline');

    final outcome = await service().sync(reason: 'test');

    expect(outcome, CloudSyncOutcome.readFailed);
    expect(remote.writes, isEmpty);
  });

  test(
    'empty local with remote places asks confirm and writes nothing',
    () async {
      remote.nextRead = CloudSyncReadFound(
        remoteJson([place('a'), place('b')]),
      );

      final connectResult = await service().connect();

      expect(connectResult, isA<CloudSyncConnectNeedsImport>());
      final needsImport = connectResult as CloudSyncConnectNeedsImport;
      expect(needsImport.remotePlaceCount, 2);
      expect(needsImport.deviceLabel, 'Pixel 8');
      expect(remote.writes, isEmpty);
      expect(repository.places, isEmpty);
      expect(store.email, 'user@gmail.com');
    },
  );

  test('empty local after merge never uploads', () async {
    store.email = 'user@gmail.com';
    store.isFirstReadDone = true;
    remote.nextRead = const CloudSyncReadEmpty();

    final outcome = await service().sync(reason: 'test');

    expect(outcome, CloudSyncOutcome.skippedEmpty);
    expect(remote.writes, isEmpty);
  });

  test('disconnect with deleteRemote clears drive and local state', () async {
    store.email = 'user@gmail.com';
    store.isFirstReadDone = true;

    await service().disconnect(deleteRemote: true);

    expect(remote.deleteAllCount, 1);
    expect(account.isSignedOut, isTrue);
    expect(store.email, isNull);
    expect(store.isFirstReadDone, isFalse);
  });
}
