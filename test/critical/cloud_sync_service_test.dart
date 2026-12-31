import 'dart:async';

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

  test('disconnect during sync does not bring the drive file back', () async {
    store.email = 'user@gmail.com';
    store.isFirstReadDone = true;
    repository.places['a'] = place('a');
    final gate = Completer<void>();
    remote.writeGate = gate.future;
    final shared = service();

    final running = shared.sync(reason: 'places_changed');
    await pumpEventQueue();
    final disconnecting = shared.disconnect(deleteRemote: true);
    await pumpEventQueue();
    gate.complete();
    await Future.wait([running, disconnecting]);

    expect(remote.nextRead, isA<CloudSyncReadEmpty>());
    expect(store.email, isNull);
    expect(store.entries, isEmpty);
    expect(store.isFirstReadDone, isFalse);
  });

  test('failed drive delete keeps the connection', () async {
    store.email = 'user@gmail.com';
    remote.shouldFailDelete = true;

    await service().disconnect(deleteRemote: true);

    expect(store.email, 'user@gmail.com');
    expect(account.isSignedOut, isFalse);
  });

  test('failed first read on an empty device does not connect', () async {
    remote.nextRead = const CloudSyncReadFailed('offline');

    await service().connect();

    expect(store.email, isNull);
  });

  test('offline edit does not override a later edit elsewhere', () async {
    store.email = 'user@gmail.com';
    store.isFirstReadDone = true;
    repository.places['a'] = place('a');
    var current = DateTime.utc(2026, 11, 5, 12);
    final shared = CloudSyncService(
      account: account,
      remote: remote,
      store: store,
      repository: repository,
      routineRepository: routineRepository,
      isPro: () => true,
      nowUtc: () => current,
      maximumPlaces: () => 30,
      deviceLabel: 'Android',
    );
    await shared.sync(reason: 'manual');

    // 13시 오프라인 수정 > 14시 다른 기기 수정 > 15시 온라인
    current = DateTime.utc(2026, 11, 5, 13);
    repository.places['a'] = place('a', name: 'Offline');
    remote.nextRead = const CloudSyncReadFailed('offline');
    await shared.sync(reason: 'places_changed');
    current = DateTime.utc(2026, 11, 5, 15);
    remote.nextRead = CloudSyncReadFound(
      remoteJson([
        place('a', name: 'Later'),
      ], updatedAt: DateTime.utc(2026, 11, 5, 14)),
    );
    await shared.sync(reason: 'resumed');

    expect(repository.places['a']!.name, 'Later');
  });

  test('delete not uploaded for 90 days still wins', () async {
    store.email = 'user@gmail.com';
    store.isFirstReadDone = true;
    repository.places['a'] = place('a');
    repository.places['b'] = place('b');
    var current = DateTime.utc(2026, 11, 5);
    final shared = CloudSyncService(
      account: account,
      remote: remote,
      store: store,
      repository: repository,
      routineRepository: routineRepository,
      isPro: () => true,
      nowUtc: () => current,
      maximumPlaces: () => 30,
      deviceLabel: 'Android',
    );
    await shared.sync(reason: 'manual');
    final uploaded = remote.nextRead;

    // 오프라인 삭제 > 100일 동안 읽기 실패 > 온라인
    repository.places.remove('a');
    remote.nextRead = const CloudSyncReadFailed('offline');
    await shared.sync(reason: 'places_changed');
    current = current.add(const Duration(days: 100));
    remote.nextRead = uploaded;
    await shared.sync(reason: 'resumed');

    expect(repository.places.keys, ['b']);
  });

  test('sign out failure after delete still disconnects', () async {
    store.email = 'user@gmail.com';
    store.isFirstReadDone = true;
    repository.places['a'] = place('a');
    account.shouldFailSignOut = true;
    final shared = service();

    await shared.disconnect(deleteRemote: true).catchError((_) => false);
    await shared.sync(reason: 'resumed');

    expect(store.email, isNull);
    expect(remote.writes, isEmpty);
  });

  test('change made during a failed disconnect is uploaded', () async {
    store.email = 'user@gmail.com';
    store.isFirstReadDone = true;
    repository.places['a'] = place('a');
    final gate = Completer<void>();
    remote
      ..shouldFailDelete = true
      ..deleteGate = gate.future;
    final shared = service();

    final disconnecting = shared.disconnect(deleteRemote: true);
    await pumpEventQueue();
    await shared.sync(reason: 'places_changed');
    gate.complete();
    await disconnecting;
    await pumpEventQueue();

    expect(remote.writes, hasLength(1));
  });
}
