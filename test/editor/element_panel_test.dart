import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/editor/note_document.dart';
import 'package:soon_deeper/library/library_screen.dart';
import 'package:super_editor/super_editor.dart';

import '../helpers.dart';

Editor editorOf(WidgetTester t) => t.widget<SuperEditor>(find.byKey(const Key('noteBody'))).editor;

ParagraphNode verse(String id, String book, int ch, int v, String refText, String text) => ParagraphNode(
  id: id,
  text: AttributedText(text),
  metadata: {'blockType': verseAttribution, 'refText': refText, 'book': book, 'chapter': ch, 'verseStart': v},
);

/// A note with two verse blocks, opened, caret in the first verse.
Future<Widget> openTwoVerses(WidgetTester t, {double width = 1280}) async {
  t.view.physicalSize = Size(width, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final app = testApp(locale: const Locale('fr'));
  final doc = MutableDocument(
    nodes: [
      verse('a', 'PHP', 4, 7, 'Philippiens 4:7', 'Et la paix de Dieu'),
      ParagraphNode(id: 'p', text: AttributedText('entre les deux')),
      verse('b', 'JHN', 3, 16, 'Jean 3:16', 'Car Dieu a tant aimé'),
    ],
  );
  await seedRichNote(app, title: 'Paix', document: doc);
  await t.pumpWidget(app);
  await openNoteByTitle(t, app, 'Paix');
  editorOf(t).execute([
    ChangeSelectionRequest(
      DocumentSelection.collapsed(
        position: DocumentPosition(nodeId: idOf(t, 'a'), nodePosition: const TextNodePosition(offset: 2)),
      ),
      SelectionChangeType.placeCaret,
      SelectionReason.userInteraction,
    ),
  ]);
  await t.pumpAndSettle();
  return app;
}

/// Node ids are new on each load: 'a' is the first block, 'b' the last.
String idOf(WidgetTester t, String which) {
  final doc = editorOf(t).context.document;
  return which == 'a' ? doc.first.id : doc.last.id;
}

String? styleOf(WidgetTester t, String which) =>
    editorOf(t).context.document.getNodeById(idOf(t, which))!.getMetadataValue('styleId') as String?;

void main() {
  testWidgets('grand écran : le panneau change le style de ce verset seulement', (t) async {
    await openTwoVerses(t);
    expect(find.byKey(const Key('elementPanel')), findsOneWidget);
    expect(find.textContaining('Philippiens 4:7'), findsWidgets);
    await t.ensureVisible(find.byKey(const Key('style-neon')));
    await t.tap(find.byKey(const Key('style-neon')));
    await t.pumpAndSettle();
    expect(styleOf(t, 'a'), 'neon');
    expect(styleOf(t, 'b'), isNull);
    await unmountApp(t);
  });

  testWidgets('appliquer à tous les versets', (t) async {
    await openTwoVerses(t);
    await t.tap(find.byKey(const Key('style-cadre')));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const Key('applyToAll')));
    await t.tap(find.byKey(const Key('applyToAll')));
    await t.pumpAndSettle();
    expect(styleOf(t, 'a'), 'cadre');
    expect(styleOf(t, 'b'), 'cadre');
    await unmountApp(t);
  });

  testWidgets('utiliser par défaut', (t) async {
    final app = await openTwoVerses(t);
    await t.tap(find.byKey(const Key('style-bulle')));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const Key('makeDefault')));
    await t.tap(find.byKey(const Key('makeDefault')));
    await t.pumpAndSettle();
    expect(containerOf(app).read(settingsProvider).defaultVerseStyleId, 'bulle');
    await unmountApp(t);
  });

  testWidgets('voir les notes avec ce passage : bibliothèque filtrée', (t) async {
    await openTwoVerses(t);
    await t.ensureVisible(find.byKey(const Key('seeNotesWithPassage')));
    await t.tap(find.byKey(const Key('seeNotesWithPassage')));
    await t.pumpAndSettle();
    expect(find.byType(LibraryScreen), findsOneWidget);
    expect(find.text('Philippiens 4'), findsWidgets);
    await unmountApp(t);
  });

  testWidgets('retirer le style verset', (t) async {
    await openTwoVerses(t);
    await t.ensureVisible(find.byKey(const Key('unverse')));
    await t.tap(find.byKey(const Key('unverse')));
    await t.pumpAndSettle();
    final a = editorOf(t).context.document.first as TextNode;
    expect(a.getMetadataValue('blockType'), paragraphAttribution);
    expect(a.text.toPlainText(), 'Philippiens 4:7 Et la paix de Dieu');
    expect(find.byKey(const Key('elementPanel')), findsNothing);
    await unmountApp(t);
  });

  testWidgets('téléphone : bouton « Style du verset » puis feuille du bas', (t) async {
    await openTwoVerses(t, width: 375);
    expect(find.byKey(const Key('elementPanel')), findsNothing);
    await t.tap(find.byKey(const Key('verseStyleButton')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('elementPanel')), findsOneWidget);
    await t.tap(find.byKey(const Key('style-postit')));
    await t.pumpAndSettle();
    expect(styleOf(t, 'a'), 'postit');
    await unmountApp(t);
  });
}
