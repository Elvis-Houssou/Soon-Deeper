import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soon_deeper/app/app.dart';
import 'package:soon_deeper/app/providers.dart';
import 'package:soon_deeper/app/settings.dart';
import 'package:soon_deeper/data/database.dart';

/// Builds the whole app with in-memory prefs and database and a forced [locale].
UncontrolledProviderScope testApp({Locale? locale}) {
  SharedPreferences.setMockInitialValues({});
  final db = AppDatabase.memory();
  final container = ProviderContainer(overrides: [
    settingsProvider.overrideWith(() => SettingsNotifier(initial: AppSettings(locale: locale))),
    databaseProvider.overrideWithValue(db),
  ]);
  return UncontrolledProviderScope(container: container, child: const SoonDeeperApp());
}

ProviderContainer containerOf(Widget app) => (app as UncontrolledProviderScope).container;

/// Creates a note through the app's repository.
Future<String> seedNote(Widget app, {required String title, required String plainText}) async {
  final repo = containerOf(app).read(noteRepositoryProvider);
  final id = await repo.createNote();
  await repo.saveContent(id, title: title, plainText: plainText);
  return id;
}
