import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../diagnostics/diagnostics.dart';
import 'app_accent_preference.dart';

part 'app_accent_controller.g.dart';

/// 앱 시작 전에 읽은 값을 main 이 덮어쓴다 — 첫 프레임부터 고른 색으로 그린다
@Riverpod(keepAlive: true)
AppAccentPreference appAccentInitial(Ref ref) => AppAccentPreference.mint;

@Riverpod(keepAlive: true)
AppAccentStore appAccentStore(Ref ref) => const AppAccentStore();

/// 고른 강조 색 (#329). 등급 적용은 app 계층이 함 (무료면 민트로 표시)
@Riverpod(keepAlive: true)
class AppAccentController extends _$AppAccentController {
  @override
  AppAccentPreference build() => ref.watch(appAccentInitialProvider);

  Future<void> select(AppAccentPreference next) async {
    if (state == next) return;
    state = next;
    Diagnostics.log('settings', 'accent color changed to=${next.storageValue}');
    try {
      await ref.read(appAccentStoreProvider).write(next);
    } on Object catch (error) {
      Diagnostics.log('settings', 'accent color save failed error=$error');
    }
  }
}
