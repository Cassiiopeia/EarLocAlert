import 'dart:io';

import 'package:path/path.dart' as p;

import '../core/database/app_database.dart';
import '../features/geofence/data/drift_geofence_event_repository.dart';
import '../features/geofence/data/legacy_geofence_event_mover.dart';
import 'geofence_event_retention.dart';

/// 감시 엔진이 도는 동안 이력을 정리하는 간격
const geofenceHistoryMaintenanceInterval = Duration(hours: 6);

/// 이력 정리 (#524): 옛 자리의 행 옮기기 > 90일 지난 것 삭제
///
/// 앱 시작, 감시 엔진 시작과 [geofenceHistoryMaintenanceInterval] 마다, iOS 지오펜스 콜백에서 부름
Future<void> maintainGeofenceHistory({
  required AppDatabase places,
  required AppDatabase history,
}) async {
  final historyFile = await AppDatabase.historyDatabaseFile();
  await moveLegacyGeofenceEvents(
    from: places,
    to: history,
    marker: File(p.join(historyFile.parent.path, 'moved')),
  );
  await deleteGeofenceEventsPastRetention(
    events: DriftGeofenceEventRepository(history),
    now: DateTime.now(),
  );
}
