import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/app/providers.dart';
import 'package:soon_deeper/app/settings.dart';
import 'package:soon_deeper/data/database.dart';
import 'package:soon_deeper/data/image_store.dart';
import 'package:soon_deeper/data/models.dart';
import 'package:soon_deeper/export/note_export_view.dart';
import 'package:soon_deeper/export/page_breaks.dart';
import 'package:soon_deeper/export/pdf_builder.dart';
import 'package:soon_deeper/ink/ink_model.dart';
import 'package:soon_deeper/l10n/app_localizations.dart';

NoteDetail longNote({Paper paper = Paper.grid, String sticker = 'dove', String? missingImage}) {
  final nodes = <Map<String, Object>>[
    for (var i = 0; i < 60; i++) {'t': 'p', 'text': 'Paragraphe $i : que la grâce et la paix vous soient données.'},
  ];
  nodes.insert(30, {
    't': 'p',
    'text': 'Car Dieu a tant aimé le monde',
    'meta': {'blockType': 'verse'},
  });
  final layer = InkLayer(
    frameWidth: 680,
    items: [
      PageItem(id: 's', kind: PageItemKind.sticker, ref: sticker, rect: const Rect.fromLTWH(400, 40, 120, 120)),
      if (missingImage != null)
        PageItem(id: 'm', kind: PageItemKind.image, ref: missingImage, rect: const Rect.fromLTWH(20, 200, 30, 30)),
    ],
  );
  final now = DateTime(2026, 12, 10);
  return NoteDetail(
    id: 'n',
    title: 'Culte du dimanche',
    plainText: '',
    documentJson: jsonEncode({'v': 1, 'nodes': nodes}),
    inkJson: inkToJson(layer),
    paper: paper,
    trashed: false,
    themeIds: const [],
    speakerIds: const [],
    createdAt: now,
    updatedAt: now,
  );
}

/// Pumps [note] in an export view; returns its state and boundary.
Future<(NoteExportViewState, RenderRepaintBoundary)> pumpExport(WidgetTester t, NoteDetail note) async {
  final key = GlobalKey();
  final viewKey = GlobalKey<NoteExportViewState>();
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(AppDatabase.memory()),
        imageStoreProvider.overrideWithValue(ImageStore(Directory.systemTemp.createTempSync('sd_x'))),
        settingsProvider.overrideWith(() => SettingsNotifier(initial: const AppSettings())),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('fr'),
        home: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: NoteExportView(key: viewKey, note: note, boundaryKey: key),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return (viewKey.currentState!, key.currentContext!.findRenderObject()! as RenderRepaintBoundary);
}

double pageHeightFor(PdfPaper paper) => paper.format.availableHeight * exportWidth / paper.format.availableWidth;

Future<(Uint8List, List<double>, List<double>)> export(WidgetTester t, NoteDetail note, PdfPaper paper) async {
  final (view, boundary) = await pumpExport(t, note);
  final bottoms = view.blockBottoms();
  final breaks = pageBreaks(blockBottoms: bottoms, pageHeight: pageHeightFor(paper), total: boundary.size.height);
  final pdf = await t.runAsync(() async => buildPdf([await capturePages(boundary, breaks, pixelRatio: 1)], paper));
  return (pdf!, breaks, bottoms);
}

int pageCount(Uint8List pdf) => RegExp(r'/Type\s*/Page[^s]').allMatches(latin1.decode(pdf)).length;

void main() {
  testWidgets('note de trois écrans : trois pages A4', (t) async {
    final (pdf, breaks, bottoms) = await export(t, longNote(), PdfPaper.a4);
    expect(latin1.decode(pdf.sublist(0, 4)), '%PDF');
    expect(breaks.length, greaterThanOrEqualTo(2));
    expect(pageCount(pdf), breaks.length);
    final ph = pageHeightFor(PdfPaper.a4);
    for (var i = 1; i < breaks.length; i++) {
      // Every cut falls under a block, unless no block ends in the page's last two thirds.
      final fits = bottoms.any((b) => b > breaks[i - 1] + ph / 3 && b <= breaks[i - 1] + ph);
      expect(fits ? bottoms.contains(breaks[i]) : breaks[i] == breaks[i - 1] + ph, isTrue, reason: 'cut $i');
    }
  });

  testWidgets('Lettre plutôt que A4', (t) async {
    final (pdf, _, _) = await export(t, longNote(), PdfPaper.letter);
    expect(latin1.decode(pdf), matches(RegExp(r'/MediaBox\s*\[\s*0(\.0)? 0(\.0)? 612(\.0)? 792(\.0)?\s*\]')));
  });

  testWidgets('fond Abysse et image manquante', (t) async {
    final (pdf, _, _) = await export(t, longNote(paper: Paper.abyss, missingImage: 'absente.png'), PdfPaper.a4);
    expect(t.takeException(), isNull);
    expect(pageCount(pdf), greaterThanOrEqualTo(1));
  });
}
