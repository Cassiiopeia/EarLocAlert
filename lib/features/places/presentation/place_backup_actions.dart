import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/diagnostics/diagnostics.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/text/two_digits.dart';
import '../../../core/ui/feedback/app_feedback.dart';
import '../domain/alert_place.dart';
import '../domain/place_backup.dart';
import '../domain/place_repository.dart';
import '../domain/place_routine.dart';
import '../domain/place_routine_backup.dart';

/// 장소 내보내기 (이슈 #256) — JSON 파일을 만들어 공유 시트로 넘긴다
///
/// 파일로 저장하든 메일·메신저로 보내든 사용자가 공유 시트에서 고른다.
/// 서버를 거치지 않으므로 좌표는 사용자가 보낸 곳으로만 간다.
Future<void> exportPlacesBackup(
  BuildContext context, {
  required PlaceRepository repository,

  /// 루틴도 같은 파일에 담음 (#394)
  required PlaceRoutineRepository routineRepository,
  required String appVersion,
}) async {
  final l10n = context.l10n;
  final subject = l10n.backupExportSubject;
  final empty = l10n.backupExportEmpty;
  // await 뒤에는 context 를 쓰지 않도록 필요한 값을 미리 구해둔다
  final size = MediaQuery.sizeOf(context);
  final origin = Rect.fromCenter(
    center: size.center(Offset.zero),
    width: 1,
    height: 1,
  );
  String customSoundNote(int count) => l10n.backupExportCustomSound(count);

  try {
    final places = await repository.findAll();
    if (places.isEmpty) {
      if (context.mounted) context.showToast(empty);
      Diagnostics.log('backup', 'export skipped reason=no_places');
      return;
    }

    final now = DateTime.now();
    final export = PlaceBackup.encode(
      places,
      routines: await routineRepository.findAll(),
      now: now.toUtc(),
      appVersion: appVersion,
    );
    final dir = await getTemporaryDirectory();
    final stamp =
        '${now.year}${twoDigits(now.month)}${twoDigits(now.day)}'
        '-${twoDigits(now.hour)}${twoDigits(now.minute)}';
    final file = File('${dir.path}/earlocalert-places-$stamp.json');
    await file.writeAsString(export.json, flush: true);

    // 사용자 음원을 쓰는 장소가 있으면 공유 시트를 띄우기 전에 알린다
    if (export.customSoundCount > 0 && context.mounted) {
      context.showToast(customSoundNote(export.customSoundCount));
    }

    final result = await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/json')],
      subject: subject,
      sharePositionOrigin: origin,
    );
    Diagnostics.log(
      'backup',
      'export shared places=${export.placeCount} '
          'routines=${export.routineCount} '
          'customSounds=${export.customSoundCount} '
          'status=${result.status.name}',
    );
  } on Object catch (error) {
    // 사유를 남긴다: 삼키기만 하면 내보내기가 왜 안 됐는지 알 수 없다
    Diagnostics.log('backup', 'export failed error=$error');
    if (context.mounted) context.showToast(l10n.backupImportReadFailed);
  }
}

/// 장소 불러오기 (이슈 #256)
///
/// 파일을 읽어 **무엇이 들어오는지 보여주고 나서** 넣는다. "모두 바꾸기"는
/// 되돌릴 수 없어 한 번 더 묻는다.
Future<void> importPlacesBackup(
  BuildContext context, {
  required PlaceRepository repository,

  /// 파일의 루틴을 기존 루틴과 합침 (#394)
  required PlaceRoutineRepository routineRepository,

  /// 등록 상한 — `FeatureAccess.placeLimit` (#294)
  required int maxPlaces,
}) async {
  final l10n = context.l10n;

  String? raw;
  try {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
      withData: false,
    );
    final path = picked?.files.singleOrNull?.path;
    if (path == null) {
      Diagnostics.log('backup', 'import cancelled');
      return;
    }
    raw = await File(path).readAsString();
  } on Object catch (error) {
    Diagnostics.log('backup', 'import read failed error=$error');
    if (context.mounted) context.showToast(l10n.backupImportReadFailed);
    return;
  }

  final decoded = PlaceBackup.decode(raw, now: DateTime.now().toUtc());
  if (decoded.error != null) {
    Diagnostics.log('backup', 'import rejected reason=${decoded.error!.name}');
    if (!context.mounted) return;
    context.showToast(switch (decoded.error!) {
      PlaceBackupError.newerVersion => l10n.backupImportNewer,
      PlaceBackupError.notJson ||
      PlaceBackupError.notBackup => l10n.backupImportInvalid,
    });
    return;
  }
  if (decoded.places.isEmpty) {
    Diagnostics.log(
      'backup',
      'import empty invalid=${decoded.invalidCount} reason=no_valid_places',
    );
    if (context.mounted) context.showToast(l10n.backupImportNone);
    return;
  }

  final routineSection = decoded.routineSection;
  final existing = await repository.findAll();
  if (!context.mounted) return;
  final choice = await showChoiceDialog<_ImportChoice>(
    context,
    title: l10n.backupImportTitle,
    body: routineSection.routines.isEmpty
        ? l10n.backupImportBody(decoded.places.length, existing.length)
        : l10n.backupImportBodyWithRoutines(
            decoded.places.length,
            routineSection.routines.length,
            existing.length,
          ),
    choices: [
      AppDialogChoice(label: l10n.backupCancel),
      if (existing.isNotEmpty)
        AppDialogChoice(
          label: l10n.backupImportReplace,
          value: _ImportChoice.replace,
        ),
      AppDialogChoice(label: l10n.backupImportAdd, value: _ImportChoice.add),
    ],
  );
  if (choice == null || !context.mounted) {
    Diagnostics.log('backup', 'import cancelled at=choice');
    return;
  }

  final replace = choice == _ImportChoice.replace;
  if (replace) {
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.backupReplaceTitle,
      // 파일에 루틴 영역이 있으면 루틴도 바뀜 (#394)
      body: routineSection.hasSection
          ? l10n.backupReplaceBodyWithRoutines(existing.length)
          : l10n.backupReplaceBody(existing.length),
      cancelLabel: l10n.backupCancel,
      confirmLabel: l10n.backupReplaceConfirm,
    );
    if (!confirmed) {
      Diagnostics.log('backup', 'import cancelled at=replace_confirm');
      return;
    }
  }

  try {
    final plan = PlaceBackup.plan(
      existing: existing,
      incoming: decoded.places,
      replace: replace,
      maxPlaces: maxPlaces,
    );
    if (replace) {
      for (final place in existing) {
        await repository.delete(place.id);
      }
    }
    for (final place in plan.toAdd) {
      await repository.save(place);
    }
    final routinePlan = await _importRoutines(
      routineRepository: routineRepository,
      routineSection: routineSection,
      placePlan: plan,
      existingPlaces: existing,
      replace: replace,
    );
    final skipped =
        plan.duplicateCount + plan.overLimitCount + decoded.invalidCount;
    Diagnostics.log(
      'backup',
      'import done mode=${replace ? 'replace' : 'add'} '
          'added=${plan.toAdd.length} duplicate=${plan.duplicateCount} '
          'overLimit=${plan.overLimitCount} invalid=${decoded.invalidCount} '
          'removed=${replace ? existing.length : 0}',
    );
    if (!context.mounted) return;
    final importedRoutineCount = routinePlan.importedCount;
    context.showToast(switch ((plan.toAdd.isEmpty, importedRoutineCount)) {
      (true, 0) => l10n.backupImportNone,
      (_, 0) => l10n.backupImportResult(plan.toAdd.length, skipped),
      _ => l10n.backupImportResultWithRoutines(
        plan.toAdd.length,
        importedRoutineCount,
        skipped,
      ),
    });
  } on Object catch (error) {
    Diagnostics.log('backup', 'import failed error=$error');
    if (context.mounted) context.showToast(l10n.backupImportReadFailed);
  }
}

/// 루틴 불러오기 (#394): 계획 > 삭제(모두 바꾸기) > 저장 > 기록
Future<PlaceRoutineImportPlan> _importRoutines({
  required PlaceRoutineRepository routineRepository,
  required PlaceRoutineSectionDecoded routineSection,
  required PlaceImportPlan placePlan,
  required List<AlertPlace> existingPlaces,
  required bool replace,
}) async {
  final routinePlan = PlaceRoutineBackup.plan(
    existingRoutines: await routineRepository.findAll(),
    incomingRoutines: routineSection.routines,
    hasRoutineSection: routineSection.hasSection,
    replace: replace,
    finalPlaceIdByIncomingId: placePlan.finalPlaceIdByIncomingId,
    existingPlaces: existingPlaces,
    addedPlaces: placePlan.toAdd,
  );
  for (final routineId in routinePlan.toDeleteIds) {
    await routineRepository.delete(routineId);
  }
  for (final routine in routinePlan.toSave) {
    await routineRepository.save(routine);
  }
  Diagnostics.log(
    'backup',
    'import routines section=${routineSection.hasSection} '
        'added=${routinePlan.addedCount} merged=${routinePlan.mergedCount} '
        'skipped=${routinePlan.skippedCount} '
        'invalid=${routineSection.invalidCount} '
        'removed=${routinePlan.toDeleteIds.length} '
        'relinked=${routinePlan.relinkedCount}',
  );
  return routinePlan;
}

enum _ImportChoice { add, replace }
