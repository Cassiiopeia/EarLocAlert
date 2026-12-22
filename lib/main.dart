import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/ui/foundation/app_accent_controller.dart';
import 'core/ui/foundation/app_accent_preference.dart';
import 'core/ui/foundation/app_theme_controller.dart';
import 'core/ui/foundation/app_theme_preference.dart';
import 'core/l10n/app_language_controller.dart';
import 'core/l10n/app_language_store.dart';
import 'app/splash_overlay.dart';
import 'core/diagnostics/diagnostics.dart';
import 'core/entitlement/feature_access_controller.dart';
import 'core/entitlement/pro_entitlement.dart';
import 'app/background/watch_engine_entrypoint.dart' as watch_engine;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 첫 프레임 전 준비 4개를 함께 기다린다 (#396) — 핀 디코드와 SharedPreferences 첫 로드가 서로를 기다리지 않게
  //
  // 스플래시 핀 미리 디코드 (이슈 #150).
  // **여기서 기다리는 동안 화면에는 네이티브 스플래시가 그대로 떠 있다** —
  // 빈 화면이 보이는 대기가 아니다. 반대로 데우지 않으면 첫 프레임에
  // 핀 없는 검은 판이 잠깐 뜬다. 상한이 걸려 있어 실패해도 앱은 뜬다.
  //
  // 앱 언어를 첫 프레임 전에 읽는다 (이슈 #163). 비동기로 읽으면 기기 언어로
  // 그려졌다가 바뀌는 깜빡임이 생긴다. 읽기에 실패해도 기기 언어로 뜬다.
  // 화면 모드도 같은 이유로 첫 프레임 전에 읽는다 (이슈 #272)
  // 무료/프로도 첫 프레임 전에 읽는다 — 잠긴 화면이 열렸다 닫히는 깜빡임 방지 (#294)
  final (_, language, themePreference, accentPreference, proSource) = await (
    SplashOverlay.warmUp(),
    const AppLanguageStore().read(),
    const AppThemeStore().read(),
    const AppAccentStore().read(),
    _readInitialProSource(),
  ).wait;

  runApp(
    ProviderScope(
      overrides: [
        appLanguageInitialProvider.overrideWithValue(language),
        appThemeInitialProvider.overrideWithValue(themePreference),
        appAccentInitialProvider.overrideWithValue(accentPreference),
        proEntitlementInitialProvider.overrideWithValue(proSource),
      ],
      child: const EarLocAlertApp(),
    ),
  );
}

/// 저장된 프로 출처 (#294). 디버그 강제값이 있으면 그것
Future<ProEntitlementSource> _readInitialProSource() async {
  final debugSource = debugProSourceOverride();
  if (debugSource != null) return debugSource;
  try {
    return await const ProEntitlementStore().read();
  } on Object catch (error) {
    // 읽기 실패 시 무료로 시작 — 시작 시 Play 조회가 다시 맞춘다
    Diagnostics.log('pro', 'entitlement read failed error=$error');
    return ProEntitlementSource.none;
  }
}

/// 감시 서비스가 띄우는 엔진의 진입점 (이슈 #93)
///
/// **왜 `main.dart` 에 있나** — 네이티브는 이 함수를 라이브러리 경로와
/// 이름으로 찾는다(`WatchEngine.kt`). 그런데 Dart 컴파일러는 **어떤
/// 진입점에서도 도달할 수 없는 라이브러리를 번들에서 통째로 제외한다.**
/// `@pragma('vm:entry-point')` 는 함수가 트리셰이킹되는 것을 막을 뿐,
/// 라이브러리가 애초에 포함되지 않는 것은 막지 못한다.
///
/// 실제로 구현 파일에 직접 두었더니 엔진 부팅이 이렇게 실패했다:
///
/// ```
/// Dart_LookupLibrary: library '...watch_engine_entrypoint.dart' not found
/// Could not create root isolate
/// ```
///
/// 증상은 **"지오펜스 이벤트는 받는데 판정이 하나도 안 도는 것"** 이라
/// 원인을 찾기 어렵다. `main.dart` 는 항상 번들에 있으므로 여기 두고,
/// 실제 구현은 `watch_engine_entrypoint.dart` 에 그대로 둔다 — 이 파일이
/// import 되므로 그쪽 라이브러리도 함께 살아난다.
@pragma('vm:entry-point')
void watchEngineMain() => watch_engine.watchEngineMain();
