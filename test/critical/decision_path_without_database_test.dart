// 판정 경로는 DB 를 부르지 않는다 (#430): 소스 스캔으로 강제하는 구조 규칙.
// 예외는 아래 목록에만 두고 이유를 적는다.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 판정·알림 경로 파일: drift·AppDatabase·Drift 저장소를 import 하면 안 됨
const _decisionPathFiles = [
  'lib/app/background/geofence_background_processor.dart',
  'lib/app/background/watch_engine_host.dart',
  'lib/app/background/ios_adaptive_watch.dart',
  'lib/app/background/decision_repositories.dart',
  'lib/features/places/data/snapshot_place_repository.dart',
  'lib/features/places/data/alarm_snapshot_file.dart',
  'lib/features/places/data/alarm_snapshot_codec.dart',
  'lib/features/geofence/data/file_geofence_state_repository.dart',
];

const _forbiddenImportFragments = [
  "package:drift/",
  'core/database/app_database',
  'drift_place_repository',
  'drift_geofence_state_repository',
];

/// 판정기를 조립하는 파일: 판정기에 Drift 저장소를 직접 넘기면 안 됨
/// (이력 기록용 events 와 스냅샷 재생성 원천의 DB 사용은 허용)
const _wiringFiles = [
  'lib/app/background/watch_engine_entrypoint.dart',
  'lib/app/background/geofence_callback.dart',
  'lib/app/geofence_providers.dart',
];

void main() {
  test('판정 경로 파일은 DB 를 import 하지 않는다', () {
    final violations = <String>[];
    for (final path in _decisionPathFiles) {
      final imports = File(
        path,
      ).readAsLinesSync().where((line) => line.startsWith('import '));
      for (final line in imports) {
        for (final fragment in _forbiddenImportFragments) {
          if (line.contains(fragment)) violations.add('$path: $line');
        }
      }
    }

    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('판정기 조립은 places·states 에 Drift 저장소를 직접 넘기지 않는다', () {
    final directPattern = RegExp(
      r'(places|states)\s*:\s*(?:Cached\w+\()?\s*Drift(Place|GeofenceState)Repository',
    );
    final violations = <String>[];
    for (final path in _wiringFiles) {
      final source = File(path).readAsStringSync();
      if (directPattern.hasMatch(source)) violations.add(path);
    }

    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('판정기 조립은 스냅샷·상태 파일 저장소 빌더를 쓴다', () {
    for (final path in _wiringFiles) {
      final source = File(path).readAsStringSync();
      expect(
        source,
        contains('buildDecisionPlaceRepository'),
        reason: '$path must build places from the alarm snapshot',
      );
    }
  });
}
