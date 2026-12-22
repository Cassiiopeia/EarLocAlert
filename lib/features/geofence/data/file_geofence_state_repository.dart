import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../core/diagnostics/diagnostics.dart';
import '../../../core/storage/atomic_file_writer.dart';
import '../domain/geofence_state.dart';
import '../domain/geofence_state_repository.dart';

/// 장소별 안/밖 상태를 파일로 보관 (#430): 장소 하나에 파일 하나
///
/// DB 와 무관해서 DB 가 잠기거나 깨져도 판정이 계속된다. 장소마다 파일이 따로라
/// 앱·엔진·iOS 콜백이 동시에 써도 서로의 장소를 덮어쓰지 않는다.
/// 파일이 없는 장소는 [legacyStates] (예: 옛 DB 상태)에서 한 번 가져옴 (실패하면 unknown)
class FileGeofenceStateRepository implements GeofenceStateRepository {
  FileGeofenceStateRepository(
    this._directory, {
    GeofenceStateRepository? legacyStates,
    Duration legacyReadTimeout = const Duration(seconds: 3),
  }) : _legacyStates = legacyStates,
       _legacyReadTimeout = legacyReadTimeout;

  final Future<Directory> Function() _directory;
  final GeofenceStateRepository? _legacyStates;
  final Duration _legacyReadTimeout;

  // 파일 이름: {placeId}.state, 내용: inside | outside | unknown(지운 표시)
  static const String _fileSuffix = '.state';

  /// 옛 상태를 이미 시도한 장소 (실패한 DB 를 판정마다 다시 두드리지 않음)
  final Set<String> _legacyTriedPlaceIds = {};

  @override
  Future<GeofenceState> stateOf(String placeId) async {
    final fromFile = await _readFile(placeId);
    if (fromFile != null) return fromFile;
    return await _importLegacyState(placeId) ?? GeofenceState.unknown;
  }

  @override
  Future<Map<String, GeofenceState>> allStates() async {
    final stateByPlaceId = <String, GeofenceState>{};
    try {
      final directory = await _directory();
      if (!await directory.exists()) return stateByPlaceId;
      await for (final entity in directory.list()) {
        if (entity is! File || !entity.path.endsWith(_fileSuffix)) continue;
        final placeId = _placeIdOf(entity.path);
        final state = await _parse(entity);
        if (state != null && state != GeofenceState.unknown) {
          stateByPlaceId[placeId] = state;
        }
      }
    } on Object catch (error) {
      Diagnostics.log('state', 'list failed error=$error');
    }
    return stateByPlaceId;
  }

  @override
  Future<void> updateState(String placeId, GeofenceState state) async {
    // unknown 은 지운 표시로 저장
    if (state == GeofenceState.unknown) {
      await remove(placeId);
      return;
    }
    await writeFileAtomically(await _fileOf(placeId), state.name);
    _legacyTriedPlaceIds.add(placeId);
  }

  @override
  Future<void> remove(String placeId) async {
    // 파일을 지우지 않고 unknown 으로 남김: 재실행 뒤 옛 DB 상태가 되살아나면 가짜 알림 (#448)
    await writeFileAtomically(
      await _fileOf(placeId),
      GeofenceState.unknown.name,
    );
    _legacyTriedPlaceIds.add(placeId);
  }

  Future<GeofenceState?> _importLegacyState(String placeId) async {
    final legacy = _legacyStates;
    if (legacy == null || !_legacyTriedPlaceIds.add(placeId)) return null;
    try {
      final state = await legacy.stateOf(placeId).timeout(_legacyReadTimeout);
      if (state == GeofenceState.unknown) return null;
      await updateState(placeId, state);
      Diagnostics.log(
        'state',
        'imported place=$placeId state=${state.name} source=legacy',
      );
      return state;
    } on Object catch (error) {
      Diagnostics.log(
        'state',
        'legacy import skipped place=$placeId error=$error',
      );
      return null;
    }
  }

  Future<GeofenceState?> _readFile(String placeId) async {
    try {
      final file = await _fileOf(placeId);
      if (!await file.exists()) return null;
      return await _parse(file);
    } on Object catch (error) {
      Diagnostics.log('state', 'read failed place=$placeId error=$error');
      return null;
    }
  }

  Future<GeofenceState?> _parse(File file) async {
    final contents = (await file.readAsString()).trim();
    for (final state in GeofenceState.values) {
      if (state.name == contents) return state;
    }
    return null;
  }

  Future<File> _fileOf(String placeId) async {
    final directory = await _directory();
    return File(
      p.join(directory.path, '${Uri.encodeComponent(placeId)}$_fileSuffix'),
    );
  }

  String _placeIdOf(String path) => Uri.decodeComponent(
    p.basename(path).substring(0, p.basename(path).length - _fileSuffix.length),
  );
}
