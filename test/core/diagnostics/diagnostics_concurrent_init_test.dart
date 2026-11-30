import 'dart:async';
import 'dart:io';

import 'package:ear_loc_alert/core/diagnostics/diagnostics.dart';
import 'package:ear_loc_alert/core/diagnostics/file_diagnostic_logger.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// 동시 init 사이 로그 유실 방지 (#409)
///
/// iOS 는 `_attachIosWatch` 와 `_bootstrap` 이 거의 동시에 init 을 부름.
/// 먼저 부른 init 이 파일 경로를 기다리는 동안 남긴 줄도 파일에 남아야 함
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');
  late Directory supportDirectory;
  late Completer<void> pathLookupGate;

  setUp(() {
    Diagnostics.resetForTest();
    supportDirectory = Directory.systemTemp.createTempSync('diagnostics_409_');
    pathLookupGate = Completer<void>();
    // 경로 조회를 일부러 붙잡아 둠 (실기기 시작 직후의 느린 조회 재현)
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (call) async {
          await pathLookupGate.future;
          return supportDirectory.path;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, null);
    Diagnostics.resetForTest();
    supportDirectory.deleteSync(recursive: true);
  });

  Future<String> readAppLog() =>
      (Diagnostics.logger as FileDiagnosticLogger).readAll();

  test('두 번째 init 은 첫 init 이 파일을 잡을 때까지 기다림', () async {
    final firstInit = Diagnostics.init();
    var isSecondInitDone = false;
    final secondInit = Diagnostics.init().then((_) => isSecondInitDone = true);

    await Future<void>.delayed(Duration.zero);
    expect(isSecondInitDone, isFalse);

    pathLookupGate.complete();
    await Future.wait([firstInit, secondInit]);
    Diagnostics.log('app', 'app start after second init');

    expect(await readAppLog(), contains('app start after second init'));
  });

  test('파일을 잡기 전에 남긴 줄은 버리지 않고 순서대로 씀', () async {
    final firstInit = Diagnostics.init();
    Diagnostics.log('app', 'line while path pending');
    Diagnostics.log('device', 'line two while path pending');

    pathLookupGate.complete();
    await firstInit;

    final appLog = await readAppLog();
    expect(appLog, contains('line while path pending'));
    expect(
      appLog.indexOf('line while path pending'),
      lessThan(appLog.indexOf('line two while path pending')),
    );
  });
}
