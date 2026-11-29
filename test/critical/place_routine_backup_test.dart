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

  test('routine comes back linked to the re-created places', () {
    final json = exportFile(
      [home, station, office],
      [
        routine('r1', 'Commute', ['station', 'office'], isExclusive: true),
      ],
    );

    final imported = importFile(json);

    expect(imported.places.toAdd, hasLength(3));
    final commute = imported.routines.toSave.single;
    final nameById = {
      for (final added in imported.places.toAdd) added.id: added.name,
    };
    expect(commute.name, 'Commute');
    expect(commute.isExclusive, isTrue);
    expect(commute.placeIds.map((id) => nameById[id]), ['Station', 'Office']);
    // 새 id 를 받는다 (같은 파일을 두 번 불러와도 겹치지 않게)
    expect(commute.id, isNot('r1'));
    expect(commute.placeIds, isNot(contains('station')));
  });

  test('place ids are not written into the file', () {
    final json = exportFile(
      [home],
      [
        routine('r1', 'Commute', ['home', 'deleted-place']),
      ],
    );

    expect(json, isNot(contains('"home"')));
    expect(json, isNot(contains('deleted-place')));
    final root = jsonDecode(json) as Map<String, Object?>;
    final routines = root['routines']! as List<Object?>;
    expect((routines.single! as Map<String, Object?>)['places'], ['p1']);
  });

  test('place already on the device links the routine to the existing id', () {
    final json = exportFile(
      [home, station],
      [
        routine('r1', 'Commute', ['home', 'station']),
      ],
    );
    final existingHome = place('existing-home', 'Home', latitude: 37.1);

    final imported = importFile(json, existingPlaces: [existingHome]);

    expect(imported.places.duplicateCount, 1);
    final commute = imported.routines.toSave.single;
    expect(commute.placeIds.first, 'existing-home');
    expect(commute.placeIds.last, imported.places.toAdd.single.id);
  });

  test('same name routine merges places and keeps the existing routine', () {
    final json = exportFile(
      [home, station],
      [
        routine('file', ' commute ', ['home', 'station']),
      ],
    );
    final existingHome = place('existing-home', 'Home', latitude: 37.1);
    final existing = routine('mine', 'Commute', [
      'existing-home',
    ], isExclusive: true);

    final imported = importFile(
      json,
      existingPlaces: [existingHome],
      existingRoutines: [existing],
    );

    final merged = imported.routines.toSave.single;
    expect(merged.id, 'mine');
    expect(merged.name, 'Commute');
    expect(merged.isExclusive, isTrue);
    expect(merged.placeIds, ['existing-home', imported.places.toAdd.single.id]);
    expect(imported.routines.mergedCount, 1);
    expect(imported.routines.addedCount, 0);
    expect(imported.routines.toDeleteIds, isEmpty);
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

  test('routine whose places were all dropped by the limit is skipped', () {
    final json = exportFile(
      [home, station],
      [
        routine('r1', 'Kept', ['home']),
        routine('r2', 'Dropped', ['station']),
      ],
    );

    final imported = importFile(json, maxPlaces: 1);

    expect(imported.places.overLimitCount, 1);
    expect(imported.routines.toSave.map((saved) => saved.name), ['Kept']);
    expect(imported.routines.skippedCount, 1);
  });

  test('replace swaps routines for the ones in the file', () {
    final json = exportFile(
      [home],
      [
        routine('r1', 'Commute', ['home']),
      ],
    );

    final imported = importFile(
      json,
      existingPlaces: [office],
      existingRoutines: [
        routine('old', 'Commute', ['office']),
        routine('gym', 'Gym', ['office']),
      ],
      replace: true,
    );

    expect(imported.routines.toDeleteIds, ['old', 'gym']);
    final commute = imported.routines.toSave.single;
    expect(commute.id, isNot('old'));
    expect(commute.placeIds, [imported.places.toAdd.single.id]);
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

  test('adding a legacy file leaves routines alone', () {
    final imported = importFile(
      legacyFile([home]),
      existingRoutines: [
        routine('mine', 'Commute', ['x']),
      ],
    );

    expect(imported.routines.toSave, isEmpty);
    expect(imported.routines.toDeleteIds, isEmpty);
  });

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
