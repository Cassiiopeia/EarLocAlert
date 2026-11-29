import 'package:ear_loc_alert/core/diagnostics/diagnostic_logger.dart';
import 'package:ear_loc_alert/core/diagnostics/diagnostics.dart';
import 'package:ear_loc_alert/core/platform/channel_names.dart';
import 'package:ear_loc_alert/features/alert/data/system_volume_channel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// 남긴 줄을 메모리에 모으는 로거
class _RecordingLogger implements DiagnosticLogger {
  final lines = <String>[];

  @override
  Future<void> log(String tag, String message) async =>
      lines.add('[$tag] $message');

  @override
  Future<String> readAll() async => lines.join('\n');

  @override
  Future<void> clear() async => lines.clear();
}

// 알림 경로에서 삼킨 실패 (#396): 기록이 없으면 "왜 소리가 작았나"를 영영 모름
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(ChannelNames.systemVolume);
  late _RecordingLogger logger;

  setUp(() {
    Diagnostics.resetForTest();
    logger = _RecordingLogger();
    Diagnostics.overrideLogger(logger);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    Diagnostics.resetForTest();
  });

  test('시스템 볼륨 올리기 실패(Android 방해금지 등)는 던지지 않고 사유를 남긴다', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          throw PlatformException(code: 'SecurityException');
        });

    await const SystemVolumeChannel().raiseTo(0.8);
    await Future<void>.delayed(Duration.zero);

    expect(
      logger.lines,
      contains(
        allOf(
          contains('[sound] system volume call failed'),
          contains('method=raiseSystemVolume'),
          contains('SecurityException'),
        ),
      ),
    );
  });

  test('iOS 처럼 채널이 없으면 정상 경로라 기록하지 않는다', () async {
    // 핸들러 미등록 = MissingPluginException
    await const SystemVolumeChannel().restore();
    await Future<void>.delayed(Duration.zero);

    expect(logger.lines, isEmpty);
  });
}
