import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soon_deeper/app/settings.dart';

void main() {
  test('par défaut : thème système, langue appareil, papier quadrillé', () async {
    SharedPreferences.setMockInitialValues({});
    final c = ProviderContainer();
    final s = c.read(settingsProvider);
    expect(s.themeMode, ThemeMode.system);
    expect(s.locale, isNull);
    expect(s.defaultPaper, Paper.grid);
  });

  test('le choix du thème sombre est persisté', () async {
    SharedPreferences.setMockInitialValues({});
    final c = ProviderContainer();
    await c.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme_mode'), 'dark');
  });

  test('onboarded lu au démarrage', () async {
    SharedPreferences.setMockInitialValues({'onboarded': true, 'default_paper': 'lined'});
    final s = AppSettings.fromPrefs(await SharedPreferences.getInstance());
    expect(s.onboarded, isTrue);
    expect(s.defaultPaper, Paper.lined);
    SharedPreferences.setMockInitialValues({});
    expect(AppSettings.fromPrefs(await SharedPreferences.getInstance()).onboarded, isFalse);
  });
}
