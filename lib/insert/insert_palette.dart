import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:super_editor/super_editor.dart';
import 'package:uuid/uuid.dart';

import '../app/providers.dart';
import '../app/theme.dart';
import '../note/tool_sheet.dart';
import '../editor/note_document.dart';
import '../editor/separator_block.dart';
import '../editor/verse_auto_format.dart';
import '../ink/ink_controller.dart';
import '../ink/ink_model.dart';
import '../l10n/app_localizations.dart';
import 'crop_dialog.dart';
import '../editor/image_block.dart';
import 'free_verse.dart';
import 'verse_ref_dialog.dart';
import 'note_link_picker.dart';
import 'page_items_view.dart';
import 'sticker_picker.dart';

/// Returns the path of a picked image file, or null.
typedef PickImage = Future<String?> Function(BuildContext context);

final pickImageProvider = Provider<PickImage>((ref) => _pickImage);

Future<String?> _pickImage(BuildContext context) async {
  var source = ImageSource.gallery;
  if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
    final l = AppLocalizations.of(context);
    final s = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.images),
              title: Text(l.photoGallery),
              onTap: () => Navigator.pop(sheet, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(LucideIcons.camera),
              title: Text(l.photoCamera),
              onTap: () => Navigator.pop(sheet, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (s == null) return null;
    source = s;
  }
  return (await ImagePicker().pickImage(source: source))?.path;
}

/// Pixel size from the file header, without decoding the image.
Future<Size?> _imageSize(File f) async {
  try {
    final buffer = await ui.ImmutableBuffer.fromFilePath(f.path);
    final d = await ui.ImageDescriptor.encoded(buffer);
    final s = Size(d.width.toDouble(), d.height.toDouble());
    d.dispose();
    buffer.dispose();
    return s;
  } catch (_) {
    return null;
  }
}

/// A verse reference typed alone ("Jean 3:16"), or null.
String filterName(AppLocalizations l, ImageFilterKind f) => switch (f) {
  ImageFilterKind.none => l.filterNone,
  ImageFilterKind.warm => l.filterWarm,
  ImageFilterKind.cool => l.filterCool,
  ImageFilterKind.mono => l.filterMono,
  ImageFilterKind.sepia => l.filterSepia,
  ImageFilterKind.fade => l.filterFade,
};

/// The "＋ Insérer" palette (mockup §3).
class InsertPalette extends ConsumerWidget {
  const InsertPalette({
    super.key,
    required this.editor,
    required this.ink,
    required this.noteId,
    required this.bodyWidth,
    required this.scroll,
    required this.onTextInserted,
    this.onMoved,
  });

  /// A page item became the text block [blockId]: the note keeps the pair so an undo never loses both.
  final void Function(String blockId, PageItem item)? onMoved;

  final Editor editor;
  final InkController ink;
  final String noteId;
  final double bodyWidth;
  final ScrollController scroll;

  /// A block went into the text: the note goes back to text mode.
  final VoidCallback onTextInserted;

  double get _scale => inkScale(ink.layer, bodyWidth);

  /// Places an item of [size] (view px) at the top center of the visible page.
  void _place(PageItemKind kind, String ref, Size size) {
    final s = _scale;
    final top = (scroll.hasClients ? scroll.offset : 0.0) + 72; // room for the rotate handle above
    final view = Rect.fromLTWH((bodyWidth - size.width) / 2, top, size.width, size.height);
    ink.addItem(
      PageItem(
        id: const Uuid().v4(),
        kind: kind,
        ref: ref,
        rect: Rect.fromLTWH(view.left / s, view.top / s, view.width / s, view.height / s),
      ),
      viewWidth: bodyWidth,
    );
  }

  Future<void> _photo(BuildContext context, WidgetRef ref) async {
    final path = await ref.read(pickImageProvider)(context);
    if (path == null) return;
    final store = ref.read(imageStoreProvider);
    final name = await store.importFile(path);
    final px = await _imageSize(store.fileFor(name)) ?? const Size(400, 300);
    final w = math.min(bodyWidth * 0.6, px.width);
    _place(PageItemKind.image, name, Size(w, w * px.height / px.width));
  }

  /// Behind / in front: the item stays on the page. Inline, left, right: it becomes an image block at the caret.
  void _layoutItem(PageItem item, String layout) {
    if (layout == 'behind' || layout == 'front') return ink.updateItem(item.copyWith(behind: layout == 'behind'));
    ink.removeItem(item.id);
    final b = _paragraph('', {
      'blockType': imageAttribution,
      'img': item.ref,
      'imgLayout': layout,
      'imgRatio': item.rect.height / item.rect.width,
    });
    onMoved?.call(b.id, item);
    _insertBlocks([b], caretIn: b);
  }

  String get _anchorId => editor.context.composer.selection?.extent.nodeId ?? editor.context.document.last.id;

  void _insertBlocks(List<DocumentNode> nodes, {required DocumentNode caretIn, int caretOffset = -1}) {
    var after = _anchorId;
    final caret = caretIn is TextNode && caretOffset >= 0 ? TextNodePosition(offset: caretOffset) : caretIn.endPosition;
    final requests = <EditRequest>[];
    for (final n in nodes) {
      requests.add(InsertNodeAfterNodeRequest(existingNodeId: after, newNode: n));
      after = n.id;
    }
    editor.execute([
      ...requests,
      ChangeSelectionRequest(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: caretIn.id, nodePosition: caret),
        ),
        SelectionChangeType.placeCaret,
        SelectionReason.userInteraction,
      ),
    ]);
    onTextInserted();
  }

  ParagraphNode _paragraph([String text = '', Map<String, dynamic>? meta]) =>
      ParagraphNode(id: const Uuid().v4(), text: AttributedText(text), metadata: meta);

  Future<void> _verse(BuildContext context) async {
    final refText = await showVerseRefDialog(context);
    final m = refText == null ? null : wholeVerseRef(refText);
    if (m == null) return;
    // The caret goes into the verse: the text is pasted or typed right there.
    final v = verseNode(ref: m.ref, refText: refText!, text: AttributedText(''));
    _insertBlocks([v], caretIn: v, caretOffset: 0);
  }

  Future<void> _speaker(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final tax = ref.read(taxonomyRepositoryProvider);
    final speakers = await tax.watchSpeakers().first;
    if (!context.mounted) return;
    final picked = await showModalBottomSheet<(String?, String)>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final s in speakers)
              ListTile(
                key: Key('speaker-${s.id}'),
                leading: const Icon(LucideIcons.mic),
                title: Text(s.name),
                onTap: () => Navigator.pop(sheet, (s.id, s.name)),
              ),
            ListTile(
              key: const Key('speakerNew'),
              leading: const Icon(LucideIcons.plus),
              title: Text(l.newSpeaker),
              onTap: () async {
                final c = TextEditingController();
                final name = await showDialog<String>(
                  context: sheet,
                  builder: (ctx) => AlertDialog(
                    title: Text(l.newSpeaker),
                    content: TextField(
                      controller: c,
                      autofocus: true,
                      decoration: InputDecoration(labelText: l.name),
                      onSubmitted: (v) => Navigator.pop(ctx, v),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
                      FilledButton(
                        key: const Key('speakerNameOk'),
                        onPressed: () => Navigator.pop(ctx, c.text),
                        child: Text(l.ok),
                      ),
                    ],
                  ),
                );
                if (name != null && name.trim().isNotEmpty && sheet.mounted) Navigator.pop(sheet, (null, name.trim()));
              },
            ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    final id = picked.$1 ?? await tax.addSpeaker(picked.$2);
    final notes = ref.read(noteRepositoryProvider);
    final current = (await notes.getNote(noteId))?.speakerIds ?? const [];
    await notes.setSpeakers(noteId, {...current, id}.toList());
    final p = _paragraph('🎙 ${picked.$2}');
    _insertBlocks([p], caretIn: p);
  }

  Future<void> _link(BuildContext context, WidgetRef ref) async {
    final target = await pickNoteToLink(context, ref, noteId);
    if (target == null || !context.mounted) return;
    final title = target.title.isEmpty ? AppLocalizations.of(context).untitled : target.title;
    final link = LinkAttribution.fromUri(Uri.parse(noteLinkUrl(target.id)));
    final ext = editor.context.composer.selection?.extent;
    final node = ext == null ? null : editor.context.document.getNodeById(ext.nodeId);
    if (ext != null && node is TextNode && ext.nodePosition is TextNodePosition) {
      final at = (ext.nodePosition as TextNodePosition).offset;
      editor.execute([
        InsertTextRequest(documentPosition: ext, textToInsert: title, attributions: {link}),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(
              nodeId: node.id,
              nodePosition: TextNodePosition(offset: at + title.length),
            ),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.userInteraction,
        ),
      ]);
      onTextInserted();
    } else {
      final p = ParagraphNode(
        id: const Uuid().v4(),
        text: AttributedText(title)..addAttribution(link, SpanRange(0, title.length - 1)),
      );
      _insertBlocks([p], caretIn: p);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    Widget button(String key, IconData icon, String label, VoidCallback onTap) => SizedBox(
      width: 84,
      child: InkWell(
        key: Key(key),
        borderRadius: BorderRadius.circular(SdRadius.control),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(SdRadius.control),
                ),
                child: Icon(icon, color: scheme.primary),
              ),
              const SizedBox(height: 6),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
    return ListenableBuilder(
      listenable: ink,
      builder: (context, _) => Column(
        key: const Key('insertPalette'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_itemActions(context, ref) case final actions when actions.isNotEmpty)
            SheetSection(l.secSelection, actions),
          if (ink.layer.items.where((i) => i.id == ink.selectedItemId).firstOrNull case final i?
              when i.kind == PageItemKind.image)
            SheetSection(
              l.imgLayout,
              imageLayoutChoices(context, current: i.behind ? 'behind' : 'front', onPick: (p) => _layoutItem(i, p)),
            ),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              button('insert-photo', LucideIcons.imagePlus, l.insertPhoto, () => _photo(context, ref)),
              button('insert-sticker', LucideIcons.sticker, l.insertSticker, () async {
                if (await pickSticker(context) case (final kind, final id)) _place(kind, id, const Size(96, 96));
              }),
              button('insert-box', LucideIcons.square, l.insertBox, () {
                final p = _paragraph('', {'sdFrame': true});
                _insertBlocks([p], caretIn: p);
              }),
              PopupMenuButton<String>(
                tooltip: l.insertSeparator,
                onSelected: (style) {
                  final p = _paragraph();
                  _insertBlocks([
                    HorizontalRuleNode(id: const Uuid().v4(), metadata: {'sepStyle': style}),
                    p,
                  ], caretIn: p);
                },
                itemBuilder: (_) => [
                  for (final s in separatorStyles)
                    PopupMenuItem(
                      key: Key('separator-$s'),
                      value: s,
                      child: SizedBox(width: 160, child: SeparatorPreview(style: s)),
                    ),
                ],
                child: IgnorePointer(child: button('insert-separator', LucideIcons.minus, l.insertSeparator, () {})),
              ),
              button('insert-verse', LucideIcons.bookOpenText, l.insertVerse, () => _verse(context)),
              button('insert-speaker', LucideIcons.mic, l.insertSpeaker, () => _speaker(context, ref)),
              button('insert-link', LucideIcons.link, l.insertLink, () => _link(context, ref)),
            ],
          ),
        ],
      ),
    );
  }

  /// Delete, crop and filters of the selected item, before the insert buttons.
  List<Widget> _itemActions(BuildContext context, WidgetRef ref) {
    final item = ink.layer.items.where((i) => i.id == ink.selectedItemId).firstOrNull;
    if (item == null) return const [];
    final l = AppLocalizations.of(context);
    final store = ref.read(imageStoreProvider);
    final image = item.kind == PageItemKind.image;
    return [
      if (item.kind == PageItemKind.verse) ...[
        FilledButton.tonalIcon(
          key: const Key('verseItemEdit'),
          icon: const Icon(LucideIcons.penLine, size: 18),
          label: Text(l.verseItemEdit),
          onPressed: () => editVerseItem(context, ink, item),
        ),
        FilledButton.tonalIcon(
          key: const Key('verseInline'),
          icon: const Icon(LucideIcons.textCursorInput, size: 18),
          label: Text(l.verseInline),
          onPressed: () {
            final v = verseNodeFrom(item);
            ink.removeItem(item.id);
            onMoved?.call(v.id, item);
            _insertBlocks([v], caretIn: v);
          },
        ),
      ],
      IconButton(
        key: const Key('itemDelete'),
        tooltip: l.itemDelete,
        icon: const Icon(LucideIcons.trash2),
        onPressed: () => ink.removeItem(item.id),
      ),
      if (image && store.fileFor(item.ref).existsSync()) ...[
        IconButton(
          key: const Key('itemCrop'),
          tooltip: l.itemCrop,
          icon: const Icon(LucideIcons.crop),
          onPressed: () async {
            // Whole image's aspect, from the displayed part and the crop.
            final aspect = (item.rect.width / item.crop.width) / (item.rect.height / item.crop.height);
            final crop = await showCropDialog(
              context,
              file: store.fileFor(item.ref),
              aspect: aspect,
              initial: item.crop,
            );
            if (crop == null || crop == item.crop) return;
            // The item keeps its scale: its frame follows the new visible part.
            final full = Size(item.rect.width / item.crop.width, item.rect.height / item.crop.height);
            ink.updateItem(
              item.copyWith(
                crop: crop,
                rect: Rect.fromLTWH(
                  item.rect.left + (crop.left - item.crop.left) * full.width,
                  item.rect.top + (crop.top - item.crop.top) * full.height,
                  crop.width * full.width,
                  crop.height * full.height,
                ),
              ),
            );
          },
        ),
        for (final f in ImageFilterKind.values)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Tooltip(
              message: filterName(l, f),
              child: InkWell(
                key: Key('filter-${f.name}'),
                borderRadius: BorderRadius.circular(6),
                onTap: () => ink.updateItem(item.copyWith(filter: f)),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: item.filter == f ? Theme.of(context).colorScheme.primary : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: PageItemContent(
                    item: item.copyWith(filter: f, rotation: 0),
                    store: store,
                  ),
                ),
              ),
            ),
          ),
      ],
    ];
  }
}
