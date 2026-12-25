import 'bluetooth_device_registry.dart';

/// 출력 장치 하나. 플랫폼 타입을 판정 규칙에서 떼어 냄
enum OutputKind {
  /// 유선·USB 이어폰, 보청기: 묻지 않고 소리
  personal,

  /// 블루투스 미디어(A2DP·LE): 이어폰인지 스피커인지 기기가 알려 주지 않음
  bluetoothMedia,

  /// 블루투스 통화(SCO·HFP)
  bluetoothCall,

  /// 내장 스피커·차량 오디오·HDMI 등
  other,
}

typedef AudioOutput = ({OutputKind kind, String name});

/// 알림 소리를 낼 수 있는지 판정에 쓰는 블루투스 출력. 미디어가 있으면 통화용은 보지 않음
/// (워치처럼 통화만 되는 기기가 이어폰 소리를 막지 않게)
List<AudioOutput> relevantBluetooth(List<AudioOutput> outputs) {
  final media = [
    for (final output in outputs)
      if (output.kind == OutputKind.bluetoothMedia) output,
  ];
  if (media.isNotEmpty) return media;
  return [
    for (final output in outputs)
      if (output.kind == OutputKind.bluetoothCall) output,
  ];
}

/// 순수 함수 (#516). 블루투스가 붙어 있으면 그중 하나라도 걸릴 때 무음 (소리가 어디로 갈지 고를 수 없음).
/// - 쓰던 사람: "스피커" 라고 답한 기기만 걸림. 안 물은·답 안 한 기기는 예전처럼 소리
/// - 새 설치: "이어폰" 으로 확인하지 않은 기기는 모두 걸림
bool canPlaySound(
  List<AudioOutput> outputs,
  BluetoothDeviceRecords records,
) {
  final hasPersonal = outputs.any((o) => o.kind == OutputKind.personal);
  final bluetooth = relevantBluetooth(outputs);
  if (bluetooth.isEmpty) return hasPersonal;
  return bluetooth.every((o) {
    final kind = records.kinds[o.name];
    return records.isStrict
        ? kind == BluetoothDeviceKind.earphone
        : kind != BluetoothDeviceKind.speaker;
  });
}
