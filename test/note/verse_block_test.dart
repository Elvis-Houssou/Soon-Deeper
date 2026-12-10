import 'package:soon_deeper/editor/quick_styles.dart';
import 'package:soon_deeper/editor/formatting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_test_robots/flutter_test_robots.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/editor/note_document.dart';
import 'package:super_editor/super_editor.dart';
import 'package:super_editor/super_editor_test.dart';

import '../helpers.dart';

Editor editorOf(WidgetTester t) => t.widget<SuperEditor>(find.byKey(const Key('noteBody'))).editor;

List<DocumentNode> versesIn(WidgetTester t) => [
  for (final n in editorOf(t).context.document)
    if (n.getMetadataValue('blockType') == verseAttribution) n,
];

Future<Widget> openNewNote(WidgetTester t) async {
  final app = testApp(locale: const Locale('fr'));
  await t.pumpWidget(app);
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('newNote')));
  await t.pumpAndSettle();
  return app;
}

void main() {
  testWidgets('une ligne qui commence par une référence devient un verset à Entrée', (t) async {
    await openNewNote(t);
    await typeInBody(t, 'Jean 3:16 Car Dieu a tant aimé le monde');
    await t.pressEnter();
    await t.pumpAndSettle();
    final v = versesIn(t).single;
    expect(v.getMetadataValue('book'), 'JHN');
    expect(v.getMetadataValue('chapter'), 3);
    expect(v.getMetadataValue('verseStart'), 16);
    expect((v as TextNode).text.toPlainText(), 'Car Dieu a tant aimé le monde');
    expect(find.textContaining('JEAN 3:16'), findsWidgets);
    await unmountApp(t);
  });

  testWidgets('référence seule puis Entrée : le curseur va dans le texte du verset', (t) async {
    await openNewNote(t);
    await typeInBody(t, 'Jean 3:16');
    await t.pressEnter();
    await t.pumpAndSettle();
    final v = versesIn(t).single;
    expect(editorOf(t).context.document.nodeCount, 1);
    await t.typeImeText('Car Dieu');
    await t.pumpAndSettle();
    expect((editorOf(t).context.document.getNodeById(v.id) as TextNode).text.toPlainText(), 'Car Dieu');
    await unmountApp(t);
  });

  testWidgets('annuler juste après la conversion rend le paragraphe, sans reconversion', (t) async {
    await openNewNote(t);
    await typeInBody(t, 'Jean 3:16 Car Dieu a tant aimé le monde');
    await t.pressEnter();
    await t.pumpAndSettle();
    editorOf(t).undo();
    await t.pumpAndSettle();
    expect(versesIn(t), isEmpty);
    final first = editorOf(t).context.document.first as TextNode;
    expect(first.text.toPlainText(), 'Jean 3:16 Car Dieu a tant aimé le monde');
    await t.placeCaretInParagraph(first.id, 3);
    await t.placeCaretInParagraph(editorOf(t).context.document.last.id, 0);
    await t.pumpAndSettle();
    expect(versesIn(t), isEmpty);
    await unmountApp(t);
  });

  testWidgets('référence au milieu d’une phrase : pas de bloc verset', (t) async {
    await openNewNote(t);
    await typeInBody(t, '→ Relire Ésaïe 26:3');
    await t.pressEnter();
    await t.pumpAndSettle();
    expect(versesIn(t), isEmpty);
    await unmountApp(t);
  });

  testWidgets('après conversion, recherche et index des versets trouvent la note', (t) async {
    final app = await openNewNote(t);
    await typeInBody(t, 'Jean 3:16 Car Dieu a tant aimé le monde');
    await t.pressEnter();
    await t.pumpAndSettle();
    expect(versesIn(t), hasLength(1));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    expect((await searchIn(app, 'tant aimé')).length, 1);
    expect((await searchIn(app, 'Jn 3')).length, 1);
    await unmountApp(t);
  });

  testWidgets('une note avec verset enregistrée se rouvre avec son bloc verset stylé', (t) async {
    final app = testApp(locale: const Locale('fr'));
    final doc = MutableDocument(
      nodes: [
        ParagraphNode(
          id: 'v',
          text: AttributedText('Et la paix de Dieu'),
          metadata: {
            'blockType': verseAttribution,
            'refText': 'Phil 4:7',
            'book': 'PHP',
            'chapter': 4,
            'verseStart': 7,
          },
        ),
      ],
    );
    final repo = containerOf(app).read(noteRepositoryProvider);
    final id = await repo.createNote();
    await repo.saveContent(id, title: 'Paix', plainText: plainTextOf(doc), documentJson: documentToJson(doc));
    await t.pumpWidget(app);
    await openNote(t, id);
    expect(find.textContaining('PHILIPPIENS 4:7'), findsWidgets);
    expect(find.text('Et la paix de Dieu', findRichText: true), findsWidgets);
    await unmountApp(t);
  });

  testWidgets('référence corrigée puis tap sur la ligne suivante : verset sans erreur', (t) async {
    await openNewNote(t);
    await typeInBody(t, 'hilippiens 4:7');
    await t.pressEnter();
    await t.typeImeText('Et la paix de Dieu');
    await t.pumpAndSettle();
    final doc = editorOf(t).context.document;
    await t.placeCaretInParagraph(doc.first.id, 0);
    await t.typeImeText('P');
    await t.pumpAndSettle();
    await t.placeCaretInParagraph(doc.last.id, 18);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    final v = versesIn(t).single as TextNode;
    expect(v.text.toPlainText(), 'Et la paix de Dieu');
    await unmountApp(t);
  });

  testWidgets('retour arrière au début d’un verset : la référence revient dans le texte', (t) async {
    await openNewNote(t);
    await typeInBody(t, 'Jean 3:16 Car Dieu');
    await t.pressEnter();
    await t.pumpAndSettle();
    final v = versesIn(t).single;
    await t.placeCaretInParagraph(v.id, 0);
    await t.pressBackspace();
    await t.pumpAndSettle();
    final first = editorOf(t).context.document.first as TextNode;
    expect(first.getMetadataValue('blockType'), isNot(verseAttribution));
    expect(first.text.toPlainText(), 'Jean 3:16 Car Dieu');
    await unmountApp(t);
  });

  testWidgets('puces sur un verset : la référence reste dans le texte', (t) async {
    await openNewNote(t);
    await typeInBody(t, 'Jean 3:16 Car Dieu');
    await t.pressEnter();
    await t.pumpAndSettle();
    final v = versesIn(t).single;
    await t.placeCaretInParagraph(v.id, 2);
    toggleList(editorOf(t), ListItemType.unordered);
    await t.pumpAndSettle();
    expect((editorOf(t).context.document.first as TextNode).text.toPlainText(), 'Jean 3:16 Car Dieu');
    await unmountApp(t);
  });

  testWidgets('style verset retiré : pas reconverti quand le curseur part', (t) async {
    await openNewNote(t);
    await typeInBody(t, 'Jean 3:16 Car Dieu');
    await t.pressEnter();
    await t.pumpAndSettle();
    final v = versesIn(t).single;
    await t.placeCaretInParagraph(v.id, 2);
    unverse(editorOf(t), v.id);
    await t.pumpAndSettle();
    await t.placeCaretInParagraph(editorOf(t).context.document.last.id, 0);
    await t.pumpAndSettle();
    expect(versesIn(t), isEmpty);
    await unmountApp(t);
  });
}
