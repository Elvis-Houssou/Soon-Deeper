import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'router.dart';
import 'settings.dart';
import 'theme.dart';

final routerProvider = Provider<GoRouter>((ref) => buildRouter());

class SoonDeeperApp extends ConsumerWidget {
  const SoonDeeperApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    return MaterialApp.router(
      onGenerateTitle: (c) => AppLocalizations.of(c).appName,
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: s.themeMode,
      locale: s.locale,
      // English first: it is the fallback for unsupported device languages.
      supportedLocales: const [Locale('en'), Locale('fr')],
      localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
      routerConfig: ref.watch(routerProvider),
    );
  }
}
