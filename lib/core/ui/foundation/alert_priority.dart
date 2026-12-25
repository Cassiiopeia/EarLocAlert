import 'package:flutter/foundation.dart';

/// 도착 알림 우선: 울리는 동안 위에 겹치는 것(안내·시트·창·스낵바·광고·스토어 창)은 열지 않음 (#504)
/// 값은 앱 루트가 알림 세션을 따라 바꿈 (한 곳)
abstract final class AlertPriority {
  static final ValueNotifier<bool> isAlertRinging = ValueNotifier(false);
}
