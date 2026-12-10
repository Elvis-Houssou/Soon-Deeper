import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/editor/formatting.dart';
import 'package:soon_deeper/editor/note_document.dart';
import 'package:soon_deeper/editor/quick_styles.dart';
import 'package:super_editor/super_editor.dart';

/// Editor over [lines], caret at the end of block 0 (or [select] range in block 0).
Editor editorWith(List<String> lines, {(int, int)? select}) {
  final doc = MutableDocument(
    nodes: [for (final (i, l) in lines.indexed) ParagraphNode(id: 'n$i', text: AttributedText(l))],
  );
  final composer = MutableDocumentComposer();
  final ed = createDefaultDocumentEditor(document: doc, composer: composer, isHistoryEnabled: true);
  final (a, b) = select ?? (lines.first.length, lines.first.length);
  composer.setSelectionWithReason(
    DocumentSelection(
      base: DocumentPosition(
        nodeId: 'n0',
        nodePosition: TextNodePosition(offset: a),
      ),
      extent: DocumentPosition(
        nodeId: 'n0',
        nodePosition: TextNodePosition(offset: b),
      ),
    ),
  );
  return ed;
}

DocumentNode first(Editor ed) => ed.context.document.first;
AttributedText textOf(Editor ed) => (first(ed) as TextNode).text;

void main() {
  test('Titre puis Titre à nouveau : retour au paragraphe', () {
    final ed = editorWith(['La paix']);
    applyQuickStyle(ed, QuickStyle.title);
    expect(first(ed).getMetadataValue('blockType'), header1Attribution);
    applyQuickStyle(ed, QuickStyle.title);
    expect(first(ed).getMetadataValue('blockType'), paragraphAttribution);
  });

  test('Sous-titre et Citation', () {
    final ed = editorWith(['Culte du dimanche']);
    applyQuickStyle(ed, QuickStyle.subtitle);
    expect(first(ed).getMetadataValue('blockType'), header2Attribution);
    applyQuickStyle(ed, QuickStyle.quote);
    expect(first(ed).getMetadataValue('blockType'), blockquoteAttribution);
  });

  test('Verset sur une ligne qui commence par une référence', () {
    final ed = editorWith(['Ps 23:1 L’Éternel est mon berger']);
    applyQuickStyle(ed, QuickStyle.verse, verseStyleId: 'neon');
    final n = first(ed);
    expect(n.getMetadataValue('blockType'), verseAttribution);
    expect(n.getMetadataValue('book'), 'PSA');
    expect(n.getMetadataValue('styleId'), 'neon');
    expect((n as TextNode).text.toPlainText(), 'L’Éternel est mon berger');
  });

  test('Verset sans référence, puis Verset à nouveau : texte d’origine', () {
    final ed = editorWith(['Paix à vous']);
    applyQuickStyle(ed, QuickStyle.verse);
    expect(first(ed).getMetadataValue('blockType'), verseAttribution);
    expect(first(ed).getMetadataValue('refText'), '');
    applyQuickStyle(ed, QuickStyle.verse);
    expect(first(ed).getMetadataValue('blockType'), paragraphAttribution);
    expect(textOf(ed).toPlainText(), 'Paix à vous');
  });

  test('Révélation et Prière posent sdStyle, réappliquer l’enlève', () {
    final ed = editorWith(['Vu en priant']);
    applyQuickStyle(ed, QuickStyle.revelation);
    expect(first(ed).getMetadataValue('sdStyle'), 'revelation');
    applyQuickStyle(ed, QuickStyle.prayer);
    expect(first(ed).getMetadataValue('sdStyle'), 'prayer');
    applyQuickStyle(ed, QuickStyle.prayer);
    expect(first(ed).getMetadataValue('sdStyle'), isNull);
  });

  test('gras sur la sélection, puis annuler', () {
    final ed = editorWith(['la paix de Dieu'], select: (3, 7));
    toggleInline(ed, boldAttribution);
    expect(textOf(ed).getAllAttributionsAt(4), contains(boldAttribution));
    expect(textOf(ed).getAllAttributionsAt(1), isEmpty);
    ed.undo();
    expect(textOf(ed).getAllAttributionsAt(4), isEmpty);
  });

  test('surligneur : une seule couleur à la fois', () {
    final ed = editorWith(['la paix'], select: (0, 7));
    setHighlight(ed, const Color(0xFFFF8A6B));
    setHighlight(ed, const Color(0xFFF6B93B));
    final attrs = textOf(ed).getAllAttributionsAt(2);
    expect(attrs.whereType<BackgroundColorAttribution>().single.color, const Color(0xFFF6B93B));
    setHighlight(ed, null);
    expect(textOf(ed).getAllAttributionsAt(2).whereType<BackgroundColorAttribution>(), isEmpty);
  });

  test('couleur, police et taille du texte', () {
    final ed = editorWith(['la paix'], select: (0, 7));
    setTextColor(ed, const Color(0xFF0E7C70));
    setFont(ed, 'Caveat');
    expect(currentFontSize(ed), 16);
    stepFontSize(ed, 1);
    stepFontSize(ed, 1);
    final attrs = textOf(ed).getAllAttributionsAt(3);
    expect(attrs.whereType<ColorAttribution>().single.color, const Color(0xFF0E7C70));
    expect(attrs.whereType<FontFamilyAttribution>().single.fontFamily, 'Caveat');
    expect(currentFontSize(ed), 20);
  });

  test('taille bornée entre 10 et 72', () {
    final ed = editorWith(['x'], select: (0, 1));
    for (var i = 0; i < 40; i++) {
      stepFontSize(ed, -1);
    }
    expect(currentFontSize(ed), 10);
  });

  test('alignement, puces, cases, cadre et effet', () {
    final ed = editorWith(['prier', 'jeûner']);
    setAlignment(ed, TextAlign.center);
    expect(first(ed).getMetadataValue('textAlign'), 'center');
    toggleList(ed, ListItemType.unordered);
    expect(first(ed), isA<ListItemNode>());
    toggleList(ed, ListItemType.unordered);
    expect(first(ed), isA<ParagraphNode>());
    toggleTodo(ed);
    expect(first(ed), isA<TaskNode>());
    toggleTodo(ed);
    expect(first(ed), isA<ParagraphNode>());
    toggleFrame(ed);
    expect(first(ed).getMetadataValue('sdFrame'), true);
    setEffect(ed, 'glow');
    expect(first(ed).getMetadataValue('sdEffect'), 'glow');
    setEffect(ed, 'glow');
    expect(first(ed).getMetadataValue('sdEffect'), isNull);
  });
}
