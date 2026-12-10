import 'package:super_editor/super_editor.dart';

import 'formatting.dart';
import 'note_document.dart';
import 'verse_auto_format.dart';

/// One-gesture styles, in palette order (spec §4.1-1).
enum QuickStyle { title, subtitle, verse, revelation, quote, prayer }

/// A verse block back to a normal paragraph "reference text".
ParagraphNode unverseNode(ParagraphNode n, {Attribution blockType = paragraphAttribution}) {
  final ref = n.getMetadataValue('refText') as String? ?? '';
  return ParagraphNode(
    id: n.id,
    text: ref.isEmpty ? n.text : AttributedText('$ref ').copyAndAppend(n.text),
    // The user turned the verse off: never auto-convert it back (saved with the note).
    metadata: {'blockType': blockType, noAutoVerseKey: true},
  );
}

bool _isVerse(DocumentNode n) => n.getMetadataValue('blockType') == verseAttribution;

/// Applies [q] to the selected paragraphs; applying the style they all already
/// have turns them back into normal paragraphs.
void applyQuickStyle(Editor ed, QuickStyle q, {String? verseStyleId}) {
  final nodes = selectedTextNodes(ed).whereType<ParagraphNode>().toList();
  if (nodes.isEmpty) return;
  switch (q) {
    case QuickStyle.title || QuickStyle.subtitle || QuickStyle.quote:
      final target = switch (q) {
        QuickStyle.title => header1Attribution,
        QuickStyle.subtitle => header2Attribution,
        _ => blockquoteAttribution,
      };
      final off = nodes.every((n) => n.getMetadataValue('blockType') == target);
      final type = off ? paragraphAttribution : target;
      ed.execute([
        for (final n in nodes)
          _isVerse(n)
              ? ReplaceNodeRequest(
                  existingNodeId: n.id,
                  newNode: unverseNode(n, blockType: type),
                )
              : ChangeParagraphBlockTypeRequest(nodeId: n.id, blockType: type),
      ]);
    case QuickStyle.revelation || QuickStyle.prayer:
      final style = q.name;
      setBlockMetadata(ed, 'sdStyle', nodes.every((n) => n.getMetadataValue('sdStyle') == style) ? null : style);
    case QuickStyle.verse:
      final off = nodes.every(_isVerse) && verseStyleId == null;
      ed.execute([
        for (final n in nodes) ReplaceNodeRequest(existingNodeId: n.id, newNode: _toVerse(n, off, verseStyleId)),
      ]);
  }
}

ParagraphNode _toVerse(ParagraphNode n, bool off, String? styleId) {
  if (off) return unverseNode(n);
  if (_isVerse(n)) return n.copyParagraphWith(metadata: {...n.metadata, 'styleId': styleId});
  final c = verseConversionFor(n.text.toPlainText());
  if (c != null) {
    return verseNode(
      ref: c.match.ref,
      refText: c.refText,
      text: AttributedText(c.verseText),
      styleId: styleId,
      id: n.id,
    );
  }
  return ParagraphNode(
    id: n.id,
    text: n.text,
    metadata: {'blockType': verseAttribution, 'refText': '', 'styleId': ?styleId},
  );
}

/// Sets the style of one verse block (null = the default style).
void setVerseStyle(Editor ed, String nodeId, String? styleId) {
  final n = ed.context.document.getNodeById(nodeId);
  if (n is! ParagraphNode || !_isVerse(n)) return;
  ed.execute([
    ReplaceNodeRequest(
      existingNodeId: nodeId,
      newNode: n.copyParagraphWith(metadata: {...n.metadata, 'styleId': styleId}),
    ),
  ]);
}

/// Size of a verse's text ([scale], 1 = normal), its width as a share of the page ([width]) and where it sits
/// ([align]: 'start', 'center' or 'end'). Null leaves a value as it is.
void setVerseLayout(Editor ed, String nodeId, {double? scale, double? width, String? align}) {
  final n = ed.context.document.getNodeById(nodeId);
  if (n is! ParagraphNode || !_isVerse(n)) return;
  ed.execute([
    ReplaceNodeRequest(
      existingNodeId: nodeId,
      newNode: n.copyParagraphWith(
        metadata: {
          ...n.metadata,
          'verseScale': ?scale,
          'verseWidth': ?width,
          'verseAlign': ?align,
        },
      ),
    ),
  ]);
}

/// Gives every verse block of the note the style [styleId], in one edit.
void applyVerseStyleToAll(Editor ed, String? styleId) => ed.execute([
  for (final n in ed.context.document)
    if (n is ParagraphNode && _isVerse(n))
      ReplaceNodeRequest(
        existingNodeId: n.id,
        newNode: n.copyParagraphWith(metadata: {...n.metadata, 'styleId': styleId}),
      ),
]);

void unverse(Editor ed, String nodeId) {
  final n = ed.context.document.getNodeById(nodeId);
  if (n is! ParagraphNode || !_isVerse(n)) return;
  ed.execute([ReplaceNodeRequest(existingNodeId: nodeId, newNode: unverseNode(n))]);
}
