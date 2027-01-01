import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'shared/l10n/l10n.dart';
import 'shared/state/settings_state.dart';
import 'shared/tavern/tavern_settings.dart';
import 'shared/ui/tavern/tavern_home_page.dart';
import 'shared/ui/theme/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ProviderScope(overrides: [standaloneTavernProvider.overrideWithValue(true)], child: const TavernApp()));
}

class TavernApp extends ConsumerStatefulWidget {
  const TavernApp({super.key});

  @override
  ConsumerState<TavernApp> createState() => _TavernAppState();
}

class _TavernAppState extends ConsumerState<TavernApp> {
  late final AppLifecycleListener lifecycle;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(
      onResume: () {
        unawaited(ref.read(tavernSettingsProvider.notifier).recoverHeaders());
      },
    );
  }

  @override
  void dispose() {
    lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = AppLocale.resolve(null, WidgetsBinding.instance.platformDispatcher.locales);
    AppLocale.use(locale);
    final glyphs = AppLocale.glyphLocaleFor(locale);
    final channelsReady = ref.watch(tavernSettingsProvider.select((s) => s.loaded));
    final settingsReady = ref.watch(settingsProvider.select((s) => s.loaded));
    return MaterialApp(
      title: '酒馆',
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(locale: locale, glyphLocale: glyphs),
      darkTheme: buildDarkTheme(locale: locale, glyphLocale: glyphs),
      locale: AppLocale.delegateLocale(locale),
      supportedLocales: AppLocale.supported,
      localizationsDelegates: const [L10n.delegate, ...GlobalMaterialLocalizations.delegates],
      home: channelsReady && settingsReady
          ? const TavernHomePage()
          : const Scaffold(body: Center(child: CircularProgressIndicator.adaptive())),
    );
  }
}
