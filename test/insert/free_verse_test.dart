import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/editor/note_document.dart';
import 'package:soon_deeper/ink/ink_canvas.dart';
import 'package:soon_deeper/ink/ink_controller.dart';
import 'package:soon_deeper/ink/ink_model.dart';
import 'package:soon_deeper/note/note_screen.dart';
import 'package:super_editor/super_editor.dart';

import '../helpers.dart';
import '../note/verse_layout_test.dart' show editorOf, openVerseNote, tapAtText;

InkController inkOf(WidgetTester t) => t.widget<InkCanvas>(find.byType(InkCanvas)).controller;
List<PageItem> verseItems(WidgetTester t) => inkOf(t).layer.items.where((i) => i.kind == PageItemKind.verse).toList();
bool hasVerseBlock(WidgetTester t) =>
    editorOf(t).context.document.any((n) => n.getMetadataValue('blockType') == verseAttribution);

Future<void> tapKey(WidgetTester t, String key) async {
  await t.ensureVisible(find.byKey(Key(key)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(Key(key)));
  await t.pumpAndSettle();
}

/// Opens the verse note and frees its verse.
Future<Widget> floated(WidgetTester t) async {
  final app = await openVerseNote(t);
  await tapAtText(t, find.textContaining('PHILIPPIENS 4:7').first);
  await tapKey(t, 'verseStyleButton');
  await tapKey(t, 'verseFloat');
  return app;
}

void main() {
  testWidgets('placer librement : le verset devient un objet de la page', (t) async {
    await floated(t);
    expect(hasVerseBlock(t), isFalse);
    final v = verseItems(t).single;
    expect(v.text, 'Et la paix de Dieu');
    expect(find.byKey(Key('item-${v.id}')), findsOneWidget);
    expect(find.textContaining('PHILIPPIENS 4:7'), findsWidgets);
    await unmountApp(t);
  });

  testWidgets('verset libre enregistré, cherchable et rouvert', (t) async {
    final app = await floated(t);
    final id = t.widget<NoteScreen>(find.byType(NoteScreen)).noteId;
    await unmountApp(t);
    final n = (await t.runAsync(() => containerOf(app).read(noteRepositoryProvider).getNote(id)))!;
    expect(n.inkJson, contains('"k":"verse"'));
    expect((await t.runAsync(() => searchIn(app, 'paix de Dieu')))!.map((s) => s.id), [id]);
  });

  testWidgets('remettre dans le texte', (t) async {
    await floated(t);
    await tapKey(t, 'verseInline');
    expect(verseItems(t), isEmpty);
    expect(hasVerseBlock(t), isTrue);
    await unmountApp(t);
  });

  testWidgets('appui long sur un verset libre le saisit, en mode Texte', (t) async {
    await floated(t);
    await tapKey(t, 'mode-text');
    final v = verseItems(t).single;
    inkOf(t).selectItem(null);
    await t.longPress(find.byKey(Key('item-${v.id}')));
    await t.pumpAndSettle();
    expect(inkOf(t).selectedItemId, v.id);
    expect(find.byKey(const Key('insertPalette')), findsOneWidget);
    await unmountApp(t);
  });

  testWidgets('modifier le texte d’un verset libre', (t) async {
    await floated(t);
    await tapKey(t, 'verseItemEdit');
    await t.enterText(find.byKey(const Key('verseItemText')), 'Que la paix de Christ');
    await tapKey(t, 'verseItemOk');
    expect(verseItems(t).single.text, 'Que la paix de Christ');
    await unmountApp(t);
  });

  testWidgets('un verset réglé à ½ garde sa largeur une fois libre', (t) async {
    await openVerseNote(t);
    await tapAtText(t, find.textContaining('PHILIPPIENS 4:7').first);
    await tapKey(t, 'verseStyleButton');
    await tapKey(t, 'verseWidth-50');
    final half = t.getRect(find.byKey(Key('verseBox-${editorOf(t).context.document.first.id}'))).width;
    await tapKey(t, 'verseFloat');
    final v = verseItems(t).single;
    expect(t.getRect(find.byKey(Key('item-${v.id}'))).width, closeTo(half, 2));
    await unmountApp(t);
  });
}
