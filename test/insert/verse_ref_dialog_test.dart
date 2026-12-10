import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/data/database.dart';
import 'package:soon_deeper/data/note_repository.dart';
import 'package:soon_deeper/data/verse_index_repository.dart';
import 'package:soon_deeper/editor/note_document.dart';
import 'package:super_editor/super_editor.dart';

import '../helpers.dart';

Future<void> tapKey(WidgetTester t, String key) async {
  await t.ensureVisible(find.byKey(Key(key)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(Key(key)));
  await t.pumpAndSettle();
}

Future<Widget> openVerseField(WidgetTester t, {Future<void> Function(Widget app)? seed}) async {
  t.view.physicalSize = const Size(420, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final app = testApp(locale: const Locale('fr'));
  if (seed != null) await t.runAsync(() => seed(app));
  await t.pumpWidget(app);
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('newNote')));
  await t.pumpAndSettle();
  await tapKey(t, 'mode-insert');
  await tapKey(t, 'insert-verse');
  return app;
}

void main() {
  test('récents : références des notes les plus récentes d’abord, sans doublon', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final notes = NoteRepository(db);
    final a = await notes.createNote();
    await notes.saveContent(a, title: 'a', plainText: 'Jean 3:16 et Romains 8:37');
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    final b = await notes.createNote();
    await notes.saveContent(b, title: 'b', plainText: 'Psaume 23');
    final refs = await VerseIndexRepository(db).recentRefs();
    expect(refs.first.book, 'PSA');
    expect(refs.map((r) => r.book), containsAll(['JHN', 'ROM']));
    expect(refs.length, 3);
  });

  testWidgets('taper « jea » propose Jean', (t) async {
    await openVerseField(t);
    await t.enterText(find.byKey(const Key('verseRefField')), 'jea');
    await t.pumpAndSettle();
    await tapKey(t, 'book-JHN');
    expect(t.widget<TextField>(find.byKey(const Key('verseRefField'))).controller!.text, 'Jean ');
    await unmountApp(t);
  });

  testWidgets('référence non reconnue : OK reste éteint', (t) async {
    await openVerseField(t);
    await t.enterText(find.byKey(const Key('verseRefField')), 'blabla 4');
    await t.pumpAndSettle();
    expect(find.text('Référence non reconnue'), findsOneWidget);
    expect(t.widget<FilledButton>(find.byKey(const Key('verseRefOk'))).onPressed, isNull);
    await unmountApp(t);
  });

  testWidgets('un récent insère ce verset', (t) async {
    await openVerseField(t, seed: (app) => seedNote(app, title: 'Vainqueurs', plainText: 'Romains 8:37'));
    await tapKey(t, 'recent-ROM-8-37');
    final ed = t.widget<SuperEditor>(find.byKey(const Key('noteBody'))).editor;
    final v = ed.context.document.where((n) => n.getMetadataValue('blockType') == verseAttribution).single;
    expect(v.getMetadataValue('book'), 'ROM');
    expect(v.getMetadataValue('verseStart'), 37);
    await unmountApp(t);
  });
}
