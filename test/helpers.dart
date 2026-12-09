import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soon_deeper/app/app.dart';
import 'package:soon_deeper/app/settings.dart';

/// Builds the whole app with in-memory prefs and a forced [locale].
Widget testApp({Locale? locale}) {
  SharedPreferences.setMockInitialValues({});
  return ProviderScope(
    overrides: [
      settingsProvider.overrideWith(() => SettingsNotifier(initial: AppSettings(locale: locale))),
    ],
    child: const SoonDeeperApp(),
  );
}
