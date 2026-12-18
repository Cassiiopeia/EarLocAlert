import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database_provider.dart';
import '../../../core/storage/alarm_files_directory.dart';
import '../domain/place_repository.dart';
import 'alarm_snapshot_file.dart';
import 'drift_place_repository.dart';
import 'snapshot_writing_place_repository.dart';

part 'place_repository_provider.g.dart';

/// 알람 스냅샷 파일 (앱·엔진·iOS 콜백 공용 위치, #430)
AlarmSnapshotFile alarmSnapshotFile() => AlarmSnapshotFile(alarmFilesDirectory);

/// 장소 저장소 — 화면은 인터페이스 타입을 받는다
///
/// 쓰기마다 알람 스냅샷도 갱신한다: 백그라운드 판정은 DB 가 아니라 스냅샷을 읽음 (#430)
@Riverpod(keepAlive: true)
PlaceRepository placeRepository(Ref ref) {
  return SnapshotWritingPlaceRepository(
    DriftPlaceRepository(ref.watch(appDatabaseProvider)),
    alarmSnapshotFile(),
  );
}
