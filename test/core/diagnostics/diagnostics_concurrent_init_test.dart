import 'dart:async';
import 'dart:io';

import 'package:ear_loc_alert/core/diagnostics/diagnostics.dart';
import 'package:ear_loc_alert/core/diagnostics/file_diagnostic_logger.dart';
import 'package:ear_loc_alert/core/diagnostics/report_redactor.dart';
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

  test('문제 신고 첨부: 위치를 함께 보내지 않으면 좌표·장소 이름·계정이 없음 (#524)', () {
    const report = '''
id=1a2b3c4d-0000-4000-8000-000000000000 name="우리 회사" lat=37.12345 lng=127.54321 radius=300m
at=2026-12-29T00:00:00.000Z type=enter place="지운 장소" place_id=1a2b3c4d notified=true
pending_alert.latitude=37.12345
pending_alert.place_name=우리 회사, 본가
account=someone@example.com
state transition place=1a2b3c4d name=우리 회사 outside -> inside lat=37.12345 lng=127.54321 acc=12m
decision place=1a2b3c4d name=우리 회사 transition=enter -> alert (direction=enter)
picker search result picked name=광화문 역 37.57161,126.97690
saved place=1a2b3c4d name=우리 회사 coords=37.12345,127.54321/300m
alarm skipped place=우리 회사 reason=failed
  region id=1a2b3c4d lat=37.12345 lng=127.54321 radius=300m entry=true
''';

    final redacted = ReportRedactor.redactAccount(
      ReportRedactor.redactPlaceLocation(report),
    );

    for (final secret in [
      '37.1',
      '127.5',
      '37.57',
      '126.97',
      '우리 회사',
      '지운 장소',
      '본가',
      '광화문',
      'someone@',
    ]) {
      expect(redacted, isNot(contains(secret)), reason: secret);
    }
    // 진단에 필요한 값은 남음
    for (final kept in [
      'place_id=1a2b3c4d',
      'place=1a2b3c4d',
      'radius=300m',
      'acc=12m',
      'outside -> inside',
      'notified=true',
      'reason=failed',
    ]) {
      expect(redacted, contains(kept), reason: kept);
    }
    // ignore: avoid_print
    print(redacted);
  });
}
