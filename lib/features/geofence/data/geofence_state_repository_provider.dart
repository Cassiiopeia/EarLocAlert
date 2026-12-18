import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database_provider.dart';
import '../../../core/storage/alarm_files_directory.dart';
import '../domain/geofence_state_repository.dart';
import 'drift_geofence_state_repository.dart';
import 'file_geofence_state_repository.dart';

part 'geofence_state_repository_provider.g.dart';

/// 장소별 안/밖 상태 — 재부팅 뒤에도 살아 있어야 해서 파일에 둔다 (#430)
///
/// DB 가 잠겨도 판정이 되도록 DB 대신 파일. 옛 DB 값은 파일이 없을 때 한 번만 가져옴
@Riverpod(keepAlive: true)
GeofenceStateRepository geofenceStateRepository(Ref ref) {
  return FileGeofenceStateRepository(
    alarmStatesDirectory,
    legacyStates: DriftGeofenceStateRepository(ref.watch(appDatabaseProvider)),
  );
}
