import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/data/models.dart';
import 'package:soon_deeper/ink/ink_canvas.dart';
import 'package:soon_deeper/ink/ink_controller.dart';
import 'package:soon_deeper/insert/insert_palette.dart';
import 'package:soon_deeper/note/note_screen.dart';
import 'package:super_editor/super_editor.dart';

import '../helpers.dart';

/// Writes a [w]×[h] PNG to a temp file (real IO: call inside runAsync).
Future<String> pngFile(int w, int h) async {
  final rec = ui.PictureRecorder();
  Canvas(rec).drawRect(Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), Paint()..color = const Color(0xFF2F7CF6));
  final img = await rec.endRecording().toImage(w, h);
  final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!;
  final f = File('${(await Directory.systemTemp.createTemp('sd_png')).path}/photo.png');
  await f.writeAsBytes(bytes.buffer.asUint8List());
  return f.path;
}

/// Lets real IO (file copies, image headers, database) finish, then pumps.
Future<void> settleIo(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await t.pump();
  }
  await t.pumpAndSettle();
}

/// A note app whose image picker returns [photo].
UncontrolledProviderScope appWithPhoto(String? photo) =>
    testApp(locale: const Locale('fr'), overrides: [pickImageProvider.overrideWithValue((_) async => photo)]);

Future<void> openInsert(WidgetTester t, Widget app, {double w = 1280, double h = 900}) async {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(app);
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('newNote')));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('mode-insert')));
  await t.pumpAndSettle();
}

Future<void> tapKey(WidgetTester t, String key) async {
  await t.ensureVisible(find.byKey(Key(key)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(Key(key)));
  await t.pumpAndSettle();
}

/// Taps [key] in the real zone, so the file IO it starts can finish.
Future<void> tapWithIo(WidgetTester t, String key) async {
  await t.ensureVisible(find.byKey(Key(key)));
  await t.pumpAndSettle();
  await t.runAsync(() async {
    await t.tap(find.byKey(Key(key)));
    for (var i = 0; i < 10; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  });
  await t.pumpAndSettle();
}

InkController inkOf(WidgetTester t) => t.widget<InkCanvas>(find.byType(InkCanvas)).controller;
String noteIdOf(WidgetTester t) => t.widget<NoteScreen>(find.byType(NoteScreen).last).noteId;
Editor editorOf(WidgetTester t) => t.widget<SuperEditor>(find.byKey(const Key('noteBody')).last).editor;

Future<NoteDetail> savedNote(WidgetTester t, Widget app, String id) async =>
    (await t.runAsync(() => containerOf(app).read(noteRepositoryProvider).getNote(id)))!;
