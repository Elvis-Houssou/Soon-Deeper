import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/editor/note_document.dart';
import 'package:soon_deeper/ink/ink_model.dart';
import 'package:super_editor/super_editor.dart';

import '../helpers.dart';
import '../insert/free_verse_test.dart' show floated, inkOf, tapKey, verseItems, hasVerseBlock;
import 'verse_layout_test.dart' show editorOf, openVerseNote, tapAtText;

void main() {
  testWidgets('annuler sur la page après « placer librement » ne perd pas le verset', (t) async {
    await floated(t);
    inkOf(t).undo();
    await t.pumpAndSettle();
    expect(hasVerseBlock(t) || verseItems(t).isNotEmpty, isTrue);
    await unmountApp(t);
  });

  testWidgets('annuler dans le texte après « remettre » ne perd pas le verset', (t) async {
    await floated(t);
    await tapKey(t, 'verseInline');
    editorOf(t).undo();
    await t.pumpAndSettle();
    expect(hasVerseBlock(t) || verseItems(t).isNotEmpty, isTrue);
    await unmountApp(t);
  });

  testWidgets('encre illisible : pas de « placer librement »', (t) async {
    await openVerseNote(t, inkJson: '{"v":2}');
    await tapAtText(t, find.textContaining('PHILIPPIENS 4:7').first);
    await tapKey(t, 'verseStyleButton');
    expect(find.byKey(const Key('verseFloat')), findsNothing);
    await unmountApp(t);
  });

  test('un objet d’un genre inconnu rend l’encre illisible (pas d’écrasement)', () {
    expect(inkReadable('{"v":1,"items":[{"id":"a","k":"hologram","r":"x","x":0,"y":0,"w":1,"h":1}]}'), isFalse);
    expect(inkReadable('{"v":1,"items":[{"id":"a","k":"emoji","r":"x","x":0,"y":0,"w":1,"h":1}]}'), isTrue);
  });

  testWidgets('Entrée dans le texte d’une image ne double pas l’image', (t) async {
    await openVerseNote(t);
    final ed = editorOf(t);
    final v = ed.context.document.first.id;
    ed.execute([
      ReplaceNodeRequest(
        existingNodeId: v,
        newNode: ParagraphNode(
          id: v,
          text: AttributedText('Hello world'),
          metadata: {'blockType': imageAttribution, 'img': 'a.jpg', 'imgLayout': 'left', 'imgRatio': .75},
        ),
      ),
      SplitParagraphRequest(nodeId: v, splitPosition: const TextNodePosition(offset: 5), newNodeId: 'n2', replicateExistingMetadata: true),
    ]);
    await t.pumpAndSettle();
    expect(ed.context.document.where((n) => n.getMetadataValue('img') == 'a.jpg').length, 1);
    await unmountApp(t);
  });

  testWidgets('glisser sur un verset libre fait défiler la note en mode Texte', (t) async {
    await floated(t);
    await tapKey(t, 'mode-text');
    final ed = editorOf(t);
    ed.execute([
      for (var i = 0; i < 40; i++)
        InsertNodeAtIndexRequest(nodeIndex: ed.context.document.nodeCount, newNode: ParagraphNode(id: 'x$i', text: AttributedText('ligne $i'))),
    ]);
    await t.pumpAndSettle();
    final v = verseItems(t).single;
    final scroll = t
        .state<ScrollableState>(find.descendant(of: find.byKey(const Key('noteBody')), matching: find.byType(Scrollable)).first)
        .position;
    final before = scroll.pixels;
    await t.drag(find.byKey(Key('item-${v.id}')), const Offset(0, -250));
    await t.pumpAndSettle();
    expect(scroll.pixels, greaterThan(before + 50));
    await unmountApp(t);
  });

  testWidgets('supprimer exprès un verset libre ne le fait pas revenir', (t) async {
    await floated(t);
    await tapKey(t, 'itemDelete');
    await t.pumpAndSettle();
    expect(verseItems(t), isEmpty);
    expect(hasVerseBlock(t), isFalse);
    await unmountApp(t);
  });

  testWidgets('retour arrière au début d’une image : plus de photo cachée dans le paragraphe', (t) async {
    await openVerseNote(t);
    final ed = editorOf(t);
    final v = ed.context.document.first.id;
    ed.execute([
      ReplaceNodeRequest(
        existingNodeId: v,
        newNode: ParagraphNode(
          id: v,
          text: AttributedText(''),
          metadata: {'blockType': imageAttribution, 'img': 'a.jpg', 'imgLayout': 'left', 'imgRatio': .75},
        ),
      ),
      ChangeParagraphBlockTypeRequest(nodeId: v, blockType: null),
    ]);
    await t.pumpAndSettle();
    expect(ed.context.document.where((n) => n.getMetadataValue('img') != null), isEmpty);
    await unmountApp(t);
  });
}
