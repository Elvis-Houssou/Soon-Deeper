import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show AppExitResponse;

import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:super_editor/super_editor.dart';

import '../app/providers.dart';
import '../data/models.dart';
import '../data/note_repository.dart';
import '../editor/editor_style.dart';
import '../editor/block_effects.dart';
import '../editor/element_panel.dart';
import '../editor/note_document.dart';
import '../editor/separator_block.dart';
import '../editor/text_palette.dart';
import '../editor/verse_auto_format.dart';
import '../editor/verse_block.dart';
import '../ink/ink_canvas.dart';
import '../ink/ink_controller.dart';
import '../ink/ink_model.dart';
import '../ink/ink_settings.dart';
import '../ink/ruler.dart';
import '../ink/stylus_palette.dart';
import '../insert/insert_palette.dart';
import '../insert/page_items_view.dart';
import '../export/export_screen.dart';
import '../l10n/app_localizations.dart';
import '../library/category_chips.dart' show categoryPath;
import '../library/library_controller.dart';
import '../verses/verse_parser.dart';
import '../verses/verse_ref.dart';
import '../verses/verse_style.dart';
import 'note_editor_controller.dart';
import 'note_dock.dart';
import 'note_metadata_sheet.dart';
import '../app/theme.dart';
import 'mode_bar.dart';
import 'page_palette.dart';
import 'paper_background.dart';
import 'tool_sheet.dart';
import '../insert/free_verse.dart';
import '../editor/image_block.dart';

import 'package:uuid/uuid.dart';

/// Texte: typing edits the text; Stylet: the free layer catches pointers.
/// Texte: typing; Stylet: ink; Insérer: page items and blocks; Page: background.
enum NoteMode { text, stylus, insert, page }

class NoteScreen extends ConsumerStatefulWidget {
  const NoteScreen({super.key, required this.noteId, this.isNew = false});

  final String noteId;

  /// A note just created with "+": the cursor starts in the text.
  final bool isNew;

  @override
  ConsumerState<NoteScreen> createState() => _NoteScreenState();
}

class _NoteScreenState extends ConsumerState<NoteScreen> with WidgetsBindingObserver {
  final _title = TextEditingController();
  final _bodyFocus = FocusNode();
  MutableDocument? _doc;
  final _composer = MutableDocumentComposer();
  Editor? _ed;
  VerseAutoFormatter? _autoFormat;
  InkController? _ink;
  final _scroll = ScrollController();
  final _canvasKey = GlobalKey<InkCanvasState>();
  final _stylusFocus = FocusNode();
  NoteMode _mode = NoteMode.text;
  bool _sheetOpen = false;
  bool _kbUp = false;

  /// Height of the open sheet: the page stops above it, so caret auto-scroll sees it.
  double _sheetH = 0;
  final _sheetKey = GlobalKey();
  final _layoutKey = GlobalKey();

  /// Verses and images moved between the text and the page this session: (block id, block type, item).
  /// Text and ink keep separate undo histories, so an undo on one side could leave a move in neither place.
  final _moves = <_Move>[];
  double _bottomPad = 120;
  double _bodyWidth = 1;
  Ruler? _ruler;

  /// Once the note has had ink, an empty layer is saved as '' (cleared).
  bool _hadInk = false;

  /// Stored ink this version cannot read: shown as nothing, never overwritten.
  bool _inkLocked = false;

  /// Verse block holding the caret, if any: its panel is shown.
  String? _verseNodeId;
  late final NoteRepository _repo = ref.read(noteRepositoryProvider);
  late final NoteEditorController _editor = NoteEditorController(_repo, widget.noteId);
  NoteDetail? _note;
  List<VerseRef> _verses = const [];

  /// Note the caret's link points to, if any.
  String? _linkNoteId;

  // Desktop window close can skip inactive/paused: save before exiting.
  late final _exitListener = AppLifecycleListener(
    onExitRequested: () async {
      await _editor.flush();
      return AppExitResponse.exit;
    },
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _exitListener;
    _load();
  }

  Future<void> _load() async {
    final n = await _repo.getNote(widget.noteId);
    if (!mounted || n == null) return;
    _title.text = n.title;
    final doc = documentFromNote(documentJson: n.documentJson, plainText: n.plainText)..addListener((_) => _changed());
    _ed = createDefaultDocumentEditor(document: doc, composer: _composer, isHistoryEnabled: true);
    _autoFormat = VerseAutoFormatter(_ed!);
    final ink = InkController(inkFromJson(n.inkJson));
    _hadInk = !ink.layer.isEmpty;
    _inkLocked = !inkReadable(n.inkJson);
    ink.addListener(_inkChanged);
    _ink = ink;
    _updatePad();
    _composer.selectionNotifier.addListener(_selectionChanged);
    if (widget.isNew) {
      final first = doc.first;
      _composer.setSelectionWithReason(
        DocumentSelection.collapsed(
          position: DocumentPosition(nodeId: first.id, nodePosition: first.endPosition),
        ),
      );
    }
    setState(() {
      _doc = doc;
      _note = n;
      _verses = _detect();
    });
  }

  List<VerseRef> _detect() {
    final seen = <VerseRef>{};
    return [
      for (final m in findVerseRefs('${_title.text}\n$_bodyText'))
        if (seen.add(m.ref)) m.ref,
    ];
  }

  void _selectionChanged() {
    final id = _composer.selection?.extent.nodeId;
    final node = id == null ? null : _doc?.getNodeById(id);
    final verseId = node?.getMetadataValue('blockType') == verseAttribution ? id : null;
    if (verseId != _verseNodeId && mounted) setState(() => _verseNodeId = verseId);
    String? link;
    final pos = _composer.selection?.extent.nodePosition;
    if (node is TextNode && pos is TextNodePosition) {
      // The caret right after a link's last letter is still "in" it.
      for (final o in {pos.offset, pos.offset - 1}) {
        if (o < 0 || o >= node.text.length) continue;
        for (final a in node.text.getAllAttributionsAt(o)) {
          if (a is LinkAttribution) link ??= noteIdFromLink(a.plainTextUri);
        }
      }
    }
    if (link != _linkNoteId && mounted) setState(() => _linkNoteId = link);
  }

  Future<void> _openVersePanel() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheet) => ElementPanel(
      editor: _ed!,
      nodeId: _verseNodeId!,
      onDone: () => Navigator.pop(sheet),
      onFloat: _inkLocked
          ? null
          : () {
              final id = _verseNodeId!;
              Navigator.pop(sheet);
              _floatVerse(id);
            },
    ),
  );

  /// Takes the block [nodeId] out of the text (or swaps it for [keep]) and gives where it was, in page coordinates.
  Rect? _liftBlock(String nodeId, {ParagraphNode? keep}) {
    final layout = _layoutKey.currentState as DocumentLayout?;
    final comp = layout?.getComponentByNodeId(nodeId)?.context.findRenderObject() as RenderBox?;
    final body = _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    final doc = _doc;
    if (comp == null || body == null || _ink == null || doc == null) return null;
    final view = body.globalToLocal(comp.localToGlobal(Offset.zero)) & comp.size;
    final s = inkScale(_ink!.layer, _bodyWidth);
    // The caret moves to a neighbour before the block goes; a note keeps at least one paragraph.
    final spare = keep == null && doc.nodeCount == 1
        ? ParagraphNode(id: Editor.createNodeId(), text: AttributedText())
        : null;
    final next = keep ?? spare ?? doc.getNodeAfterById(nodeId) ?? doc.getNodeBeforeById(nodeId)!;
    _ed!.execute([
      if (keep != null)
        ReplaceNodeRequest(existingNodeId: nodeId, newNode: keep)
      else ...[
        if (spare != null) InsertNodeAfterNodeRequest(existingNodeId: nodeId, newNode: spare),
        ChangeSelectionRequest(
          DocumentSelection.collapsed(
            position: DocumentPosition(nodeId: next.id, nodePosition: next.beginningPosition),
          ),
          SelectionChangeType.placeCaret,
          SelectionReason.contentChange,
        ),
        DeleteNodeRequest(nodeId: nodeId),
      ],
    ]);
    return Rect.fromLTWH(view.left / s, (view.top + _scroll.offset) / s, view.width / s, view.height / s);
  }

  /// Lifts the verse block [nodeId] out of the text onto the page, where it was, and selects it.
  void _floatVerse(String nodeId) {
    final node = _doc?.getNodeById(nodeId);
    if (node is! TextNode) return;
    final page = _liftBlock(nodeId);
    if (page == null) return;
    // Only the verse's own box (its width and place in the line), minus the block's 6 px margins.
    final w = ((node.getMetadataValue('verseWidth') as num?)?.toDouble() ?? 1).clamp(.3, 1.0);
    final scale = ((node.getMetadataValue('verseScale') as num?)?.toDouble() ?? 1).clamp(.5, 2.0);
    final shift = switch (node.getMetadataValue('verseAlign')) {
      'center' => (1 - w) / 2,
      'end' => 1 - w,
      _ => 0.0,
    };
    final m = 6 / inkScale(_ink!.layer, _bodyWidth);
    final box = Rect.fromLTWH(page.left + page.width * shift, page.top + m, page.width * w, page.height - 2 * m);
    // Laid out narrower by its text size, then scaled up into the box: the same look as in the text.
    final viewWidth = box.width * inkScale(_ink!.layer, _bodyWidth);
    final item = verseItemFrom(node, pageRect: box, baseWidth: viewWidth / scale);
    _addMove(nodeId, verseAttribution, item);
    _ink!.addItem(item, viewWidth: _bodyWidth);
    _pickVerse(item.id);
  }

  /// Tap on an image block's picture: choose its place.
  Future<void> _imageBlockMenu(String nodeId) async {
    final node = _doc?.getNodeById(nodeId);
    if (node is! ParagraphNode) return;
    final current = node.getMetadataValue('imgLayout') as String? ?? 'inline';
    final pick = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: imageLayoutChoices(
            sheet,
            current: current,
            onPick: (p) => Navigator.pop(sheet, p),
            onPage: !_inkLocked,
          ),
        ),
      ),
    );
    if (pick == null || pick == current || !mounted) return;
    if (pick != 'behind' && pick != 'front') {
      _ed!.execute([
        ReplaceNodeRequest(
          existingNodeId: nodeId,
          newNode: node.copyParagraphWith(metadata: {...node.metadata, 'imgLayout': pick}),
        ),
      ]);
      return;
    }
    // On the page: the picture becomes a free item where it was; text beside it stays as a paragraph.
    final text = node.text.toPlainText().trim().isEmpty ? null : ParagraphNode(id: nodeId, text: node.text);
    final ratio = (node.getMetadataValue('imgRatio') as num?)?.toDouble() ?? .75;
    final r = _liftBlock(nodeId, keep: text);
    if (r == null) return;
    final w = current == 'inline' ? r.width : r.width * .4;
    final item = PageItem(
      id: const Uuid().v4(),
      kind: PageItemKind.image,
      ref: node.getMetadataValue('img') as String? ?? '',
      rect: Rect.fromLTWH(current == 'right' ? r.right - w : r.left, r.top, w, w * ratio),
      behind: pick == 'behind',
    );
    _addMove(nodeId, imageAttribution, item);
    _ink!.addItem(item, viewWidth: _bodyWidth);
  }

  /// Long press on a free verse: Insérer mode, with it selected and its actions shown.
  void _pickVerse(String id) {
    _setMode(NoteMode.insert);
    _ink?.selectItem(id);
    setState(() => _sheetOpen = true);
    _updatePad();
    // The panel covers the lower half: bring the verse up into view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final i = _ink?.layer.items.where((i) => i.id == id).firstOrNull;
      if (i == null || !_scroll.hasClients || !mounted) return;
      final p = _scroll.position;
      final top = i.rect.top * inkScale(_ink!.layer, _bodyWidth);
      if (top - p.pixels > 0 && top - p.pixels < p.viewportDimension * .35) return;
      final to = (top - 80).clamp(0.0, p.maxScrollExtent);
      final d = sdDur(context, SdMotion.base);
      d == Duration.zero ? _scroll.jumpTo(to) : _scroll.animateTo(to, duration: d, curve: SdMotion.move);
    });
  }

  /// The note's text with its free verses, for saving, search and verse chips.
  String get _bodyText => [
    if (_doc != null) plainTextOf(_doc!),
    if (_ink != null && !_inkLocked) freeVersesText(_ink!.layer),
  ].where((t) => t.isNotEmpty).join('\n');

  Timer? _detectTimer;

  /// A new move replaces older ones on the same block or item: only the latest says where it belongs.
  void _addMove(String block, Attribution type, PageItem item) {
    _moves.removeWhere((m) => m.block == block || m.item.id == item.id);
    final m = _Move(block, type, item);
    _moves.add(m);
    // History sizes once the move is done: only an undo past them may put the item back.
    scheduleMicrotask(() {
      m.text = _ed?.history.length ?? 0;
      m.ink = _ink?.undoDepth ?? 0;
    });
  }

  /// After an undo, puts back on the page any moved verse or image left nowhere (a duplicate beats a loss).
  /// A deliberate deletion grows the histories instead, and stays deleted.
  void _keepMoves() {
    if (_moves.isEmpty) return;
    // Checked once the current edit is over: a move in progress records its new pair first.
    scheduleMicrotask(() {
      final doc = _doc, ink = _ink, ed = _ed;
      if (!mounted || doc == null || ink == null || ed == null) return;
      for (final m in List.of(_moves)) {
        if (m.text < 0) continue;
        final undone = ed.history.length < m.text || ink.undoDepth < m.ink;
        final inText = doc.getNodeById(m.block)?.getMetadataValue('blockType') == m.type;
        if (undone && !inText && !ink.layer.items.any((i) => i.id == m.item.id)) {
          ink.addItem(m.item, viewWidth: _bodyWidth);
          m.ink = ink.undoDepth;
        }
      }
    });
  }

  /// Enter inside an image block's text copies the image into the new block: only the first keeps it.
  /// Backspace at its start turns it into a paragraph that would keep a hidden photo: that one drops it.
  void _dedupeImages(Document doc) {
    String? prev;
    for (final n in doc) {
      final img = n.getMetadataValue('img');
      final hidden = n.getMetadataValue('blockType') != imageAttribution;
      if (n is ParagraphNode && img != null && (img == prev || hidden)) {
        final type = n.getMetadataValue('blockType');
        final plain = ParagraphNode(id: n.id, text: n.text, metadata: {if (hidden && type != null) 'blockType': type});
        scheduleMicrotask(() {
          if (mounted && _doc?.getNodeById(n.id)?.getMetadataValue('img') == img) {
            _ed!.execute([ReplaceNodeRequest(existingNodeId: n.id, newNode: plain)]);
          }
        });
      }
      prev = img as String?;
    }
  }

  void _changed() {
    final doc = _doc;
    if (doc == null) return;
    _keepMoves();
    _dedupeImages(doc);
    _editor.onChangedDeferred(
      () => (
        title: _title.text,
        plainText: _bodyText,
        documentJson: documentToJson(doc),
        inkJson: _inkLocked ? null : _ink?.toJson() ?? (_hadInk ? '' : null),
      ),
    );
    _selectionChanged(); // the block under the caret may have stopped being a verse
    // Verse chips: detected after the typing pause, never on each keystroke.
    _detectTimer?.cancel();
    _detectTimer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      final v = _detect();
      if (v.length != _verses.length || !v.indexed.every((e) => _verses[e.$1] == e.$2)) {
        setState(() => _verses = v);
      }
    });
    _updatePad(); // deleting text must not leave ink beyond the page end
  }

  void _inkChanged() {
    _keepMoves();
    if (!(_ink?.layer.isEmpty ?? true)) _hadInk = true;
    _changed();
    _updatePad();
  }

  /// The page always reaches 300 px below the lowest stroke, plus 600 px of
  /// blank page in stylus mode.
  void _updatePad() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !_scroll.hasClients || _ink == null) return;
    final pos = _scroll.position;
    // Last lines and the caret scroll above the dock, and above the sheet when it is open.
    final sheet = _sheetOpen ? (_sheetKey.currentContext?.size?.height ?? 0) : 0.0;
    if ((sheet - _sheetH).abs() > 1) setState(() => _sheetH = sheet);
    final base = _mode == NoteMode.stylus ? 600.0 : 120.0;
    final layer = _ink!.layer;
    final inkBottom = layer.isEmpty ? 0.0 : layer.bounds.bottom * inkScale(layer, _bodyWidth);
    double need;
    if (inkBottom + 300 <= pos.viewportDimension && pos.maxScrollExtent == 0) {
      need = base;
    } else if (pos.maxScrollExtent == 0) {
      need = math.max(base, inkBottom + 300);
    } else {
      final textHeight = pos.maxScrollExtent + pos.viewportDimension - _bottomPad;
      need = math.max(base, inkBottom + 300 - textHeight);
    }
    if ((need - _bottomPad).abs() > 1) setState(() => _bottomPad = need);
  });

  /// Dock tap: another tool switches and opens its sheet; the current one toggles the sheet.
  void _tapMode(NoteMode m) {
    if (m == _mode) {
      setState(() => _sheetOpen = !_sheetOpen);
    } else {
      _setMode(m);
      setState(() => _sheetOpen = true);
    }
    // The text sheet over a raised keyboard: drop the keyboard, the selection stays.
    if (_sheetOpen && MediaQuery.viewInsetsOf(context).bottom > 0) _bodyFocus.unfocus();
    _updatePad();
  }

  void _closeSheet() {
    setState(() => _sheetOpen = false);
    _updatePad();
  }

  void _setMode(NoteMode m) {
    if (m == _mode) return;
    setState(() => _mode = m);
    if (m == NoteMode.stylus || m == NoteMode.insert) {
      _bodyFocus.unfocus();
      _stylusFocus.requestFocus();
    }
    if (m != NoteMode.stylus) {
      _canvasKey.currentState?.commitLive();
      _ink?.clearSelection();
    }
    if (m != NoteMode.insert) _ink?.selectItem(null);
    if (m == NoteMode.text && !_sheetOpen) _bodyFocus.requestFocus();
    _updatePad();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _canvasKey.currentState?.commitLive();
      _editor.flush();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _exitListener.dispose();
    _editor.dispose();
    // A new note left empty (nothing typed or drawn, or all of it undone) goes to the trash.
    final doc = _doc;
    final empty =
        _title.text.trim().isEmpty && (doc == null || plainTextOf(doc).trim().isEmpty) && (_ink?.layer.isEmpty ?? true);
    if (widget.isNew && (!_editor.hasEdits || empty)) _repo.trashNote(widget.noteId);
    _title.dispose();
    _detectTimer?.cancel();
    _composer.selectionNotifier.removeListener(_selectionChanged);
    _autoFormat?.dispose();
    _ink?.removeListener(_inkChanged);
    _ink?.dispose();
    _scroll.dispose();
    _stylusFocus.dispose();
    _ed?.dispose();
    _composer.dispose();
    _bodyFocus.dispose();
    super.dispose();
  }

  Future<void> _openInfo() async {
    await _editor.flush();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => NoteMetadataSheet(noteId: widget.noteId),
    );
    await _reloadNote();
  }

  Future<void> _reloadNote() async {
    final n = await _repo.getNote(widget.noteId);
    if (mounted && n != null) setState(() => _note = n);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final note = _note;
    final outer = Theme.of(context);
    final outerDark = outer.brightness == Brightness.dark;
    // A fixed-tone background (Abysse, Parchemin…) gets the theme that keeps its text readable.
    final pageDark = note == null ? outerDark : paperIsDark(note.paper, note.paperColor, outer.brightness);
    final theme = pageDark == outerDark ? outer : (pageDark ? buildDarkTheme() : buildLightTheme());
    final lang = Localizations.localeOf(context).languageCode;
    final marks = ref.watch(bookmarksProvider).value ?? const [];
    final noteMarks = marks.where((m) => m.noteId == widget.noteId).toList();
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final customStyles = ref.watch(customVerseStylesProvider).value ?? const <VerseStyle>[];
    final defaultStyle = ref.watch(settingsProvider.select((s) => s.defaultVerseStyleId));
    VerseStyle styleFor(String? id) => resolveVerseStyle(id, customStyles, defaultStyle);
    final inkSettings = ref.watch(inkSettingsProvider);
    final kbUp = MediaQuery.viewInsetsOf(context).bottom > 0;
    // Only this screen's keyboard: a picker or dialog over it keeps the sheet (and its palette) alive.
    if (kbUp && !_kbUp && _sheetOpen && (ModalRoute.of(context)?.isCurrent ?? true)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _closeSheet());
    }
    _kbUp = kbUp;
    final cats = ref.watch(categoryTreeProvider).value ?? const [];
    final crumbs = note?.categoryId == null ? null : categoryPath(cats, note!.categoryId!);

    // Built only once the note is loaded.
    Widget palette() => KeyedSubtree(
      key: ValueKey(_mode),
      child: switch (_mode) {
        NoteMode.text => TextPalette(editor: _ed!, customStyles: customStyles),
        NoteMode.stylus => StylusPalette(ink: _ink!),
        NoteMode.insert => InsertPalette(
          editor: _ed!,
          ink: _ink!,
          noteId: widget.noteId,
          bodyWidth: _bodyWidth,
          scroll: _scroll,
          onMoved: (block, item) =>
              _addMove(block, item.kind == PageItemKind.verse ? verseAttribution : imageAttribution, item),
          onTextInserted: () {
            _setMode(NoteMode.text);
            _closeSheet();
            _bodyFocus.requestFocus();
          },
        ),
        NoteMode.page => PagePalette(note: note!, onChanged: _reloadNote),
      },
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(LucideIcons.chevronLeft),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        titleSpacing: 0,
        title: crumbs == null
            ? null
            : Text(
                crumbs.map((c) => c.name).join(' › '),
                key: const Key('noteCrumbs'),
                style: TextStyle(fontSize: 13, color: outer.colorScheme.onSurfaceVariant),
              ),
        actions: [
          IconButton(
            tooltip: l.bookmark,
            icon: Icon(LucideIcons.bookmark, color: noteMarks.isEmpty ? null : SdColors.coral)
                .animate(key: ValueKey(noteMarks.isEmpty))
                .scaleXY(begin: .7, end: 1, duration: sdDur(context, 450.ms), curve: Curves.elasticOut),
            onPressed: () async {
              final repo = ref.read(bookmarkRepositoryProvider);
              if (noteMarks.isEmpty) {
                await repo.addBookmark(widget.noteId);
              } else {
                for (final m in noteMarks) {
                  await repo.removeBookmark(m.id);
                }
              }
            },
          ),
          IconButton(tooltip: l.info, icon: const Icon(LucideIcons.info), onPressed: _openInfo),
          PopupMenuButton<void>(
            icon: const Icon(LucideIcons.ellipsis),
            itemBuilder: (_) => [
              PopupMenuItem(
                key: const Key('exportPdf'),
                onTap: () async {
                  await _editor.flush();
                  if (!context.mounted) return;
                  final title = _title.text.trim().isEmpty ? l.untitled : _title.text.trim();
                  context.push(
                    '/export',
                    extra: ExportRequest(noteIds: [widget.noteId], title: title),
                  );
                },
                child: Text(l.exportPdf),
              ),
              PopupMenuItem(
                onTap: () async {
                  await _editor.flush();
                  await _repo.trashNote(widget.noteId);
                  if (context.mounted) context.pop();
                },
                child: Text(l.moveToTrash),
              ),
            ],
          ),
        ],
      ),
      body: note == null
          ? const SizedBox.shrink()
          : Stack(
              children: [
                Padding(
                  padding: EdgeInsets.only(bottom: _sheetOpen && !wide ? _sheetH : 0),
                  child: Column(
                    children: [
                      // Tablet and desktop: modes and the current tool's controls above the page.
                      if (wide)
                        Material(
                          key: const Key('wideTools'),
                          color: theme.colorScheme.surfaceContainerLow,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ModeBar(
                                key: const Key('modeBar'),
                                mode: _mode,
                                onTap: _setMode,
                                disabled: _inkLocked ? const {NoteMode.stylus, NoteMode.insert} : const {},
                                disabledTip: l.inkNewerVersion,
                              ),
                              const Divider(height: 1),
                              SizedBox(
                                // Same height for every tool: switching never moves the page under a drawing.
                                height: 124,
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  child: PaletteBar(child: palette()),
                                ),
                              ),
                              const Divider(height: 1),
                            ],
                          ),
                        )
                      else
                        const SizedBox.shrink(),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: PaperBackground(
                                paper: note.paper,
                                color: note.paperColor,
                                photo: note.paperPhoto,
                                store: ref.read(imageStoreProvider),
                                theme: theme,
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                                  child: Column(
                                    children: [
                                      TextField(
                                        controller: _title,
                                        onChanged: (_) => _changed(),
                                        textInputAction: TextInputAction.next,
                                        onSubmitted: (_) => _bodyFocus.requestFocus(),
                                        style: theme.textTheme.headlineMedium?.copyWith(
                                          fontSize: 28,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        decoration: InputDecoration.collapsed(hintText: l.noteTitleHint),
                                      ),
                                      const SizedBox(height: 12),
                                      Expanded(
                                        child: LayoutBuilder(
                                          builder: (context, box) {
                                            _bodyWidth = box.maxWidth;
                                            return CallbackShortcuts(
                                              bindings: {
                                                if (_mode == NoteMode.stylus || _mode == NoteMode.insert) ...{
                                                  const SingleActivator(LogicalKeyboardKey.keyZ, control: true): () =>
                                                      _ink!.undo(),
                                                  const SingleActivator(LogicalKeyboardKey.keyZ, meta: true): () =>
                                                      _ink!.undo(),
                                                  const SingleActivator(LogicalKeyboardKey.keyY, control: true): () =>
                                                      _ink!.redo(),
                                                  const SingleActivator(
                                                    LogicalKeyboardKey.keyZ,
                                                    control: true,
                                                    shift: true,
                                                  ): () =>
                                                      _ink!.redo(),
                                                },
                                              },
                                              child: Focus(
                                                focusNode: _stylusFocus,
                                                child: Stack(
                                                  children: [
                                                    // Always mounted: a child appearing here would shift the editor and rebuild it.
                                                    Positioned.fill(
                                                      child: Visibility(
                                                        visible: _mode != NoteMode.insert,
                                                        child: IgnorePointer(
                                                          child: PageItemsView(
                                                            key: const Key('behindItems'),
                                                            controller: _ink!,
                                                            scroll: _scroll,
                                                            width: _bodyWidth,
                                                            active: false,
                                                            behind: true,
                                                            store: ref.read(imageStoreProvider),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    Positioned.fill(
                                                      child: SuperEditor(
                                                        key: const Key('noteBody'),
                                                        documentLayoutKey: _layoutKey,
                                                        editor: _ed!,
                                                        focusNode: _bodyFocus,
                                                        scrollController: _scroll,
                                                        // One IME role per note: a linked note opens over this one.
                                                        inputRole: 'note-${widget.noteId}',
                                                        autofocus: widget.isNew,
                                                        stylesheet: noteStylesheet(
                                                          theme,
                                                          verseStyle: styleFor,
                                                          bottomPadding: _bottomPad,
                                                        ),
                                                        componentBuilders: [
                                                          VerseComponentBuilder(styleFor: styleFor, languageCode: lang),
                                                          ImageBlockComponentBuilder(
                                                            store: ref.read(imageStoreProvider),
                                                            onMenu: _imageBlockMenu,
                                                          ),
                                                          const BoxedParagraphComponentBuilder(),
                                                          const SeparatorComponentBuilder(),
                                                          ...defaultComponentBuilders,
                                                        ],
                                                        selectionStyle: noteSelectionStyle(theme),
                                                        // The palette's menus take focus: keep the selection they act on.
                                                        selectionPolicies: const SuperEditorSelectionPolicies(
                                                          clearSelectionWhenEditorLosesFocus: false,
                                                          clearSelectionWhenImeConnectionCloses: false,
                                                        ),
                                                      ),
                                                    ),
                                                    Positioned.fill(
                                                      child: PageItemsView(
                                                        controller: _ink!,
                                                        scroll: _scroll,
                                                        width: _bodyWidth,
                                                        active: _mode == NoteMode.insert,
                                                        // In Insérer every item is on top, to be picked; otherwise those behind are drawn under the text.
                                                        behind: _mode == NoteMode.insert ? null : false,
                                                        store: ref.read(imageStoreProvider),
                                                        onPickVerse: _pickVerse,
                                                        onEditVerse: (i) => editVerseItem(context, _ink!, i),
                                                      ),
                                                    ),
                                                    Positioned.fill(
                                                      child: InkCanvas(
                                                        key: _canvasKey,
                                                        controller: _ink!,
                                                        scroll: _scroll,
                                                        pen: inkSettings.current,
                                                        ruler: inkSettings.rulerOn
                                                            ? (_ruler ??= Ruler(
                                                                center: Offset(_bodyWidth / 2, 220),
                                                                length: math.min(600, _bodyWidth - 80),
                                                              ))
                                                            : (_ruler = null), // off: comes back centered next time
                                                        onRulerChanged: (r) => setState(() => _ruler = r),
                                                        active: _mode == NoteMode.stylus,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                      // Phone, caret in a verse: its style pill takes this place.
                                      if (!_sheetOpen &&
                                          (_verseNodeId == null || wide) &&
                                          (_verses.isNotEmpty || _linkNoteId != null))
                                        SafeArea(
                                          top: false,
                                          child: Container(
                                            height: 52,
                                            // Sits above the floating dock.
                                            margin: const EdgeInsets.only(bottom: 84),
                                            child: ListView(
                                              scrollDirection: Axis.horizontal,
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                              children: [
                                                if (_linkNoteId case final target?)
                                                  Padding(
                                                    padding: const EdgeInsets.only(right: 6),
                                                    child: FutureBuilder(
                                                      key: ValueKey(target),
                                                      future: _repo.getNote(target),
                                                      builder: (context, snap) {
                                                        final n = snap.data;
                                                        final found = n != null && !n.trashed;
                                                        return ActionChip(
                                                          key: const Key('openLink'),
                                                          avatar: const Icon(LucideIcons.link, size: 18),
                                                          label: Text(
                                                            !snap.hasData &&
                                                                    snap.connectionState != ConnectionState.done
                                                                ? '…'
                                                                : found
                                                                ? (n.title.isEmpty ? l.untitled : n.title)
                                                                : l.noteNotFound,
                                                          ),
                                                          onPressed: found ? () => context.push('/note/$target') : null,
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                for (final v in _verses)
                                                  Padding(
                                                    padding: const EdgeInsets.only(right: 6),
                                                    child: ActionChip(
                                                      label: Text(formatVerseRef(v, lang)),
                                                      backgroundColor: const Color(0xFFFFE6DE),
                                                      labelStyle: const TextStyle(
                                                        color: Color(0xFF9A3A1F),
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                      side: BorderSide.none,
                                                      onPressed: () {
                                                        ref
                                                            .read(libraryFilterProvider.notifier)
                                                            .select(
                                                              NoteFilter(verseBook: v.book, verseChapter: v.chapter),
                                                              title: formatVerseRef(VerseRef(v.book, v.chapter), lang),
                                                            );
                                                        context.go('/');
                                                      },
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            if (wide && _verseNodeId != null)
                              SizedBox(
                                width: 280,
                                child: ElementPanel(
                                  key: ValueKey(_verseNodeId),
                                  editor: _ed!,
                                  nodeId: _verseNodeId!,
                                  onFloat: _inkLocked ? null : () => _floatVerse(_verseNodeId!),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (!wide)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: ToolSheet(key: _sheetKey, open: _sheetOpen, onClose: _closeSheet, child: palette()),
                  ),
                // Phone: the caret is in a verse — its style and size panel is one tap away.
                if (_verseNodeId != null && !wide && !_sheetOpen)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 90 + MediaQuery.paddingOf(context).bottom,
                    child: Center(
                      child: FilledButton.tonalIcon(
                        key: const Key('verseStyleButton'),
                        icon: const Icon(LucideIcons.palette, size: 18),
                        label: Text(l.verseStyle),
                        onPressed: _openVersePanel,
                      ),
                    ),
                  ),
                if (!wide)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 24 + MediaQuery.paddingOf(context).bottom,
                    child: Center(
                      child: NoteDock(
                        mode: _mode,
                        sheetOpen: _sheetOpen,
                        onTap: _tapMode,
                        disabled: _inkLocked ? const {NoteMode.stylus, NoteMode.insert} : const {},
                        disabledTip: l.inkNewerVersion,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// A verse or image moved between the text and the page, with the history sizes right after the move.
class _Move {
  _Move(this.block, this.type, this.item);

  final String block;
  final Attribution type;
  final PageItem item;
  int text = -1, ink = -1;
}
