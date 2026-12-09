import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum Paper { grid, blank }

class AppSettings {
  const AppSettings({this.themeMode = ThemeMode.system, this.locale, this.defaultPaper = Paper.grid});

  final ThemeMode themeMode;

  /// null = follow the device language.
  final Locale? locale;
  final Paper defaultPaper;

  AppSettings copyWith({ThemeMode? themeMode, Locale? Function()? locale, Paper? defaultPaper}) =>
      AppSettings(
        themeMode: themeMode ?? this.themeMode,
        locale: locale != null ? locale() : this.locale,
        defaultPaper: defaultPaper ?? this.defaultPaper,
      );
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

class SettingsNotifier extends Notifier<AppSettings> {
  /// [initial] skips loading from disk (tests).
  SettingsNotifier({this.initial});

  final AppSettings? initial;

  static const _kTheme = 'theme_mode', _kLocale = 'locale', _kPaper = 'default_paper';

  @override
  AppSettings build() {
    if (initial != null) return initial!;
    _load();
    return const AppSettings();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!ref.mounted) return;
    final loc = p.getString(_kLocale);
    state = AppSettings(
      themeMode: ThemeMode.values.asNameMap()[p.getString(_kTheme)] ?? ThemeMode.system,
      locale: loc == null ? null : Locale(loc),
      defaultPaper: Paper.values.asNameMap()[p.getString(_kPaper)] ?? Paper.grid,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await (await SharedPreferences.getInstance()).setString(_kTheme, mode.name);
  }

  Future<void> setLocale(Locale? locale) async {
    state = state.copyWith(locale: () => locale);
    final p = await SharedPreferences.getInstance();
    locale == null ? await p.remove(_kLocale) : await p.setString(_kLocale, locale.languageCode);
  }

  Future<void> setDefaultPaper(Paper paper) async {
    state = state.copyWith(defaultPaper: paper);
    await (await SharedPreferences.getInstance()).setString(_kPaper, paper.name);
  }
}
