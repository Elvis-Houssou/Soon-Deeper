import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

enum PdfPaper {
  a4,
  letter;

  PdfPageFormat get format => (this == a4 ? PdfPageFormat.a4 : PdfPageFormat.letter).copyWith(
    marginLeft: 36,
    marginRight: 36,
    marginTop: 36,
    marginBottom: 36,
  );
}

/// One PNG per page, cut from [boundary] at [breaks]: never the whole note in
/// one image (a long note would exceed the GPU's texture size).
Future<List<Uint8List>> capturePages(
  RenderRepaintBoundary boundary,
  List<double> breaks, {
  double pixelRatio = 2,
}) async {
  // What RenderRepaintBoundary.toImage does, for one region.
  // ignore: invalid_use_of_protected_member
  final layer = boundary.layer! as OffsetLayer;
  final pages = <Uint8List>[];
  for (var i = 0; i < breaks.length; i++) {
    final bottom = i + 1 < breaks.length ? breaks[i + 1] : boundary.size.height;
    final image = await layer.toImage(
      Rect.fromLTWH(0, breaks[i], boundary.size.width, bottom - breaks[i]),
      pixelRatio: pixelRatio,
    );
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    pages.add(png!.buffer.asUint8List());
  }
  return pages;
}

/// Each page image on its own page, at the content width; each note starts a page.
Future<Uint8List> buildPdf(List<List<Uint8List>> notesPages, PdfPaper paper) async {
  final doc = pw.Document();
  final format = paper.format;
  for (final png in notesPages.expand((p) => p)) {
    doc.addPage(
      pw.Page(
        pageFormat: format,
        build: (_) => pw.Align(
          alignment: pw.Alignment.topCenter,
          child: pw.Image(pw.MemoryImage(png), width: format.availableWidth, fit: pw.BoxFit.fitWidth),
        ),
      ),
    );
  }
  return doc.save();
}
