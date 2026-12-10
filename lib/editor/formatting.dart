import 'quick_styles.dart';
import 'note_document.dart';

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:super_editor/super_editor.dart';

/// Formatting commands of the Text palette. Each one is a single undoable edit
/// on the current selection; with a collapsed caret, inline styles apply to
/// what is typed next.

DocumentSelection? _selection(Editor ed) => ed.context.composer.selection;

List<TextNode> selectedTextNodes(Editor ed) {
  final s = _selection(ed);
  if (s == null) return const [];
  return ed.context.document.getNodesInside(s.base, s.extent).whereType<TextNode>().toList();
}

/// Sets block metadata [key] on every selected block (null removes it).
void setBlockMetadata(Editor ed, String key, Object? value) {
  final nodes = selectedTextNodes(ed);
  if (nodes.isEmpty) return;
  ed.execute([
    for (final n in nodes) ReplaceNodeRequest(existingNodeId: n.id, newNode: n.copyWithAddedMetadata({key: value})),
  ]);
}

void toggleInline(Editor ed, Attribution attribution) {
  final s = _selection(ed);
  if (s == null) return;
  if (s.isCollapsed) {
    ed.context.composer.preferences.toggleStyle(attribution);
  } else {
    ed.execute([
      ToggleTextAttributionsRequest(documentRange: s, attributions: {attribution}),
    ]);
  }
}

/// Replaces every attribution of type [T] on the selection with [value]
/// (null just removes them): one color, one font, one size at a time.
void _replaceTyped<T extends Attribution>(Editor ed, Attribution? value) {
  final s = _selection(ed);
  if (s == null) return;
  if (s.isCollapsed) {
    final prefs = ed.context.composer.preferences;
    prefs.removeStyles(prefs.currentAttributions.whereType<T>().toSet());
    if (value != null) prefs.addStyle(value);
    return;
  }
  final existing = {
    for (final n in selectedTextNodes(ed))
      for (final span in n.text.getAttributionSpansByFilter((a) => a is T)) span.attribution,
  };
  ed.execute([
    if (existing.isNotEmpty) RemoveTextAttributionsRequest(documentRange: s, attributions: existing),
    if (value != null) AddTextAttributionsRequest(documentRange: s, attributions: {value}),
  ]);
}

void setHighlight(Editor ed, Color? color) =>
    _replaceTyped<BackgroundColorAttribution>(ed, color == null ? null : BackgroundColorAttribution(color));

void setTextColor(Editor ed, Color? color) =>
    _replaceTyped<ColorAttribution>(ed, color == null ? null : ColorAttribution(color));

void setFont(Editor ed, String? family) =>
    _replaceTyped<FontFamilyAttribution>(ed, family == null ? null : FontFamilyAttribution(family));

const defaultTextSize = 16.0;

/// Size at the start of the selection (typing size for a caret).
double currentFontSize(Editor ed) {
  final s = _selection(ed);
  if (s == null) return defaultTextSize;
  Iterable<Attribution> attrs = ed.context.composer.preferences.currentAttributions;
  if (!s.isCollapsed) {
    final start = s.normalize(ed.context.document).start;
    final node = ed.context.document.getNodeById(start.nodeId);
    final pos = start.nodePosition;
    if (node is TextNode && pos is TextNodePosition && node.text.isNotEmpty) {
      attrs = node.text.getAllAttributionsAt(math.min(pos.offset, node.text.length - 1));
    }
  }
  return attrs.whereType<FontSizeAttribution>().firstOrNull?.fontSize ?? defaultTextSize;
}

/// One step of the − / + size buttons: 2 px, between 10 and 72.
void stepFontSize(Editor ed, int direction) =>
    _replaceTyped<FontSizeAttribution>(ed, FontSizeAttribution((currentFontSize(ed) + 2 * direction).clamp(10, 72)));

void setAlignment(Editor ed, TextAlign align) => ed.execute([
  for (final n in selectedTextNodes(ed).whereType<ParagraphNode>())
    ChangeParagraphAlignmentRequest(nodeId: n.id, alignment: align),
]);

void toggleList(Editor ed, ListItemType type) {
  final nodes = selectedTextNodes(ed);
  final allSame = nodes.isNotEmpty && nodes.every((n) => n is ListItemNode && n.type == type);
  ed.execute([
    for (final n in nodes)
      if (allSame)
        ConvertListItemToParagraphRequest(nodeId: n.id)
      else if (n is ListItemNode)
        ChangeListItemTypeRequest(nodeId: n.id, newType: type)
      else if (n is ParagraphNode) ...[
        // A list item has no metadata: fold the verse reference into the text first.
        if (n.getMetadataValue('blockType') == verseAttribution)
          ReplaceNodeRequest(existingNodeId: n.id, newNode: unverseNode(n)),
        ConvertParagraphToListItemRequest(nodeId: n.id, type: type),
      ],
  ]);
}

void toggleTodo(Editor ed) {
  final nodes = selectedTextNodes(ed);
  final allTasks = nodes.isNotEmpty && nodes.every((n) => n is TaskNode);
  ed.execute([
    for (final n in nodes)
      if (allTasks)
        ConvertTaskToParagraphRequest(nodeId: n.id)
      else if (n is ParagraphNode) ...[
        if (n.getMetadataValue('blockType') == verseAttribution)
          ReplaceNodeRequest(existingNodeId: n.id, newNode: unverseNode(n)),
        ConvertParagraphToTaskRequest(nodeId: n.id),
      ],
  ]);
}

void toggleFrame(Editor ed) {
  final nodes = selectedTextNodes(ed);
  if (nodes.isEmpty) return;
  setBlockMetadata(ed, 'sdFrame', nodes.first.getMetadataValue('sdFrame') == true ? null : true);
}

/// [effect] is 'shadow' or 'glow'; choosing the current effect removes it.
void setEffect(Editor ed, String effect) {
  final nodes = selectedTextNodes(ed);
  if (nodes.isEmpty) return;
  setBlockMetadata(ed, 'sdEffect', nodes.first.getMetadataValue('sdEffect') == effect ? null : effect);
}
