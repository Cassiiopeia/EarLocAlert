import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 알람 판정용 파일 폴더: {앱 지원 폴더}/alarm (#430)
///
/// 스냅샷·장소별 상태 파일이 여기 있다. DB 와 별개라 DB 가 잠기거나 깨져도 판정 가능.
/// 문서 폴더가 아닌 지원 폴더 (iOS 사용자 파일·iCloud 백업 대상 아님)
Future<Directory> alarmFilesDirectory() async {
  final supportDirectory = await getApplicationSupportDirectory();
  return Directory(p.join(supportDirectory.path, 'alarm'));
}

/// 장소별 안/밖 상태 파일 폴더: {alarm 폴더}/states (#430)
Future<Directory> alarmStatesDirectory() async {
  final alarmDirectory = await alarmFilesDirectory();
  return Directory(p.join(alarmDirectory.path, 'states'));
}
