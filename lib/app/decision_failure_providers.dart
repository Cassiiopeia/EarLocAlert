import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'decision_failure_recovery.dart';

part 'decision_failure_providers.g.dart';

/// 알림 판정 연속 실패 시 감시를 다시 켜는 서비스 (#429)
@riverpod
DecisionFailureRecovery decisionFailureRecovery(Ref ref) =>
    DecisionFailureRecovery();
