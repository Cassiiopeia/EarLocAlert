import 'dart:io' show Platform;

/// 다시 깨우기를 쓸 수 있는 기기인가 (#562): Android, iOS 25 이하
///
/// iOS 26+ 는 잠금 화면 알람 경로를 실기기로 확인하지 못해 옛 동작 유지.
/// 판별하지 못한 iOS 버전도 숨김
bool isSnoozeSupported({bool? isIOS, String? osVersion}) {
  if (!(isIOS ?? Platform.isIOS)) return true;
  // 예: "Version 18.7.8 (Build 22H20)"
  final major = int.tryParse(
    RegExp(r'\d+').stringMatch(osVersion ?? Platform.operatingSystemVersion) ??
        '',
  );
  return major != null && major < _firstHiddenIosVersion;
}

const _firstHiddenIosVersion = 26;
