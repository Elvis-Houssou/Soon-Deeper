import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:super_editor/super_editor.dart';

import '../app/providers.dart';
import '../app/theme.dart';
import '../data/models.dart';
import '../editor/block_effects.dart';
import '../editor/editor_style.dart';
import '../editor/image_block.dart';
import '../editor/note_document.dart';
import '../editor/separator_block.dart';
import '../editor/verse_block.dart';
import '../ink/ink_model.dart';
import '../ink/ink_painter.dart';
import '../insert/page_items_view.dart';
import '../note/paper_background.dart';
import '../verses/verse_style.dart';

/// Logical width a note is rendered at for the PDF.
const exportWidth = 720.0;
const _pad = 20.0;

/// A note drawn as on screen (title, text, verses, free layer, background),
/// full height, at [exportWidth], inside a [RepaintBoundary] keyed [boundaryKey].
class NoteExportView extends ConsumerStatefulWidget {
  const NoteExportView({super.key, required this.note, required this.boundaryKey});

  final NoteDetail note;
  final GlobalKey boundaryKey;

  @override
  ConsumerState<NoteExportView> createState() => NoteExportViewState();
}

class NoteExportViewState extends ConsumerState<NoteExportView> {
  final _layoutKey = GlobalKey();
  final _titleKey = GlobalKey();
  late final Editor _editor;
  late final InkLayer _layer;
  final _noScroll = ScrollController();

  @override
  void dispose() {
    _noScroll.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final n = widget.note;
    _editor = createDefaultDocumentEditor(
      document: documentFromNote(documentJson: n.documentJson, plainText: n.plainText),
      composer: MutableDocumentComposer(),
    );
    _layer = inkFromJson(n.inkJson);
  }

  /// Bottom of the title and of each block, in boundary coordinates.
  List<double> blockBottoms() {
    final root = widget.boundaryKey.currentContext!.findRenderObject()!;
    double bottomOf(BuildContext? c) {
      final box = c?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) return 0;
      return box.localToGlobal(Offset(0, box.size.height), ancestor: root).dy;
    }

    final layout = _layoutKey.currentState as DocumentLayout?;
    return [
      bottomOf(_titleKey.currentContext),
      for (final node in _editor.context.document)
        if (layout?.getComponentByNodeId(node.id) case final c?) bottomOf(c.context),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.note;
    // Paper is printed: light theme, except on a dark page.
    final theme = paperIsDark(n.paper, n.paperColor, Brightness.light) ? buildDarkTheme() : buildLightTheme();
    final custom = ref.watch(customVerseStylesProvider).value ?? const <VerseStyle>[];
    final defaultStyle = ref.watch(settingsProvider.select((s) => s.defaultVerseStyleId));
    VerseStyle styleFor(String? id) => resolveVerseStyle(id, custom, defaultStyle);
    final store = ref.read(imageStoreProvider);
    const bodyWidth = exportWidth - 2 * _pad;
    final scale = inkScale(_layer, bodyWidth);
    final inkBottom = _layer.isEmpty ? 0.0 : _layer.bounds.bottom * scale;

    return RepaintBoundary(
      key: widget.boundaryKey,
      child: SizedBox(
        width: exportWidth,
        child: Theme(
          data: theme,
          child: PaperBackground(
            paper: n.paper,
            color: n.paperColor,
            photo: n.paperPhoto,
            store: store,
            theme: theme,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(_pad, 24, _pad, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    n.title,
                    key: _titleKey,
                    style: theme.textTheme.headlineMedium?.copyWith(fontSize: 28, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: BoxConstraints(minHeight: inkBottom),
                    child: Stack(
                      children: [
                        // Pictures behind the text first.
                        for (final i in _layer.items.where((i) => i.behind))
                          Positioned.fromRect(
                            rect: Rect.fromLTRB(
                              i.rect.left * scale,
                              i.rect.top * scale,
                              i.rect.right * scale,
                              i.rect.bottom * scale,
                            ),
                            child: Transform.rotate(
                              angle: i.rotation,
                              child: PageItemContent(item: i, store: store),
                            ),
                          ),
                        // Its own shrink-wrapped scrollable: SuperReader becomes a sliver under any
                        // ancestor scrollable, and the export screen has one.
                        IgnorePointer(
                          child: CustomScrollView(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            slivers: [
                              SuperReader(
                                editor: _editor,
                                documentLayoutKey: _layoutKey,
                                shrinkWrap: true,
                                stylesheet: noteStylesheet(theme, verseStyle: styleFor, bottomPadding: 0),
                                componentBuilders: [
                                  VerseComponentBuilder(
                                    styleFor: styleFor,
                                    languageCode: Localizations.localeOf(context).languageCode,
                                  ),
                                  ImageBlockComponentBuilder(store: store),
                                  const BoxedParagraphComponentBuilder(),
                                  const SeparatorComponentBuilder(),
                                  ...defaultComponentBuilders,
                                ],
                              ),
                            ],
                          ),
                        ),
                        for (final i in _layer.items.where((i) => !i.behind))
                          Positioned.fromRect(
                            rect: Rect.fromLTRB(
                              i.rect.left * scale,
                              i.rect.top * scale,
                              i.rect.right * scale,
                              i.rect.bottom * scale,
                            ),
                            child: Transform.rotate(
                              angle: i.rotation,
                              child: PageItemContent(item: i, store: store),
                            ),
                          ),
                        Positioned.fill(
                          child: CustomPaint(
                            painter: InkPainter(layer: _layer, scale: scale, scroll: _noScroll),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
