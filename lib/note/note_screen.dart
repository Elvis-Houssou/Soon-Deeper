import 'dart:async';
import 'dart:ui' show AppExitResponse;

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
import '../editor/text_palette.dart';
import '../editor/verse_auto_format.dart';
import '../editor/verse_block.dart';
import '../l10n/app_localizations.dart';
import '../library/library_controller.dart';
import '../verses/verse_parser.dart';
import '../verses/verse_ref.dart';
import '../verses/verse_style.dart';
import 'note_editor_controller.dart';
import 'note_metadata_sheet.dart';
import 'paper_background.dart';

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

  /// Verse block holding the caret, if any: its panel is shown.
  String? _verseNodeId;
  late final NoteRepository _repo = ref.read(noteRepositoryProvider);
  late final NoteEditorController _editor = NoteEditorController(_repo, widget.noteId);
  NoteDetail? _note;
  List<VerseRef> _verses = const [];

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
  }

  Future<void> _openVersePanel() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheet) => ElementPanel(editor: _ed!, nodeId: _verseNodeId!, onDone: () => Navigator.pop(sheet)),
  );

  String get _bodyText => _doc == null ? '' : plainTextOf(_doc!);

  Timer? _detectTimer;

  void _changed() {
    final doc = _doc;
    if (doc == null) return;
    _editor.onChangedDeferred(
      () => (title: _title.text, plainText: plainTextOf(doc), documentJson: documentToJson(doc)),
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
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _editor.flush();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _exitListener.dispose();
    _editor.dispose();
    // A new note left without typing anything goes to the trash, not the library.
    if (widget.isNew && !_editor.hasEdits) _repo.trashNote(widget.noteId);
    _title.dispose();
    _detectTimer?.cancel();
    _composer.selectionNotifier.removeListener(_selectionChanged);
    _autoFormat?.dispose();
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
    final n = await _repo.getNote(widget.noteId);
    if (mounted && n != null) setState(() => _note = n);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final marks = ref.watch(bookmarksProvider).value ?? const [];
    final noteMarks = marks.where((m) => m.noteId == widget.noteId).toList();
    final note = _note;
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final customStyles = ref.watch(customVerseStylesProvider).value ?? const <VerseStyle>[];
    final defaultStyle = ref.watch(settingsProvider.select((s) => s.defaultVerseStyleId));
    VerseStyle styleFor(String? id) => resolveVerseStyle(id, customStyles, defaultStyle);

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (_verseNodeId != null && !wide)
            IconButton(
              key: const Key('verseStyleButton'),
              tooltip: l.verseStyle,
              icon: const Icon(Icons.palette_outlined),
              onPressed: _openVersePanel,
            ),
          IconButton(
            tooltip: l.bookmark,
            icon: Icon(noteMarks.isEmpty ? Icons.bookmark_outline : Icons.bookmark),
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
          IconButton(tooltip: l.info, icon: const Icon(Icons.info_outline), onPressed: _openInfo),
          PopupMenuButton<void>(
            itemBuilder: (_) => [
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
          : Column(
              children: [
                TextPalette(editor: _ed!, customStyles: customStyles),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: PaperBackground(
                          paper: note.paper,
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
                                  child: SuperEditor(
                                    key: const Key('noteBody'),
                                    editor: _ed!,
                                    focusNode: _bodyFocus,
                                    autofocus: widget.isNew,
                                    stylesheet: noteStylesheet(theme, verseStyle: styleFor),
                                    componentBuilders: [
                                      VerseComponentBuilder(styleFor: styleFor, languageCode: lang),
                                      const BoxedParagraphComponentBuilder(),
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
                                if (_verses.isNotEmpty)
                                  SafeArea(
                                    top: false,
                                    child: SizedBox(
                                      height: 52,
                                      child: ListView(
                                        scrollDirection: Axis.horizontal,
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                        children: [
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
                          child: ElementPanel(key: ValueKey(_verseNodeId), editor: _ed!, nodeId: _verseNodeId!),
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
