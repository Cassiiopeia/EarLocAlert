import 'diagnostic_log_file.dart';
import 'diagnostics.dart';

/// iOS 에는 `diagnostic.log` 를 쓰는 곳이 없음 (#231 이전 기록만 남음). 합계 상한을 위해 지움 (#524)
Future<void> deleteUnusedIosLogs() async {
  try {
    final current = await DiagnosticLogFile.resolve();
    final archive = await DiagnosticLogFile.resolveArchive();
    for (final file in [current, ?archive]) {
      if (await file.exists()) await file.delete();
    }
  } on Object catch (error) {
    Diagnostics.log('app', 'unused ios log delete failed error=$error');
  }
}
