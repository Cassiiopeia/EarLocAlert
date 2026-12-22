import 'dart:convert';

import 'package:ear_loc_alert/core/domain/alert_direction.dart';
import 'package:ear_loc_alert/features/places/domain/alert_place.dart';
import 'package:ear_loc_alert/features/places/domain/place_backup.dart';
import 'package:ear_loc_alert/features/places/domain/place_routine.dart';
import 'package:ear_loc_alert/features/places/domain/place_routine_backup.dart';
import 'package:flutter_test/flutter_test.dart';

// 루틴 백업·불러오기 (#394): 파일은 장소 id 를 담지 않는다. 키 연결이나 병합이 틀리면
// 루틴이 조용히 사라지거나 엉뚱한 장소를 묶는다
void main() {
  final now = DateTime.utc(2026, 11, 26, 9);

  AlertPlace place(String id, String name, {double latitude = 37.5}) =>
      AlertPlace(
        id: id,
        name: name,
        latitude: latitude,
        longitude: 127,
        radiusMeters: 150,
        direction: AlertDirection.enter,
        createdAt: DateTime.utc(2026),
      );

  PlaceRoutine routine(
    String id,
    String name,
    List<String> placeIds, {
    bool isExclusive = false,
  }) => PlaceRoutine(
    id: id,
    name: name,
    placeIds: placeIds,
    isExclusive: isExclusive,
    createdAt: DateTime.utc(2026, 10),
  );

  final home = place('home', 'Home', latitude: 37.1);
  final station = place('station', 'Station', latitude: 37.2);
  final office = place('office', 'Office', latitude: 37.3);

  /// 내보낸 파일을 다시 읽고 불러오기 계획까지 세움
  ({
    PlaceImportPlan places,
    PlaceRoutineImportPlan routines,
    PlaceBackupDecoded decoded,
  })
  importFile(
    String json, {
    List<AlertPlace> existingPlaces = const [],
    List<PlaceRoutine> existingRoutines = const [],
    bool replace = false,
    int maxPlaces = 30,
  }) {
    final decoded = PlaceBackup.decode(json, now: now);
    final placePlan = PlaceBackup.plan(
      existing: existingPlaces,
      incoming: decoded.places,
      replace: replace,
      maxPlaces: maxPlaces,
    );
    final routinePlan = PlaceRoutineBackup.plan(
      existingRoutines: existingRoutines,
      incomingRoutines: decoded.routineSection.routines,
      hasRoutineSection: decoded.routineSection.hasSection,
      replace: replace,
      finalPlaceIdByIncomingId: placePlan.finalPlaceIdByIncomingId,
      existingPlaces: existingPlaces,
      addedPlaces: placePlan.toAdd,
    );
    return (places: placePlan, routines: routinePlan, decoded: decoded);
  }

  String exportFile(List<AlertPlace> places, List<PlaceRoutine> routines) =>
      PlaceBackup.encode(places, routines: routines, now: now).json;

  /// #394 이전 앱이 만든 파일 (장소 키와 루틴 영역이 없음)
  String legacyFile(List<AlertPlace> places) => jsonEncode({
    'format': PlaceBackup.formatName,
    'schemaVersion': 1,
    'places': [for (final item in places) PlaceBackup.encodePlace(item)],
  });

  test('importing the same file twice changes nothing', () {
    final json = exportFile(
      [home],
      [
        routine('r1', 'Commute', ['home']),
      ],
    );

    final imported = importFile(
      json,
      existingPlaces: [home],
      existingRoutines: [
        routine('mine', 'Commute', ['home']),
      ],
    );

    expect(imported.places.toAdd, isEmpty);
    expect(imported.routines.toSave, isEmpty);
    expect(imported.routines.skippedCount, 1);
  });

  test(
    'replace with a legacy file relinks routines instead of losing them',
    () {
      final imported = importFile(
        legacyFile([home, station]),
        existingPlaces: [home, station, office],
        existingRoutines: [
          routine('mine', 'Commute', ['home', 'office', 'station']),
        ],
        replace: true,
      );

      expect(imported.decoded.routineSection.hasSection, isFalse);
      expect(imported.routines.toDeleteIds, isEmpty);
      final relinked = imported.routines.toSave.single;
      final nameById = {
        for (final added in imported.places.toAdd) added.id: added.name,
      };
      expect(relinked.id, 'mine');
      // 파일에 없는 Office 만 빠진다
      expect(relinked.placeIds.map((id) => nameById[id]), ['Home', 'Station']);
      expect(imported.routines.relinkedCount, 1);
    },
  );

  test('broken routine entries are counted and the rest is kept', () {
    final root =
        jsonDecode(
              exportFile(
                [home],
                [
                  routine('r1', 'Commute', ['home']),
                ],
              ),
            )
            as Map<String, Object?>;
    (root['routines']! as List<Object?>).addAll([
      {'name': '   ', 'places': <String>[]},
      'not a routine',
      {
        'name': 'Unknown key',
        'places': ['p99'],
        'futureField': 1,
      },
    ]);

    final imported = importFile(jsonEncode(root));

    expect(imported.decoded.routineSection.invalidCount, 2);
    expect(imported.decoded.routineSection.routines, hasLength(2));
    // 모르는 키만 가리킨 루틴은 묶을 장소가 없어 건너뜀
    expect(imported.routines.toSave.map((saved) => saved.name), ['Commute']);
    expect(imported.routines.skippedCount, 1);
  });
}
