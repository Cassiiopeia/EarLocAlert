import 'dart:async';
import 'dart:convert';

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

  // 두 기기가 Drive 파일 하나를 주고받음: 순서 바뀜, 동시 쓰기, 오프라인, 쓰기 끊김, 깨진 파일
  test('two devices never lose or revive a place', () async {
    var current = DateTime.utc(2027);
    void later() => current = current.add(const Duration(hours: 1));
    final first = _Device(remote, () => current);
    final second = _Device(remote, () => current);
    String view(_Device device) {
      final names = [
        for (final saved in device.repository.places.values)
          '${saved.id}:${saved.name}',
      ]..sort();
      return names.join(',');
    }

    void expectBoth(String expected, String reason) {
      expect(view(first), expected, reason: '$reason (first)');
      expect(view(second), expected, reason: '$reason (second)');
    }

    for (final id in ['a', 'b', 'k']) {
      first.repository.places[id] = place(id, name: '1');
    }
    await first.sync();
    later();
    await second.service.connect();
    await second.service.confirmImport();
    later();
    expectBoth('a:1,b:1,k:1', 'import');

    // 순서 바뀜: 나중에 고친 쪽이 먼저 올림
    first.repository.places['c'] = place('c', name: '1');
    later();
    second.repository.places['d'] = place('d', name: '1');
    await second.sync();
    later();
    await first.sync();
    later();
    await second.sync();
    later();
    expectBoth('a:1,b:1,c:1,d:1,k:1', 'order');

    // 동시 쓰기: 둘 다 같은 파일을 읽고 둘째가 첫째의 결과를 덮음
    final before = remote.nextRead;
    first.repository.places.remove('a');
    first.repository.places['e'] = place('e', name: '1');
    second.repository.places['b'] = place('b', name: '2');
    await first.sync();
    remote.nextRead = before;
    later();
    await second.sync();
    for (final device in [first, second, first]) {
      later();
      await device.sync();
    }
    expectBoth('b:2,c:1,d:1,e:1,k:1', 'race');

    // 올리는 중 끊김 > 다음 동기화에서 올림
    first.repository.places.remove('c');
    first.repository.places['f'] = place('f', name: '1');
    remote.shouldFailWrite = true;
    expect(await first.sync(), CloudSyncOutcome.writeFailed);
    later();
    remote.shouldFailWrite = false;
    await first.sync();
    later();
    await second.sync();
    later();
    expectBoth('b:2,d:1,e:1,f:1,k:1', 'write failure');

    // 오프라인에서 각각 고친 뒤 합치기 (삭제 < 더 늦은 수정 > 수정이 이김)
    final online = remote.nextRead;
    remote.nextRead = const CloudSyncReadFailed('offline');
    first.repository.places.remove('d');
    first.repository.places.remove('e');
    await first.sync();
    later();
    second.repository.places['e'] = place('e', name: '2');
    await second.sync();
    later();
    remote.nextRead = online;
    for (final device in [first, second, first]) {
      await device.sync();
      later();
    }
    expectBoth('b:2,e:2,f:1,k:1', 'offline');

    // 깨진 파일: 읽기 실패, 쓰지 않음, 장소 그대로
    for (final broken in ['', '{"format":', '{"format":"other"}']) {
      remote.nextRead = CloudSyncReadFound(broken);
      final writeCount = remote.writes.length;
      expect(await first.sync(), CloudSyncOutcome.readFailed);
      expect(remote.writes.length, writeCount);
      expectBoth('b:2,e:2,f:1,k:1', 'broken file');
    }

    // 적용 도중 끊김, 일부 항목만 깨짐 (각각 새 기기·새 파일로)
    await _expectInterruptedApplySafe(() => current, later, place);
    await _expectUnreadableEntriesKept(() => current, later, place);
  });
}

/// 시험용 기기 한 대: 저장소·장부는 따로, Drive 는 공유
class _Device {
  _Device(FakeCloudSyncRemote remote, DateTime Function() nowUtc) {
    service = CloudSyncService(
      account: FakeCloudSyncAccount(),
      remote: remote,
      store: store,
      repository: repository,
      routineRepository: MemoryPlaceRoutineRepository(),
      isPro: () => true,
      nowUtc: nowUtc,
      maximumPlaces: () => 30,
      deviceLabel: 'Android',
    );
  }

  final repository = MemoryPlaceRepository();
  final store = MemoryCloudSyncStateStore()..email = 'user@gmail.com';
  late final CloudSyncService service;

  Future<CloudSyncOutcome> sync() => service.sync(reason: 'resumed');
}

typedef _PlaceOf = AlertPlace Function(String id, {String name});

/// 적용 도중 끊는 지점 4곳 > 다른 기기의 삭제·되살림이 그대로 남음
Future<void> _expectInterruptedApplySafe(
  DateTime Function() nowUtc,
  void Function() later,
  _PlaceOf place,
) async {
  final cuts = <String, void Function(_Device)>{
    'before first save': (device) => device.repository.remainingChanges = 0,
    'between saves': (device) => device.repository.remainingChanges = 1,
    'before ledger': (device) => device.store.shouldFailSaveLedger = true,
    'before clear': (device) => device.store.shouldFailClearApplying = true,
  };
  void heal(_Device device) {
    device.repository.remainingChanges = null;
    device.store
      ..shouldFailSaveLedger = false
      ..shouldFailClearApplying = false;
  }

  for (final MapEntry(key: cut, value: interrupt) in cuts.entries) {
    final remote = FakeCloudSyncRemote();
    final first = _Device(remote, nowUtc);
    final second = _Device(remote, nowUtc);
    first.repository.places['k'] = place('k');
    await first.sync();
    later();
    await second.service.connect();
    await second.service.confirmImport();
    later();
    first.repository.places['n1'] = place('n1');
    first.repository.places['n2'] = place('n2');
    await first.sync();
    later();

    // 가져오다 끊김 > 다른 기기에서 둘 다 삭제 > 다시 동기화
    interrupt(second);
    await second.sync();
    heal(second);
    later();
    first.repository.places
      ..remove('n1')
      ..remove('n2');
    await first.sync();
    for (final device in [second, first, second]) {
      later();
      await device.sync();
    }
    expect(first.repository.places.keys, ['k'], reason: 'import $cut');
    expect(second.repository.places.keys, ['k'], reason: 'import $cut');

    // 원격 삭제를 적용하다 끊김 > 다른 기기에서 되살림 > 다시 동기화
    first.repository.places['r'] = place('r');
    await first.sync();
    later();
    await second.sync();
    later();
    first.repository.places.remove('r');
    await first.sync();
    later();
    interrupt(second);
    await second.sync();
    heal(second);
    later();
    first.repository.places['r'] = place('r', name: 'again');
    await first.sync();
    for (final device in [second, first]) {
      later();
      await device.sync();
    }
    expect(first.repository.places['r']?.name, 'again', reason: 'delete $cut');
    expect(second.repository.places['r']?.name, 'again', reason: 'delete $cut');
  }

  // 끊긴 뒤에 사용자가 한 수정은 남음
  final remote = FakeCloudSyncRemote();
  final first = _Device(remote, nowUtc);
  final second = _Device(remote, nowUtc);
  first.repository.places['k'] = place('k');
  await first.sync();
  later();
  await second.service.connect();
  await second.service.confirmImport();
  later();
  first.repository.places['n1'] = place('n1');
  first.repository.places['n2'] = place('n2');
  await first.sync();
  later();
  second.repository.remainingChanges = 1;
  await second.sync();
  heal(second);
  later();
  final uploaded = remote.nextRead;
  remote.nextRead = const CloudSyncReadFailed('offline');
  final imported = second.repository.places.keys.firstWhere((id) => id != 'k');
  second.repository.places[imported] = place(imported, name: 'mine');
  await second.sync();
  later();
  remote.nextRead = uploaded;
  await second.sync();
  expect(
    second.repository.places[imported]?.name,
    'mine',
    reason: 'later edit',
  );
}

/// 읽지 못한 항목은 원본 그대로 남고, 읽을 수 있는 장소는 계속 가져옴
Future<void> _expectUnreadableEntriesKept(
  DateTime Function() nowUtc,
  void Function() later,
  _PlaceOf place,
) async {
  final remote = FakeCloudSyncRemote();
  final first = _Device(remote, nowUtc);
  final second = _Device(remote, nowUtc);
  first.repository.places['k'] = place('k');
  first.repository.places['held'] = place('held');
  await first.sync();
  later();
  await second.service.connect();
  await second.service.confirmImport();
  later();

  // 아무도 없는 항목 1개, 첫 기기가 가진 항목의 더 새로운 깨진 판 1개
  final json =
      jsonDecode((remote.nextRead as CloudSyncReadFound).json)
          as Map<String, Object?>;
  final lonely = {
    'syncId': 'lonely',
    'updatedAt': nowUtc().toIso8601String(),
    'deleted': false,
    'place': {'name': 'no coordinates'},
  };
  final newerHeld = {
    'syncId': 'held',
    'updatedAt': nowUtc().toIso8601String(),
    'deleted': false,
    'place': {'name': 'future shape'},
  };
  final places = (json['places']! as List<Object?>)
      .cast<Map<String, Object?>>()
      .where((entry) => entry['syncId'] != 'held')
      .toList();
  json['places'] = [...places, lonely, newerHeld];
  remote.nextRead = CloudSyncReadFound(jsonEncode(json));

  later();
  second.repository.places['added'] = place('added');
  await second.sync();
  later();
  await first.sync();

  final written =
      jsonDecode((remote.nextRead as CloudSyncReadFound).json)
          as Map<String, Object?>;
  final byId = {
    for (final entry
        in (written['places']! as List<Object?>).cast<Map<String, Object?>>())
      entry['syncId']: entry,
  };
  expect(byId['lonely'], lonely);
  expect(byId['held'], newerHeld);
  expect(first.repository.places.keys, containsAll(['k', 'held', 'added']));
  // 내 항목을 뺀 채로도 바뀐 것이 없으면 다시 쓰지 않음
  final writeCount = remote.writes.length;
  await first.sync();
  await second.sync();
  expect(remote.writes.length, writeCount, reason: 'no rewrite');
}
