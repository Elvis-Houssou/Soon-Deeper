import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soon_deeper/app/app.dart';
export 'package:soon_deeper/app/providers.dart';
import 'package:soon_deeper/app/providers.dart';
import 'package:soon_deeper/app/settings.dart';
import 'package:soon_deeper/data/database.dart';
import 'package:soon_deeper/data/image_store.dart';
import 'package:soon_deeper/data/models.dart';
import 'package:soon_deeper/data/note_repository.dart';
import 'package:soon_deeper/editor/note_document.dart';
import 'package:super_editor/super_editor.dart';
import 'package:super_editor/super_editor_test.dart';

/// Builds the whole app with in-memory prefs and database and a forced [locale].
UncontrolledProviderScope testApp({Locale? locale, bool onboarded = true, List<Override> overrides = const []}) {
  SharedPreferences.setMockInitialValues({});
  final db = AppDatabase.memory();
  final container = ProviderContainer(
    overrides: [
      settingsProvider.overrideWith(
        () => SettingsNotifier(
          initial: AppSettings(locale: locale, onboarded: onboarded),
        ),
      ),
      databaseProvider.overrideWithValue(db),
      imageStoreProvider.overrideWithValue(ImageStore(Directory.systemTemp.createTempSync('sd_store'))),
      ...overrides,
    ],
  );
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

/// Creates a note whose body is [document] (rich editor JSON).
Future<String> seedRichNote(Widget app, {required String title, required MutableDocument document}) async {
  final repo = containerOf(app).read(noteRepositoryProvider);
  final id = await repo.createNote();
  await repo.saveContent(id, title: title, plainText: plainTextOf(document), documentJson: documentToJson(document));
  return id;
}

/// Opens the first note titled [title].
Future<void> openNoteByTitle(WidgetTester t, Widget app, String title) async {
  final notes = await containerOf(app).read(noteRepositoryProvider).watchNotes(const NoteFilter()).first;
  await openNote(t, notes.firstWhere((n) => n.title == title).id);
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

/// Types [text] at the end of the note body, through the real input path.
Future<void> typeInBody(WidgetTester t, String text) async {
  final doc = t.widget<SuperEditor>(find.byKey(const Key('noteBody'))).editor.context.document;
  final last = doc.last as TextNode;
  await t.placeCaretInParagraph(last.id, last.text.length);
  await t.typeImeText(text);
}

/// Unmounts the app and lets the editor finish its dispose-time frame callback.
Future<void> unmountApp(WidgetTester t) async {
  // Paused apps draw no frames: walk back to resumed first.
  for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
    t.binding.handleAppLifecycleStateChanged(s);
  }
  await t.pumpWidget(const SizedBox());
  await t.pump();
}

/// Records saveContent calls; everything else is unsupported.
class FakeNoteRepository implements NoteRepository {
  final saves = <({String id, String title, String plainText, String? inkJson})>[];

  @override
  Future<void> saveContent(
    String id, {
    required String title,
    required String plainText,
    String? documentJson,
    String? inkJson,
  }) async => saves.add((id: id, title: title, plainText: plainText, inkJson: inkJson));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
