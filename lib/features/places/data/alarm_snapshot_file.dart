import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../core/diagnostics/diagnostics.dart';
import '../../../core/storage/atomic_file_writer.dart';
import '../domain/alert_place.dart';
import 'alarm_snapshot_codec.dart';

/// 스냅샷을 어느 파일에서 읽었는가 (진단·테스트용)
enum AlarmSnapshotFileSource { current, backup }

/// 스냅샷 파일 읽기 결과: 장소 목록 + 읽은 파일
class AlarmSnapshotFileRead {
  const AlarmSnapshotFileRead(this.places, this.source);

  final List<AlertPlace> places;
  final AlarmSnapshotFileSource source;
}

/// 알람 스냅샷 파일 2개: 현재본·백업본 (#430)
///
/// 쓰기: 현재본이 정상일 때만 백업본으로 복사 > 새 현재본 원자적 쓰기
/// 읽기: 현재본 > 백업본 (둘 다 없거나 깨지면 null)
class AlarmSnapshotFile {
  AlarmSnapshotFile(this._directory, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Future<Directory> Function() _directory;
  final DateTime Function() _clock;

  // {alarm 폴더}/alarm_snapshot.json · alarm_snapshot.bak.json
  static const String currentFileName = 'alarm_snapshot.json';
  static const String backupFileName = 'alarm_snapshot.bak.json';

  /// 장소 목록 저장. 현재본 파일과 내용이 같으면 쓰지 않음. 쓰면 true
  ///
  /// 비교 대상은 메모리가 아니라 파일: 앱과 감시 엔진이 같은 파일을 씀 (#467)
  Future<bool> writePlaces(List<AlertPlace> places) async {
    final directory = await _directory();
    final currentFile = File(p.join(directory.path, currentFileName));
    final backupFile = File(p.join(directory.path, backupFileName));

    // 현재본이 정상일 때만 백업 (깨진 것을 백업으로 밀어 마지막 정상본을 잃지 않게)
    final previousContents = await _readValidContents(currentFile);
    if (previousContents != null) {
      if (_hasSamePlaces(previousContents, places)) return false;
      await writeFileAtomically(backupFile, previousContents);
    }
    await writeFileAtomically(
      currentFile,
      AlarmSnapshotCodec.encode(places, writtenAt: _clock()),
    );
    Diagnostics.log(
      'snapshot',
      'written places=${places.length} '
          'enabled=${places.where((place) => place.enabled).length}',
    );
    return true;
  }

  /// 스냅샷 읽기: 현재본 > 백업본. 둘 다 못 읽으면 null
  Future<AlarmSnapshotFileRead?> read() async {
    final directory = await _directory();
    final current = await _decode(
      File(p.join(directory.path, currentFileName)),
    );
    if (current != null) {
      return AlarmSnapshotFileRead(current, AlarmSnapshotFileSource.current);
    }
    final backup = await _decode(File(p.join(directory.path, backupFileName)));
    if (backup != null) {
      Diagnostics.log('snapshot', 'read fallback source=backup');
      return AlarmSnapshotFileRead(backup, AlarmSnapshotFileSource.backup);
    }
    return null;
  }

  /// 현재본의 수정 시각·크기 (같으면 다시 해석하지 않으려는 용도). 없으면 null
  Future<FileStat?> statCurrent() async {
    final directory = await _directory();
    final stat = await File(p.join(directory.path, currentFileName)).stat();
    return stat.type == FileSystemEntityType.notFound ? null : stat;
  }

  /// 파일 > 장소 목록. 없으면 null, 깨졌으면 기록 후 null
  Future<List<AlertPlace>?> _decode(File file) async {
    final contents = await _readContents(file);
    if (contents == null) return null;
    try {
      return AlarmSnapshotCodec.decode(contents);
    } on Object catch (error) {
      Diagnostics.log(
        'snapshot',
        'read failed file=${p.basename(file.path)} reason=corrupt error=$error',
      );
      return null;
    }
  }

  /// 저장 시각을 뺀 장소 내용 비교
  bool _hasSamePlaces(String contents, List<AlertPlace> places) {
    final comparedAt = DateTime.utc(2000);
    return AlarmSnapshotCodec.encode(
          AlarmSnapshotCodec.decode(contents),
          writtenAt: comparedAt,
        ) ==
        AlarmSnapshotCodec.encode(places, writtenAt: comparedAt);
  }

  /// 해석까지 되는 파일 내용만 돌려줌 (백업 복사용)
  Future<String?> _readValidContents(File file) async {
    final contents = await _readContents(file);
    if (contents == null) return null;
    try {
      AlarmSnapshotCodec.decode(contents);
      return contents;
    } on Object {
      return null;
    }
  }

  Future<String?> _readContents(File file) async {
    try {
      if (!await file.exists()) return null;
      return await file.readAsString();
    } on Object catch (error) {
      Diagnostics.log(
        'snapshot',
        'read failed file=${p.basename(file.path)} reason=io error=$error',
      );
      return null;
    }
  }
}
