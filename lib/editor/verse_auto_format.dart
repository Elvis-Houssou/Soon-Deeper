import 'dart:async';

import 'package:super_editor/super_editor.dart';
import 'package:uuid/uuid.dart';

import '../verses/verse_parser.dart';
import '../verses/verse_ref.dart';
import 'note_document.dart';

class VerseConversion {
  const VerseConversion({
    required this.match,
    required this.refText,
    required this.verseText,
    required this.consumesNext,
  });

  final VerseMatch match;

  /// The reference as typed ("Jn 3.16").
  final String refText;
  final String verseText;

  /// The verse text is the next paragraph, which the conversion removes.
  final bool consumesNext;
}

final _leadSeparators = RegExp(r'^[\s:\-–—«"“]+');
final _openQuote = RegExp(r'[«"“]');
final _trailQuote = RegExp(r'\s*[»"”]\s*$');

/// How [paragraph] becomes a verse block, or null when it does not start with
/// a reference (a reference in the middle of a sentence never converts).
VerseConversion? verseConversionFor(String paragraph, {String? nextParagraph}) {
  final start = paragraph.length - paragraph.trimLeft().length;
  final m = findVerseRefs(paragraph).where((m) => m.start == start).firstOrNull;
  if (m == null) return null;
  var rest = paragraph.substring(m.end);
  final lead = _leadSeparators.stringMatch(rest) ?? '';
  rest = rest.substring(lead.length);
  // « … » around the verse: drop the closing quote with the opening one.
  if (_openQuote.hasMatch(lead)) rest = rest.replaceFirst(_trailQuote, '');
  rest = rest.trimRight();
  final next = nextParagraph?.trim() ?? '';
  final takeNext = rest.isEmpty && next.isNotEmpty && verseConversionFor(next) == null;
  return VerseConversion(
    match: m,
    refText: paragraph.substring(m.start, m.end),
    verseText: takeNext ? next : rest,
    consumesNext: takeNext,
  );
}

/// A verse block: a paragraph whose block type is [verseAttribution].
/// [styleId] null = the default verse style of the moment.
ParagraphNode verseNode({
  required VerseRef ref,
  required String refText,
  required AttributedText text,
  String? styleId,
  String? id,
}) => ParagraphNode(
  id: id ?? const Uuid().v4(),
  text: text,
  metadata: {
    'blockType': verseAttribution,
    'refText': refText,
    'book': ref.book,
    'chapter': ref.chapter,
    'verseStart': ?ref.verseStart,
    'verseEnd': ?ref.verseEnd,
    'styleId': ?styleId,
  },
);

/// Paragraph metadata flag: the user removed the verse style, don't convert again.
const noAutoVerseKey = 'sdNoAutoVerse';

bool _isPlainParagraph(DocumentNode? n) =>
    n is ParagraphNode && (n.getMetadataValue('blockType') ?? paragraphAttribution) == paragraphAttribution;

/// Converts a paragraph that starts with a reference into a verse block when
/// the caret leaves it, as one undoable edit. A paragraph brought back by undo
/// is never converted again.
class VerseAutoFormatter {
  VerseAutoFormatter(this.editor) {
    _composer.selectionNotifier.addListener(_onSelection);
    _doc.addListener(_onDocument);
    _lastNodeId = _composer.selection?.extent.nodeId;
  }

  final Editor editor;
  final _declined = <String>{};
  String? _lastNodeId;

  MutableDocument get _doc => editor.context.document;
  MutableDocumentComposer get _composer => editor.context.composer;

  void _onSelection() {
    final now = _composer.selection?.extent.nodeId;
    final left = _lastNodeId;
    _lastNodeId = now;
    if (left == null || left == now || _declined.contains(left)) return;
    // Edit after the selection change has been fully applied.
    scheduleMicrotask(() => _convert(left, now));
  }

  void _convert(String nodeId, String? caretNodeId) {
    final node = _doc.getNodeById(nodeId);
    if (!_isPlainParagraph(node) || node!.getMetadataValue(noAutoVerseKey) == true) return;
    final i = _doc.getNodeIndexById(nodeId);
    final next = i + 1 < _doc.nodeCount ? _doc.getNodeAt(i + 1) : null;
    final c = verseConversionFor(
      (node as ParagraphNode).text.toPlainText(),
      nextParagraph: _isPlainParagraph(next) ? (next as ParagraphNode).text.toPlainText() : null,
    );
    if (c == null) return;
    _declined.add(nodeId);
    final verse = verseNode(ref: c.match.ref, refText: c.refText, text: AttributedText(c.verseText));
    // "Jean 3:16" + Enter: drop the new empty line and write inside the verse.
    final intoVerse =
        !c.consumesNext &&
        c.verseText.isEmpty &&
        next != null &&
        next.id == caretNodeId &&
        _isPlainParagraph(next) &&
        (next as ParagraphNode).text.isEmpty;
    // The caret must never stay on the line the verse absorbs: it would point at nothing.
    final caretInNext = next != null && next.id == caretNodeId && (c.consumesNext || intoVerse);
    final caretOffset = (_composer.selection?.extent.nodePosition as TextNodePosition?)?.offset ?? 0;
    editor.execute([
      ReplaceNodeRequest(existingNodeId: nodeId, newNode: verse),
      if (c.consumesNext || intoVerse) DeleteNodeRequest(nodeId: next!.id),
      if (caretInNext)
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: verse.id,
              nodePosition: TextNodePosition(offset: caretOffset.clamp(0, verse.text.length)),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
    ]);
  }

  /// Backspace at the start of a verse makes it a plain paragraph that still
  /// hides its reference in metadata: put the reference back into the text.
  void _onDocument(DocumentChangeLog log) {
    for (final change in log.changes) {
      if (change is! NodeChangeEvent) continue;
      final id = change.nodeId;
      scheduleMicrotask(() => _foldHiddenRef(id));
    }
  }

  void _foldHiddenRef(String id) {
    final n = _doc.getNodeById(id);
    if (n is! ParagraphNode || n.getMetadataValue('blockType') == verseAttribution) return;
    final ref = n.getMetadataValue('refText') as String?;
    if (ref == null) return;
    final shift = ref.isEmpty ? 0 : ref.length + 1;
    final ext = _composer.selection?.extent;
    editor.execute([
      ReplaceNodeRequest(
        existingNodeId: id,
        newNode: ParagraphNode(
          id: id,
          text: ref.isEmpty ? n.text : AttributedText('$ref ').copyAndAppend(n.text),
          metadata: {
            for (final e in n.metadata.entries)
              if (!const {'refText', 'book', 'chapter', 'verseStart', 'verseEnd', 'styleId'}.contains(e.key))
                e.key: e.value,
            noAutoVerseKey: true,
          },
        ),
      ),
      if (ext != null && ext.nodeId == id && ext.nodePosition is TextNodePosition)
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: id,
              nodePosition: TextNodePosition(offset: (ext.nodePosition as TextNodePosition).offset + shift),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.contentChange,
        ),
    ]);
  }

  void dispose() {
    _composer.selectionNotifier.removeListener(_onSelection);
    _doc.removeListener(_onDocument);
  }
}
