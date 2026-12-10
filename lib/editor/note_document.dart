import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:super_editor/super_editor.dart';
import 'package:uuid/uuid.dart';

/// Block type of a verse paragraph. Its metadata carries `refText`, `book`,
/// `chapter`, `verseStart`, `verseEnd` and `styleId`.
const verseAttribution = NamedAttribution('verse');

/// Image block: meta `img` (image store name), `imgLayout` ('inline' | 'left' | 'right'), `imgRatio` (h / w);
/// its text is the caption or the text beside the image.
const imageAttribution = NamedAttribution('image');

const _uuid = Uuid();

/// Links between notes: `soondeeper://note/<id>`.
const noteLinkScheme = 'soondeeper';

String noteLinkUrl(String noteId) => '$noteLinkScheme://note/$noteId';

String? noteIdFromLink(String url) {
  final u = Uri.tryParse(url);
  if (u == null || u.scheme != noteLinkScheme || u.host != 'note' || u.pathSegments.length != 1) return null;
  return u.pathSegments.single;
}

/// Block types a paragraph can carry, by id.
final _blockTypes = {
  for (final a in [
    paragraphAttribution,
    header1Attribution,
    header2Attribution,
    header3Attribution,
    header4Attribution,
    header5Attribution,
    header6Attribution,
    blockquoteAttribution,
    verseAttribution,
    imageAttribution,
  ])
    a.id: a,
};

/// Note document stored in `notes.documentJson`. Format (version 1):
/// `{"v":1,"nodes":[{"t":"p|ul|ol|task","text":..,"spans":[[start,end,attr]],
/// "meta":{..},"indent":n,"done":bool}]}`; `attr` is `{"n":id}` (bold, italics…),
/// `{"color":argb}`, `{"bg":argb}`, `{"font":family}`, `{"size":px}` or `{"link":url}`.
/// A separator is `{"t":"hr","sep":"line|dots|ornament|wave"}`.
String documentToJson(Document doc) => jsonEncode({
  'v': 1,
  'nodes': [
    for (final n in doc)
      if (n is TextNode)
        _nodeToJson(n)
      else if (n is HorizontalRuleNode)
        {'t': 'hr', 'sep': n.getMetadataValue('sepStyle') ?? 'line'},
  ],
});

Map<String, Object?> _nodeToJson(TextNode n) => {
  't': switch (n) {
    ListItemNode(type: ListItemType.ordered) => 'ol',
    ListItemNode() => 'ul',
    TaskNode() => 'task',
    _ => 'p',
  },
  'text': n.text.toPlainText(),
  'spans': [
    for (final s in n.text.getAttributionSpansByFilter((_) => true))
      if (_attrToJson(s.attribution) case final a?) [s.start, s.end, a],
  ],
  'meta': {
    for (final e in n.metadata.entries)
      if (e.value is Attribution)
        e.key: (e.value as Attribution).id
      else if (e.value is String || e.value is num || e.value is bool)
        e.key: e.value,
  },
  'indent': switch (n) {
    ListItemNode(:final indent) || TaskNode(:final indent) || ParagraphNode(:final indent) => indent,
    _ => 0,
  },
  if (n is TaskNode) 'done': n.isComplete,
};

Object? _attrToJson(Attribution a) => switch (a) {
  ColorAttribution(:final color) => {'color': color.toARGB32()},
  BackgroundColorAttribution(:final color) => {'bg': color.toARGB32()},
  FontFamilyAttribution(:final fontFamily) => {'font': fontFamily},
  FontSizeAttribution(:final fontSize) => {'size': fontSize},
  LinkAttribution(:final plainTextUri) => {'link': plainTextUri},
  NamedAttribution(:final id) => {'n': id},
  _ => null,
};

Attribution? _attrFromJson(Map<String, dynamic> j) => switch (j) {
  {'color': final int c} => ColorAttribution(Color(c)),
  {'bg': final int c} => BackgroundColorAttribution(Color(c)),
  {'font': final String f} => FontFamilyAttribution(f),
  {'size': final num s} => FontSizeAttribution(s.toDouble()),
  {'link': final String url} => LinkAttribution.fromUri(Uri.parse(url)),
  {'n': final String id} => NamedAttribution(id),
  _ => null,
};

/// Builds the editor document of a note. Notes saved before the rich editor
/// (no JSON, or unreadable JSON) open as one paragraph per line of [plainText].
MutableDocument documentFromNote({String? documentJson, required String plainText}) {
  if (documentJson != null) {
    try {
      final nodes = [
        for (final j in (jsonDecode(documentJson) as Map<String, dynamic>)['nodes'] as List)
          _nodeFromJson(j as Map<String, dynamic>),
      ];
      if (nodes.isNotEmpty) return MutableDocument(nodes: nodes);
    } catch (_) {
      // Unreadable JSON: fall back to the plain text, which is always saved too.
    }
  }
  return MutableDocument(
    nodes: [for (final line in plainText.split('\n')) ParagraphNode(id: _uuid.v4(), text: AttributedText(line))],
  );
}

DocumentNode _nodeFromJson(Map<String, dynamic> j) {
  if (j['t'] == 'hr') return HorizontalRuleNode(id: _uuid.v4(), metadata: {'sepStyle': j['sep'] as String? ?? 'line'});
  final text = AttributedText(j['text'] as String? ?? '');
  for (final s in (j['spans'] as List? ?? const [])) {
    final a = _attrFromJson((s as List)[2] as Map<String, dynamic>);
    if (a != null) text.addAttribution(a, SpanRange(s[0] as int, s[1] as int));
  }
  final meta = <String, dynamic>{...?j['meta'] as Map<String, dynamic>?};
  final blockType = _blockTypes[meta.remove('blockType')];
  final indent = j['indent'] as int? ?? 0;
  final id = _uuid.v4();
  return switch (j['t']) {
    'ul' => ListItemNode.unordered(id: id, text: text, indent: indent, metadata: meta),
    'ol' => ListItemNode.ordered(id: id, text: text, indent: indent, metadata: meta),
    'task' => TaskNode(id: id, text: text, isComplete: j['done'] == true, indent: indent, metadata: meta),
    _ => ParagraphNode(id: id, text: text, indent: indent, metadata: {...meta, 'blockType': ?blockType}),
  };
}

/// Text used for search and verse detection: one line per block; a verse block
/// gives its reference line, then its text.
String plainTextOf(Document doc) => [
  for (final n in doc)
    if (n is TextNode)
      if (n.getMetadataValue('blockType') == verseAttribution)
        '${n.getMetadataValue('refText') ?? ''}\n${n.text.toPlainText()}'
      else
        n.text.toPlainText(),
].join('\n');
