import 'package:material_ui/material_ui.dart';
import 'package:super_editor/super_editor.dart';
import 'package:uuid/uuid.dart';

import '../editor/note_document.dart';
import '../editor/verse_auto_format.dart';
import '../ink/ink_controller.dart';
import '../ink/ink_model.dart';
import '../l10n/app_localizations.dart';
import '../verses/verse_parser.dart';

/// Free verses: a verse block lifted out of the text onto the page, and back.

/// The verse block [n] as a page item filling [pageRect]; [baseWidth] is the width it was laid out at.
PageItem verseItemFrom(TextNode n, {required Rect pageRect, required double baseWidth}) => PageItem(
  id: const Uuid().v4(),
  kind: PageItemKind.verse,
  ref: n.getMetadataValue('refText') as String? ?? '',
  rect: pageRect,
  text: n.text.toPlainText(),
  styleId: n.getMetadataValue('styleId') as String?,
  baseWidth: baseWidth,
);

/// The verse item [i] as a verse block again (a plain verse paragraph if its reference no longer parses).
ParagraphNode verseNodeFrom(PageItem i) {
  final m = findVerseRefs(i.ref.trim()).firstOrNull;
  final text = AttributedText(i.text ?? '');
  if (m != null) return verseNode(ref: m.ref, refText: i.ref, text: text, styleId: i.styleId);
  return ParagraphNode(
    id: const Uuid().v4(),
    text: text,
    metadata: {'blockType': verseAttribution, 'refText': i.ref, 'styleId': ?i.styleId},
  );
}

/// Reference label shown on a free verse, in the reader's language.
String verseItemLabel(PageItem i, String languageCode) {
  final m = findVerseRefs(i.ref.trim()).firstOrNull;
  return m == null ? i.ref : formatVerseRef(m.ref, languageCode);
}

/// Free verses as plain text, appended to the note's text so search and the verse index see them.
String freeVersesText(InkLayer layer) => [
  for (final i in layer.items)
    if (i.kind == PageItemKind.verse) '${i.ref}\n${i.text ?? ''}',
].join('\n');

/// Edits a free verse's reference and text.
Future<void> editVerseItem(BuildContext context, InkController ink, PageItem item) async {
  final l = AppLocalizations.of(context);
  final refC = TextEditingController(text: item.ref);
  final textC = TextEditingController(text: item.text);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l.verseItemEdit),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('verseItemRef'),
            controller: refC,
            decoration: InputDecoration(labelText: l.verseReference),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('verseItemText'),
            controller: textC,
            minLines: 3,
            maxLines: 8,
            decoration: InputDecoration(labelText: l.verseText, border: const OutlineInputBorder()),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
        FilledButton(key: const Key('verseItemOk'), onPressed: () => Navigator.pop(ctx, true), child: Text(l.ok)),
      ],
    ),
  );
  // Not disposed here: the closing dialog still reads them; they are collected with it.
  if (ok == true) ink.updateItem(item.copyWith(ref: refC.text.trim(), text: textC.text));
}
