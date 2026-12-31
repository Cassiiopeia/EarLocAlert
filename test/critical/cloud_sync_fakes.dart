import 'package:ear_loc_alert/features/places/domain/alert_place.dart';
import 'package:ear_loc_alert/features/places/domain/cloud_sync.dart';
import 'package:ear_loc_alert/features/places/domain/cloud_sync_merge.dart';
import 'package:ear_loc_alert/features/places/domain/place_repository.dart';
import 'package:ear_loc_alert/features/places/domain/place_routine.dart';

// 동기화 테스트 공용 가짜 객체 (#330, #394): 계정, Drive, 로컬 상태, 장소·루틴 저장소

class FakeCloudSyncAccount implements CloudSyncAccount {
  String? nextEmail = 'user@gmail.com';
  bool isSignedOut = false;
  bool shouldFailSignOut = false;

  @override
  Future<String?> signIn() async => nextEmail;

  @override
  Future<String?> signInSilently() async => nextEmail;

  @override
  Future<void> signOut() async {
    if (shouldFailSignOut) throw StateError('sign out failed');
    isSignedOut = true;
  }

  @override
  Future<Map<String, String>?> authHeaders() async => const {};
}

class FakeCloudSyncRemote implements CloudSyncRemote {
  CloudSyncRead nextRead = const CloudSyncReadEmpty();
  final writes = <String>[];
  int readCount = 0;
  int deleteAllCount = 0;

  /// 삭제 실패 (오프라인·인증 만료)
  bool shouldFailDelete = false;

  /// 쓰기 실패 (올리는 중 끊김)
  bool shouldFailWrite = false;

  /// 쓰기를 붙잡아 두는 문 (진행 중 동기화 재현)
  Future<void>? writeGate;

  /// 삭제를 붙잡아 두는 문 (끊는 중 들어온 변화 재현)
  Future<void>? deleteGate;

  @override
  Future<CloudSyncRead> read() async {
    readCount++;
    return nextRead;
  }

  @override
  Future<bool> write(String json) async {
    await writeGate;
    if (shouldFailWrite) return false;
    writes.add(json);
    nextRead = CloudSyncReadFound(json);
    return true;
  }

  @override
  Future<bool> deleteAll() async {
    deleteAllCount++;
    await deleteGate;
    if (shouldFailDelete) return false;
    nextRead = const CloudSyncReadEmpty();
    return true;
  }
}

class MemoryCloudSyncStateStore implements CloudSyncStateStore {
  List<SyncLedgerEntry> entries = const [];
  List<SyncLedgerEntry> routineEntries = const [];
  String? email;
  DateTime? lastSynced;
  bool isFirstReadDone = false;

  @override
  Future<List<SyncLedgerEntry>> ledger() async => entries;

  @override
  Future<void> saveLedger(List<SyncLedgerEntry> value) async => entries = value;

  @override
  Future<List<SyncLedgerEntry>> routineLedger() async => routineEntries;

  @override
  Future<void> saveRoutineLedger(List<SyncLedgerEntry> value) async =>
      routineEntries = value;

  @override
  Future<String?> accountEmail() async => email;

  @override
  Future<void> saveAccountEmail(String? value) async => email = value;

  @override
  Future<DateTime?> lastSyncedAtUtc() async => lastSynced;

  @override
  Future<void> saveLastSyncedAt(DateTime atUtc) async => lastSynced = atUtc;

  @override
  Future<bool> hasCompletedFirstRead() async => isFirstReadDone;

  @override
  Future<void> markFirstReadDone() async => isFirstReadDone = true;

  @override
  Future<void> clear() async {
    entries = const [];
    routineEntries = const [];
    email = null;
    lastSynced = null;
    isFirstReadDone = false;
  }
}

class MemoryPlaceRepository implements PlaceRepository {
  final places = <String, AlertPlace>{};

  @override
  Future<List<AlertPlace>> findAll() async => places.values.toList();

  @override
  Future<void> save(AlertPlace place) async => places[place.id] = place;

  @override
  Future<void> delete(String id) async => places.remove(id);

  @override
  Future<AlertPlace?> findById(String id) async => places[id];

  @override
  Future<int> count() async => places.length;

  @override
  Future<List<AlertPlace>> findEnabled() async =>
      places.values.where((value) => value.enabled).toList();

  @override
  Future<void> markRung(String id) async {}

  @override
  Future<void> setEnabled(String id, {required bool enabled}) async {}

  @override
  Future<void> setEnabledMany(Map<String, bool> enabledById) async {}

  @override
  Stream<List<AlertPlace>> watchAll() => const Stream.empty();
}

class MemoryPlaceRoutineRepository implements PlaceRoutineRepository {
  final routines = <String, PlaceRoutine>{};

  @override
  Future<List<PlaceRoutine>> findAll() async => routines.values.toList();

  @override
  Future<void> save(PlaceRoutine routine) async =>
      routines[routine.id] = routine;

  @override
  Future<void> delete(String id) async => routines.remove(id);

  @override
  Stream<List<PlaceRoutine>> watchAll() => const Stream.empty();
}
