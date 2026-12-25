import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 블루투스 소리 기기에 대한 사용자의 답 (#516)
enum BluetoothDeviceKind {
  /// 물었지만 답이 없음
  unanswered,
  earphone,
  speaker,
}

/// 지금까지의 답
class BluetoothDeviceRecords {
  const BluetoothDeviceRecords({required this.isStrict, required this.kinds});

  /// 새 설치인가: true 면 확인한 기기에서만 소리, 쓰던 사람(false)은 스피커라고 한 기기만 무음.
  /// 처음 한 번 정하고 바뀌지 않음
  final bool isStrict;

  /// 기기 이름 > 답
  final Map<String, BluetoothDeviceKind> kinds;
}

/// 블루투스 기기 답 저장소 (#516)
///
/// **백업에서 빠지는 `headphones/` 폴더에만 둠** (기기 이름은 폰 안에만). 진단 기록에 이름을 남기지 않음.
/// 감시 엔진(다른 isolate)도 읽으므로 캐시 없이 매번 파일을 읽음.
class BluetoothDeviceRegistry {
  const BluetoothDeviceRegistry({Future<Directory> Function()? baseDirectory})
    : _baseDirectory = baseDirectory;

  static const directoryName = 'headphones';
  static const _fileName = 'devices.json';

  final Future<Directory> Function()? _baseDirectory;

  Future<File> _file() async {
    final base = await (_baseDirectory ?? getApplicationSupportDirectory)();
    return File(p.join(base.path, directoryName, _fileName));
  }

  /// 파일이 없으면 쓰던 사람, 깨졌으면 확인한 기기 없음(무음 쪽)
  Future<BluetoothDeviceRecords> read() async {
    final file = await _file();
    if (!await file.exists()) {
      return const BluetoothDeviceRecords(isStrict: false, kinds: {});
    }
    try {
      final json = jsonDecode(await file.readAsString()) as Map;
      final devices = json['devices'] as Map;
      return BluetoothDeviceRecords(
        isStrict: json['strict'] as bool,
        kinds: {
          for (final entry in devices.entries)
            entry.key as String: BluetoothDeviceKind.values.byName(
              entry.value as String,
            ),
        },
      );
    } on Object {
      return const BluetoothDeviceRecords(isStrict: true, kinds: {});
    }
  }

  /// 처음 한 번: 장소가 없는 새 설치는 처음부터 확인한 기기만
  Future<void> initialize({required bool isNewInstall}) async {
    if (await (await _file()).exists()) return;
    await _write(BluetoothDeviceRecords(isStrict: isNewInstall, kinds: {}));
  }

  /// 질문을 보였거나 답을 받음. [BluetoothDeviceRecords.isStrict] 는 그대로
  Future<void> save(String name, BluetoothDeviceKind kind) async {
    final records = await read();
    await _write(
      BluetoothDeviceRecords(
        isStrict: records.isStrict,
        kinds: {...records.kinds, name: kind},
      ),
    );
  }

  Future<void> _write(BluetoothDeviceRecords records) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(
      jsonEncode({
        'strict': records.isStrict,
        'devices': {
          for (final entry in records.kinds.entries)
            entry.key: entry.value.name,
        },
      }),
      flush: true,
    );
    await temporary.rename(file.path);
  }
}
