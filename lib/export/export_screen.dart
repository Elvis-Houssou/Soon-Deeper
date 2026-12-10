import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../backup/file_io.dart';
import '../data/models.dart';
import '../l10n/app_localizations.dart';
import 'note_export_view.dart';
import 'page_breaks.dart';
import 'pdf_builder.dart';

/// What to export: one note, or the notes the library shows, in that order.
class ExportRequest {
  const ExportRequest({required this.noteIds, required this.title});

  final List<String> noteIds;
  final String title;
}

const _accents = {
  'à': 'a', 'â': 'a', 'ä': 'a', 'á': 'a', 'ç': 'c', 'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
  'î': 'i', 'ï': 'i', 'í': 'i', 'ô': 'o', 'ö': 'o', 'ó': 'o', 'ù': 'u', 'û': 'u', 'ü': 'u', 'ú': 'u',
  'ÿ': 'y', 'ñ': 'n', 'œ': 'oe', 'æ': 'ae',
};

/// `<title as ASCII slug, 40 max>-AAAA-MM-JJ.pdf`.
String pdfFileName(String title, DateTime date) {
  final ascii = title.toLowerCase().split('').map((c) => _accents[c] ?? c).join();
  var slug = ascii.replaceAll(RegExp('[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  if (slug.length > 40) slug = slug.substring(0, 40).replaceAll(RegExp(r'-+$'), '');
  return '${slug.isEmpty ? 'soon-deeper' : slug}-${fileDate(date)}.pdf';
}

class ExportScreen extends ConsumerStatefulWidget {
  const ExportScreen({super.key, required this.request});

  final ExportRequest request;

  @override
  ConsumerState<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends ConsumerState<ExportScreen> {
  PdfPaper _paper = PdfPaper.a4;
  bool _busy = false;
  int _index = 0, _count = 0;
  NoteDetail? _note;
  // New keys for each note: a reused key would keep the previous note's view state.
  var _boundary = GlobalKey();
  var _view = GlobalKey<NoteExportViewState>();

  Future<void> _export() async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(noteRepositoryProvider);
    final notes = [
      for (final id in widget.request.noteIds)
        if (await repo.getNote(id) case final n? when !n.trashed) n,
    ];
    if (notes.isEmpty || !mounted) return;
    setState(() {
      _busy = true;
      _count = notes.length;
    });
    try {
      final pageHeight = _paper.format.availableHeight * exportWidth / _paper.format.availableWidth;
      final pages = <List<Uint8List>>[];
      for (final (i, n) in notes.indexed) {
        setState(() {
          _index = i + 1;
          _note = n;
          _boundary = GlobalKey();
          _view = GlobalKey<NoteExportViewState>();
        });
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return;
        // Wait for every picture of the note to be decoded, then paint.
        final images = <ImageProvider>[];
        void visit(Element e) {
          if (e.widget case Image(:final image)) images.add(image);
          e.visitChildren(visit);
        }

        _boundary.currentContext!.visitChildElements(visit);
        await Future.wait([for (final i in images) precacheImage(i, context, onError: (_, _) {})]);
        // shortcut: SVG stickers load from assets in a few ms, not awaited; await their loader if one prints blank.
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return;
        final boundary = _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final breaks = pageBreaks(
          blockBottoms: _view.currentState!.blockBottoms(),
          pageHeight: pageHeight,
          total: boundary.size.height,
        );
        pages.add(await capturePages(boundary, breaks));
      }
      final bytes = await buildPdf(pages, _paper);
      if (!mounted) return;
      final name = pdfFileName(widget.request.title, DateTime.now());
      if (await ref.read(saveBytesProvider)(context, bytes, name, 'pdf') && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.exportSaved)));
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _note = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final note = _note;
    return Scaffold(
      appBar: AppBar(title: Text(l.exportPdf)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.request.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            SegmentedButton<PdfPaper>(
              segments: [
                const ButtonSegment(
                  value: PdfPaper.a4,
                  label: Text('A4', key: Key('pdfPaper-a4')),
                ),
                ButtonSegment(
                  value: PdfPaper.letter,
                  label: Text(l.exportPaperLetter, key: const Key('pdfPaper-letter')),
                ),
              ],
              selected: {_paper},
              onSelectionChanged: _busy ? null : (s) => setState(() => _paper = s.first),
            ),
            const SizedBox(height: 8),
            Text(l.exportImagesHint, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('exportStart'),
              onPressed: _busy ? null : _export,
              icon: const Icon(LucideIcons.fileDown),
              label: Text(l.exportStart),
            ),
            if (_busy) ...[
              const SizedBox(height: 16),
              Text(l.exportProgress(_index, _count)),
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
            ],
            const SizedBox(height: 16),
            // The note being exported, drawn full size and shown scaled down.
            if (note != null)
              Expanded(
                child: SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  child: FittedBox(
                    fit: BoxFit.fitWidth,
                    child: NoteExportView(key: _view, note: note, boundaryKey: _boundary),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
