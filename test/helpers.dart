import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soon_deeper/app/app.dart';
export 'package:soon_deeper/app/providers.dart';
import 'package:soon_deeper/app/providers.dart';
import 'package:soon_deeper/app/settings.dart';
import 'package:soon_deeper/data/database.dart';
import 'package:soon_deeper/data/models.dart';
import 'package:soon_deeper/data/note_repository.dart';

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

Future<List<NoteSummary>> searchIn(Widget app, String query) =>
    containerOf(app).read(noteRepositoryProvider).search(query);

Future<void> trashIn(Widget app, String id) => containerOf(app).read(noteRepositoryProvider).trashNote(id);

/// Navigates the running app to [location].
Future<void> goTo(WidgetTester t, String location) async {
  await t.pumpAndSettle();
  containerOf(t.widget(find.byType(UncontrolledProviderScope))).read(routerProvider).push(location);
  await t.pumpAndSettle();
}

Future<void> openNote(WidgetTester t, String id) => goTo(t, '/note/$id');

/// Records saveContent calls; everything else is unsupported.
class FakeNoteRepository implements NoteRepository {
  final saves = <({String id, String title, String plainText})>[];

  @override
  Future<void> saveContent(String id, {required String title, required String plainText}) async =>
      saves.add((id: id, title: title, plainText: plainText));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
