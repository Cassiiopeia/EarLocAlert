import 'dart:ui' show PlatformDispatcher;

import '../../core/diagnostics/diagnostics.dart';
import '../../core/l10n/app_language_store.dart';
import '../../core/l10n/l10n.dart';
import '../../core/l10n/locale_resolver.dart';

/// 알림 문구의 언어를 구한다 (이슈 #163).
///
/// 백그라운드 isolate 는 `BuildContext` 가 없고 저장소 캐시도 앱과 따로라,
/// 저장된 언어를 **다시 읽어** 최신 값을 본다. **문구를 못 구해도 알림은
/// 반드시 나가야 하므로** 어떤 실패든 삼키고 영어로 떨어진다.
Future<AppLocalizations> loadBackgroundStrings() async {
  try {
    final language = await const AppLanguageStore().readFresh();
    final locale = resolveAppLocale(
      language,
      PlatformDispatcher.instance.locales,
    );
    Diagnostics.log(
      'notify',
      'notification language preference=${language.storageValue} '
          'resolved=${locale.languageCode}',
    );
    return AppStrings.forLocale(locale);
  } on Object catch (error) {
    Diagnostics.log('notify', 'notification language lookup failed $error');
    return AppStrings.forLocale(fallbackAppLocale);
  }
}
