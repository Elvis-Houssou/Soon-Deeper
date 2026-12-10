import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/data/models.dart';
import 'package:soon_deeper/editor/note_document.dart';
import 'package:soon_deeper/ink/ink_canvas.dart';
import 'package:soon_deeper/ink/ink_controller.dart';
import 'package:soon_deeper/ink/ink_model.dart';
import 'package:soon_deeper/ink/ink_painter.dart';
import 'package:soon_deeper/note/note_screen.dart';
import 'package:super_editor/super_editor.dart';

import '../helpers.dart';

void size(WidgetTester t, double w, double h) {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

InkController inkOf(WidgetTester t) => t.widget<InkCanvas>(find.byType(InkCanvas)).controller;
String noteIdOf(WidgetTester t) => t.widget<NoteScreen>(find.byType(NoteScreen)).noteId;
Rect bodyRect(WidgetTester t) => t.getRect(find.byType(InkCanvas));

Future<NoteDetail> saved(WidgetTester t, Widget app, String id) async =>
    (await t.runAsync(() => containerOf(app).read(noteRepositoryProvider).getNote(id)))!;

Future<Widget> newNote(WidgetTester t, {double w = 1280, double h = 900}) async {
  size(t, w, h);
  final app = testApp(locale: const Locale('fr'));
  await t.pumpWidget(app);
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('newNote')));
  await t.pumpAndSettle();
  return app;
}

Future<void> stylusMode(WidgetTester t) async {
  await t.tap(find.byKey(const Key('mode-stylus')));
  await t.pumpAndSettle();
}

var _pointer = 100;

/// Draws a stroke from [a] to [b] in [steps] moves, with raw pointer events.
Future<void> draw(
  WidgetTester t,
  Offset a,
  Offset b, {
  int steps = 10,
  PointerDeviceKind kind = PointerDeviceKind.touch,
  bool lift = true,
  List<double>? pressures,
}) async {
  final id = _pointer++;
  final min = pressures == null ? 1.0 : 0.0;
  double pr(int i) => pressures == null ? 1.0 : pressures[(i * (pressures.length - 1) / steps).round()];
  t.binding.handlePointerEvent(
    PointerDownEvent(position: a, kind: kind, pointer: id, pressure: pr(0), pressureMin: min, pressureMax: 1),
  );
  var last = a;
  for (var i = 1; i <= steps; i++) {
    final p = Offset.lerp(a, b, i / steps)!;
    t.binding.handlePointerEvent(
      PointerMoveEvent(
        position: p,
        delta: p - last,
        kind: kind,
        pointer: id,
        pressure: pr(i),
        pressureMin: min,
        pressureMax: 1,
      ),
    );
    last = p;
  }
  if (lift) t.binding.handlePointerEvent(PointerUpEvent(position: b, kind: kind, pointer: id));
  await t.pump();
}

Future<String> seedInk(Widget app, InkLayer layer) async {
  final repo = containerOf(app).read(noteRepositoryProvider);
  final id = await repo.createNote();
  await repo.saveContent(id, title: 'Dessin', plainText: '', inkJson: inkToJson(layer));
  return id;
}

InkStroke stroke(int i, List<Offset> pts) => InkStroke(
  id: 'seed$i',
  tool: InkTool.pen,
  color: const Color(0xFF0B1530),
  width: 2,
  opacity: 1,
  points: [for (final p in pts) InkPoint(p.dx, p.dy)],
);

void main() {
  testWidgets('mode Stylet : un glisser au doigt trace un trait enregistré', (t) async {
    final app = await newNote(t);
    await stylusMode(t);
    final r = bodyRect(t);
    await draw(t, r.topLeft + const Offset(200, 150), r.topLeft + const Offset(400, 200));
    expect(inkOf(t).layer.strokes, hasLength(1));
    await t.pump(const Duration(milliseconds: 700));
    final id = noteIdOf(t);
    // Reopening a saved drawing is covered by the tests that open seeded ink.
    expect(inkFromJson((await saved(t, app, id)).inkJson).strokes, hasLength(1));
    await unmountApp(t);
  });

  testWidgets('mode Texte : le glisser ne dessine pas', (t) async {
    await newNote(t);
    final r = bodyRect(t);
    await draw(t, r.topLeft + const Offset(200, 150), r.topLeft + const Offset(400, 200));
    expect(inkOf(t).layer.strokes, isEmpty);
    await t.pump(const Duration(seconds: 1)); // the editor's own drag timers
    await unmountApp(t);
  });

  testWidgets('stylet vu : le doigt fait défiler au lieu de dessiner', (t) async {
    await newNote(t);
    await stylusMode(t);
    final r = bodyRect(t);
    await draw(
      t,
      r.topLeft + const Offset(200, 150),
      r.topLeft + const Offset(400, 200),
      kind: PointerDeviceKind.stylus,
    );
    await draw(t, r.topLeft + const Offset(200, 300), r.topLeft + const Offset(400, 350));
    expect(inkOf(t).layer.strokes, hasLength(1));
    await unmountApp(t);
  });

  testWidgets('pression du stylet enregistrée', (t) async {
    await newNote(t);
    await stylusMode(t);
    final r = bodyRect(t);
    await draw(
      t,
      r.topLeft + const Offset(200, 150),
      r.topLeft + const Offset(400, 200),
      kind: PointerDeviceKind.stylus,
      pressures: [0.2, 0.9],
    );
    final s = inkOf(t).layer.strokes.single;
    expect(s.realPressure, isTrue);
    expect(s.points.first.p, closeTo(0.2, 0.01));
    expect(s.points.last.p, closeTo(0.9, 0.01));
    await unmountApp(t);
  });

  testWidgets('bout gomme du stylet efface', (t) async {
    await newNote(t);
    await stylusMode(t);
    final r = bodyRect(t);
    await draw(t, r.topLeft + const Offset(200, 150), r.topLeft + const Offset(400, 150));
    await draw(
      t,
      r.topLeft + const Offset(300, 100),
      r.topLeft + const Offset(300, 200),
      kind: PointerDeviceKind.invertedStylus,
    );
    expect(inkOf(t).layer.strokes, isEmpty);
    await unmountApp(t);
  });

  testWidgets('trait en cours conservé si l’on quitte la note', (t) async {
    final app = await newNote(t);
    await stylusMode(t);
    final id = noteIdOf(t);
    final r = bodyRect(t);
    await draw(t, r.topLeft + const Offset(200, 150), r.topLeft + const Offset(300, 180), steps: 5, lift: false);
    await unmountApp(t);
    expect(inkFromJson((await saved(t, app, id)).inkJson).strokes, hasLength(1));
  });

  testWidgets('note seulement dessinée : pas jetée', (t) async {
    final app = await newNote(t);
    await stylusMode(t);
    final id = noteIdOf(t);
    final r = bodyRect(t);
    await draw(t, r.topLeft + const Offset(200, 150), r.topLeft + const Offset(400, 200));
    await goTo(t, '/');
    await t.pump(const Duration(milliseconds: 100));
    final n = await t.runAsync(
      () => containerOf(app).read(noteRepositoryProvider).watchNotes(const NoteFilter()).first,
    );
    expect(n!.map((e) => e.id), contains(id));
    await unmountApp(t);
  });

  testWidgets('annuler suit le mode', (t) async {
    await newNote(t);
    await typeInBody(t, 'abc');
    await stylusMode(t);
    final r = bodyRect(t);
    await draw(t, r.topLeft + const Offset(200, 250), r.topLeft + const Offset(400, 300));
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await t.pumpAndSettle();
    final ed = t.widget<SuperEditor>(find.byKey(const Key('noteBody'))).editor;
    expect(inkOf(t).layer.strokes, isEmpty);
    expect(plainTextOf(ed.context.document), 'abc');
    await t.tap(find.byKey(const Key('mode-text')));
    await t.pumpAndSettle();
    inkOf(t).redo();
    await t.pump();
    ed.undo();
    await t.pumpAndSettle();
    expect(plainTextOf(ed.context.document), isNot('abc'));
    expect(inkOf(t).layer.strokes, hasLength(1));
    await unmountApp(t);
  });

  testWidgets('les traits terminés ne sont pas recalculés', (t) async {
    size(t, 1280, 900);
    final app = testApp(locale: const Locale('fr'));
    final id = await seedInk(
      app,
      InkLayer(
        frameWidth: 1000,
        strokes: [
          for (var i = 0; i < 500; i++) stroke(i, [Offset(10.0 + i, 10), Offset(10.0 + i, 40)]),
        ],
      ),
    );
    await t.pumpWidget(app);
    await t.pumpAndSettle();
    await openNote(t, id);
    await stylusMode(t);
    InkPainter.debugTessellations = 0;
    final r = bodyRect(t);
    await draw(t, r.topLeft + const Offset(200, 300), r.topLeft + const Offset(400, 350), steps: 20);
    await t.pumpAndSettle();
    expect(InkPainter.debugTessellations, lessThanOrEqualTo(21));
    await unmountApp(t);
  });

  testWidgets('dessin d’un grand écran sur téléphone : réduit, nouveau trait sous le doigt', (t) async {
    size(t, 375, 800);
    final app = testApp(locale: const Locale('fr'));
    final id = await seedInk(
      app,
      InkLayer(
        frameWidth: 1000,
        strokes: [
          stroke(0, [const Offset(20, 20), const Offset(950, 60)]),
        ],
      ),
    );
    await t.pumpWidget(app);
    await t.pumpAndSettle();
    await openNote(t, id);
    final r = bodyRect(t);
    final scale = inkScale(inkOf(t).layer, r.width);
    expect(inkOf(t).layer.bounds.right * scale, lessThanOrEqualTo(r.width));
    await stylusMode(t);
    final r2 = bodyRect(t);
    await draw(t, r2.topLeft + const Offset(200, 200), r2.topLeft + const Offset(220, 260));
    final p = inkOf(t).layer.strokes.last.points.first;
    expect(p.x, closeTo(200 / scale, 2 / scale));
    await unmountApp(t);
  });

  testWidgets('la page s’allonge sous le dessin', (t) async {
    await newNote(t);
    await stylusMode(t);
    final r = bodyRect(t);
    await draw(t, Offset(r.left + 200, r.bottom - 40), Offset(r.left + 300, r.bottom - 40));
    await t.pumpAndSettle();
    final pos = t.widget<SuperEditor>(find.byKey(const Key('noteBody'))).scrollController!.position;
    final strokeBottomInContent = inkOf(t).layer.bounds.bottom;
    expect(pos.maxScrollExtent + pos.viewportDimension, greaterThanOrEqualTo(strokeBottomInContent + 300));
    await unmountApp(t);
  });
}
