import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/editor/note_document.dart';
import 'package:super_editor/super_editor.dart';

List<String> texts(Document d) => [for (final n in d) (n as TextNode).text.toPlainText()];

void main() {
  test('séparateur, lien, titre 5 : aller-retour', () {
    final link = AttributedText('voir ici la suite')
      ..addAttribution(LinkAttribution.fromUri(Uri.parse(noteLinkUrl('n1'))), const SpanRange(0, 7));
    final d = MutableDocument(
      nodes: [
        HorizontalRuleNode(id: 'h', metadata: {'sepStyle': 'ornament'}),
        ParagraphNode(id: 'l', text: link),
        ParagraphNode(id: 't', text: AttributedText('Petit titre'), metadata: {'blockType': header5Attribution}),
      ],
    );
    final back = documentFromNote(documentJson: documentToJson(d), plainText: '');
    final hr = back.first as HorizontalRuleNode;
    expect(hr.getMetadataValue('sepStyle'), 'ornament');
    final spans = (back.getNodeAt(1) as TextNode).text.getAttributionSpansByFilter((a) => a is LinkAttribution);
    expect(spans.single.start, 0);
    expect(spans.single.end, 7);
    final url = (spans.single.attribution as LinkAttribution).plainTextUri;
    expect(noteIdFromLink(url), 'n1');
    expect(back.getNodeAt(2)!.getMetadataValue('blockType'), header5Attribution);
    expect(noteIdFromLink('https://exemple.org'), isNull);
  });

  test('ancienne note sans JSON : un paragraphe par ligne', () {
    final d = documentFromNote(documentJson: null, plainText: 'Ligne 1\n\nLigne 3');
    expect(texts(d), ['Ligne 1', '', 'Ligne 3']);
  });

  test('note vide : un paragraphe vide', () {
    expect(texts(documentFromNote(documentJson: null, plainText: '')), ['']);
  });

  test('JSON illisible : repli sur le texte, rien n’est perdu', () {
    final d = documentFromNote(documentJson: '{oups', plainText: 'Gardé');
    expect(plainTextOf(d), 'Gardé');
  });

  test('aller-retour JSON : texte, types de blocs et mise en forme', () {
    final title = AttributedText('Paix')..addAttribution(boldAttribution, const SpanRange(0, 3));
    final body = AttributedText('garde le cœur')
      ..addAttribution(const BackgroundColorAttribution(Color(0xFFFF8A6B)), const SpanRange(0, 4))
      ..addAttribution(const FontFamilyAttribution('Caveat'), const SpanRange(6, 12));
    final d = MutableDocument(
      nodes: [
        ParagraphNode(id: 'a', text: title, metadata: {'blockType': header1Attribution, 'textAlign': 'center'}),
        ParagraphNode(id: 'b', text: body, metadata: {'sdStyle': 'prayer'}),
        ListItemNode.unordered(id: 'c', text: AttributedText('premier')),
        ListItemNode.ordered(id: 'd', text: AttributedText('deux'), indent: 1),
        TaskNode(id: 'e', text: AttributedText('prier'), isComplete: true),
      ],
    );
    final back = documentFromNote(documentJson: documentToJson(d), plainText: '');
    final nodes = back.toList();
    expect(plainTextOf(back), 'Paix\ngarde le cœur\npremier\ndeux\nprier');
    expect(nodes[0].getMetadataValue('blockType'), header1Attribution);
    expect(nodes[0].getMetadataValue('textAlign'), 'center');
    expect((nodes[0] as TextNode).text.getAllAttributionsAt(0), contains(boldAttribution));
    expect(nodes[1].getMetadataValue('sdStyle'), 'prayer');
    final b = (nodes[1] as TextNode).text;
    expect(b.getAllAttributionsAt(2), contains(const BackgroundColorAttribution(Color(0xFFFF8A6B))));
    expect(b.getAllAttributionsAt(8), contains(const FontFamilyAttribution('Caveat')));
    expect(b.getAllAttributionsAt(5), isEmpty);
    expect((nodes[2] as ListItemNode).type, ListItemType.unordered);
    expect((nodes[3] as ListItemNode).type, ListItemType.ordered);
    expect((nodes[3] as ListItemNode).indent, 1);
    expect((nodes[4] as TaskNode).isComplete, isTrue);
  });

  test('bloc verset : référence puis texte, métadonnées conservées', () {
    final d = MutableDocument(
      nodes: [
        ParagraphNode(
          id: 'v',
          text: AttributedText('Car Dieu'),
          metadata: {
            'blockType': verseAttribution,
            'refText': 'Jean 3:16',
            'book': 'JHN',
            'chapter': 3,
            'verseStart': 16,
            'styleId': 'neon',
          },
        ),
      ],
    );
    expect(plainTextOf(d), 'Jean 3:16\nCar Dieu');
    final v = documentFromNote(documentJson: documentToJson(d), plainText: '').first;
    expect(v.getMetadataValue('blockType'), verseAttribution);
    expect(v.getMetadataValue('chapter'), 3);
    expect(v.getMetadataValue('styleId'), 'neon');
  });
}
