import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Page backgrounds. Stored by name: keep existing names.
enum Paper { blank, grid, lined, dotted, parchment, abyss, dawn, photo, color }

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.locale,
    this.defaultPaper = Paper.grid,
    this.defaultVerseStyleId = 'surligne',
    this.onboarded = false,
  });

  /// Settings saved on this device.
  static AppSettings fromPrefs(SharedPreferences p) {
    final loc = p.getString(SettingsNotifier._kLocale);
    return AppSettings(
      themeMode: ThemeMode.values.asNameMap()[p.getString(SettingsNotifier._kTheme)] ?? ThemeMode.system,
      locale: loc == null ? null : Locale(loc),
      defaultPaper: Paper.values.asNameMap()[p.getString(SettingsNotifier._kPaper)] ?? Paper.grid,
      defaultVerseStyleId: p.getString(SettingsNotifier._kVerse) ?? 'surligne',
      onboarded: p.getBool(SettingsNotifier._kOnboarded) ?? false,
    );
  }

  final ThemeMode themeMode;

  /// null = follow the device language.
  final Locale? locale;
  final Paper defaultPaper;

  /// Style of verses that have no style of their own.
  final String defaultVerseStyleId;

  /// The welcome screens were completed.
  final bool onboarded;

  AppSettings copyWith({
    ThemeMode? themeMode,
    Locale? Function()? locale,
    Paper? defaultPaper,
    String? defaultVerseStyleId,
    bool? onboarded,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    locale: locale != null ? locale() : this.locale,
    defaultPaper: defaultPaper ?? this.defaultPaper,
    defaultVerseStyleId: defaultVerseStyleId ?? this.defaultVerseStyleId,
    onboarded: onboarded ?? this.onboarded,
  );
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

class SettingsNotifier extends Notifier<AppSettings> {
  /// [initial] skips loading from disk (tests).
  SettingsNotifier({this.initial});

  final AppSettings? initial;

  static const _kTheme = 'theme_mode',
      _kLocale = 'locale',
      _kPaper = 'default_paper',
      _kVerse = 'default_verse_style',
      _kOnboarded = 'onboarded';

  @override
  AppSettings build() {
    if (initial != null) return initial!;
    _load();
    return const AppSettings();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!ref.mounted) return;
    state = AppSettings.fromPrefs(p);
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

  Future<void> setDefaultVerseStyle(String id) async {
    state = state.copyWith(defaultVerseStyleId: id);
    await (await SharedPreferences.getInstance()).setString(_kVerse, id);
  }

  Future<void> setOnboarded() async {
    state = state.copyWith(onboarded: true);
    await (await SharedPreferences.getInstance()).setBool(_kOnboarded, true);
  }
}
