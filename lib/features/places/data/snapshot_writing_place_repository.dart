import '../../../core/diagnostics/diagnostics.dart';
import '../domain/alert_place.dart';
import '../domain/place_repository.dart';
import 'alarm_snapshot_file.dart';

/// 앱 isolate 용 장소 저장소: DB 저장소를 감싸 쓰기마다 알람 스냅샷을 갱신 (#430)
///
/// 갱신 시점 2곳: 쓰기 직후(저장·삭제·켜기/끄기·일괄 켜기/끄기), 전체 읽기 직후
/// (지오펜스 동기화·앱 시작이 읽으므로 업데이트 직후 스냅샷이 없던 사용자도 채워짐)
/// 스냅샷 갱신 실패는 저장 결과를 바꾸지 않음 (기록만)
class SnapshotWritingPlaceRepository implements PlaceRepository {
  SnapshotWritingPlaceRepository(this._database, this._snapshotFile);

  final PlaceRepository _database;
  final AlarmSnapshotFile _snapshotFile;

  @override
  Future<List<AlertPlace>> findAll() async {
    final places = await _database.findAll();
    await _writeSnapshot(places, trigger: 'read');
    return places;
  }

  @override
  Future<List<AlertPlace>> findEnabled() => _database.findEnabled();

  @override
  Future<AlertPlace?> findById(String id) => _database.findById(id);

  @override
  Future<int> count() => _database.count();

  @override
  Stream<List<AlertPlace>> watchAll() => _database.watchAll();

  @override
  Future<void> save(AlertPlace place) async {
    await _database.save(place);
    await _refreshAfterWrite('save');
  }

  @override
  Future<void> delete(String id) async {
    await _database.delete(id);
    await _refreshAfterWrite('delete');
  }

  @override
  Future<void> setEnabled(String id, {required bool enabled}) async {
    await _database.setEnabled(id, enabled: enabled);
    await _refreshAfterWrite('setEnabled');
  }

  @override
  Future<void> markRung(String id) async {
    await _database.markRung(id);
    await _refreshAfterWrite('markRung');
  }

  @override
  Future<void> setEnabledMany(Map<String, bool> enabledById) async {
    await _database.setEnabledMany(enabledById);
    await _refreshAfterWrite('setEnabledMany');
  }

  /// 쓰기 뒤: DB 에서 전체를 다시 읽어 스냅샷에 반영
  Future<void> _refreshAfterWrite(String operation) async {
    try {
      await _writeSnapshot(await _database.findAll(), trigger: operation);
    } on Object catch (error) {
      Diagnostics.log(
        'snapshot',
        'refresh failed trigger=$operation error=$error',
      );
    }
  }

  Future<void> _writeSnapshot(
    List<AlertPlace> places, {
    required String trigger,
  }) async {
    try {
      await _snapshotFile.writePlaces(places);
    } on Object catch (error) {
      Diagnostics.log('snapshot', 'write failed trigger=$trigger error=$error');
    }
  }
}
