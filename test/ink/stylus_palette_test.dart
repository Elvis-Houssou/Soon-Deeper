import 'package:flutter/gestures.dart';

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/ink/ink_canvas.dart';
import 'package:soon_deeper/ink/ink_controller.dart';
import 'package:soon_deeper/ink/ink_model.dart';

import '../helpers.dart';

InkController inkOf(WidgetTester t) => t.widget<InkCanvas>(find.byType(InkCanvas)).controller;
Rect bodyRect(WidgetTester t) => t.getRect(find.byType(InkCanvas));

var _id = 500;

Future<void> trace(WidgetTester t, List<Offset> pts) async {
  final id = _id++;
  t.binding.handlePointerEvent(PointerDownEvent(position: pts.first, pointer: id));
  for (var i = 1; i < pts.length; i++) {
    t.binding.handlePointerEvent(PointerMoveEvent(position: pts[i], delta: pts[i] - pts[i - 1], pointer: id));
  }
  t.binding.handlePointerEvent(PointerUpEvent(position: pts.last, pointer: id));
  await t.pumpAndSettle();
}

List<Offset> line(Offset a, Offset b, [int n = 12]) => [for (var i = 0; i <= n; i++) Offset.lerp(a, b, i / n)!];

Future<void> tapKey(WidgetTester t, String key) async {
  await t.ensureVisible(find.byKey(Key(key)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(Key(key)));
  await t.pumpAndSettle();
}

Future<void> openStylus(WidgetTester t) async {
  t.view.physicalSize = const Size(1600, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(testApp(locale: const Locale('fr')));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('newNote')));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('mode-stylus')));
  await t.pumpAndSettle();
}

Future<void> setSlider(WidgetTester t, String key, double fraction) async {
  await t.ensureVisible(find.byKey(Key(key)));
  await t.pumpAndSettle();
  final r = t.getRect(find.byKey(Key(key)));
  // Material sliders keep 24 px of padding on each side.
  await t.tapAt(Offset(r.left + 24 + (r.width - 48) * fraction, r.center.dy));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('règle éteinte puis rallumée : revient au centre', (t) async {
    await openStylus(t);
    await tapKey(t, 'tool-ruler');
    final start = t.widget<InkCanvas>(find.byType(InkCanvas)).ruler!.center;
    final c = bodyRect(t).topLeft + start;
    await trace(t, line(c, c + const Offset(0, 150), 6));
    expect(t.widget<InkCanvas>(find.byType(InkCanvas)).ruler!.center, isNot(start));
    await tapKey(t, 'tool-ruler');
    await tapKey(t, 'tool-ruler');
    expect(t.widget<InkCanvas>(find.byType(InkCanvas)).ruler!.center, start);
    await unmountApp(t);
  });

  testWidgets('stylet vu : le doigt déplace encore la règle', (t) async {
    await openStylus(t);
    await tapKey(t, 'tool-ruler');
    final r = bodyRect(t);
    final c = r.topLeft + t.widget<InkCanvas>(find.byType(InkCanvas)).ruler!.center;
    t.binding.handlePointerEvent(
      PointerDownEvent(position: r.center + const Offset(0, 200), pointer: 90, kind: PointerDeviceKind.stylus),
    );
    t.binding.handlePointerEvent(
      PointerUpEvent(position: r.center + const Offset(0, 200), pointer: 90, kind: PointerDeviceKind.stylus),
    );
    await t.pump();
    await trace(t, line(c, c + const Offset(0, 120), 6));
    final moved = t.widget<InkCanvas>(find.byType(InkCanvas)).ruler!.center;
    expect(moved.dy, closeTo(c.dy - r.top + 120, 1));
    await unmountApp(t);
  });

  testWidgets('règle sur téléphone : poignée de rotation visible', (t) async {
    await openStylus(t);
    t.view.physicalSize = const Size(411, 900);
    await t.pumpAndSettle();
    // On a phone the tools live in the bottom sheet: open it.
    await t.tap(find.byKey(const Key('mode-stylus')));
    await t.pumpAndSettle();
    await tapKey(t, 'tool-ruler');
    final r = t.widget<InkCanvas>(find.byType(InkCanvas)).ruler!;
    final handle = r.center + r.direction * (r.length / 2 + 22);
    expect(handle.dx + 14, lessThanOrEqualTo(bodyRect(t).width));
    expect(r.center.dx - r.length / 2, greaterThanOrEqualTo(0));
    await unmountApp(t);
  });

  testWidgets('changer de mode ne déplace pas la page sous le dessin', (t) async {
    await openStylus(t);
    final stylusTop = bodyRect(t).top;
    await t.tap(find.byKey(const Key('mode-text')));
    await t.pumpAndSettle();
    expect(bodyRect(t).top, stylusTop);
    await unmountApp(t);
  });

  testWidgets('outils dans l’ordre de la maquette', (t) async {
    await openStylus(t);
    // The ruler lives in its own « Règle et favoris » section.
    expect(find.byKey(const Key('tool-ruler')), findsOneWidget);
    final keys = ['fountain', 'pen', 'pencil', 'brush', 'highlighter', 'eraser', 'lasso', 'shape'];
    final xs = [for (final k in keys) t.getCenter(find.byKey(Key('tool-$k'))).dx];
    for (var i = 1; i < xs.length; i++) {
      expect(xs[i], greaterThan(xs[i - 1]));
    }
    expect(find.textContaining('Écrit', skipOffstage: false), findsNothing);
    await unmountApp(t);
  });

  testWidgets('épaisseur, opacité, couleur s’appliquent au trait suivant', (t) async {
    await openStylus(t);
    await tapKey(t, 'tool-brush');
    await tapKey(t, 'inkColor-A99BE6');
    await setSlider(t, 'inkWidth', (20 - 1) / 39);
    await setSlider(t, 'inkOpacity', (50 - 10) / 90);
    final r = bodyRect(t);
    await trace(t, line(r.topLeft + const Offset(200, 200), r.topLeft + const Offset(400, 260)));
    final s = inkOf(t).layer.strokes.single;
    expect(s.tool, InkTool.brush);
    expect(s.color, const Color(0xFFA99BE6));
    expect(s.width, closeTo(20, 1));
    expect(s.opacity, closeTo(0.5, 0.02));
    await unmountApp(t);
  });

  testWidgets('↶ ↷ de la palette agissent sur l’encre', (t) async {
    await openStylus(t);
    final r = bodyRect(t);
    await trace(t, line(r.topLeft + const Offset(200, 200), r.topLeft + const Offset(400, 260)));
    await tapKey(t, 'inkUndo');
    expect(inkOf(t).layer.strokes, isEmpty);
    await tapKey(t, 'inkRedo');
    expect(inkOf(t).layer.strokes, hasLength(1));
    await unmountApp(t);
  });

  testWidgets('formes : un carré tracé devient un rectangle', (t) async {
    await openStylus(t);
    await tapKey(t, 'tool-shape');
    final o = bodyRect(t).topLeft + const Offset(200, 150);
    final rnd = math.Random(3);
    Offset j(Offset p) => p + Offset(rnd.nextDouble() * 4 - 2, rnd.nextDouble() * 4 - 2);
    final pts = [
      ...line(o, o + const Offset(150, 0)),
      ...line(o + const Offset(150, 0), o + const Offset(150, 150)),
      ...line(o + const Offset(150, 150), o + const Offset(0, 150)),
      ...line(o + const Offset(0, 150), o),
    ].map(j).toList();
    await trace(t, pts);
    expect(inkOf(t).layer.strokes.single.shape, ShapeKind.rectangle);
    await unmountApp(t);
  });

  testWidgets('lasso : recolorer puis supprimer', (t) async {
    await openStylus(t);
    final r = bodyRect(t);
    await trace(t, line(r.topLeft + const Offset(100, 100), r.topLeft + const Offset(200, 100)));
    await trace(t, line(r.topLeft + const Offset(100, 400), r.topLeft + const Offset(200, 400)));
    await tapKey(t, 'tool-lasso');
    final o = r.topLeft;
    await trace(t, [
      o + const Offset(80, 80),
      o + const Offset(240, 80),
      o + const Offset(240, 130),
      o + const Offset(80, 130),
      o + const Offset(80, 80),
    ]);
    await tapKey(t, 'lassoColor-FF8A6B');
    final strokes = inkOf(t).layer.strokes;
    expect(strokes.first.color, const Color(0xFFFF8A6B));
    expect(strokes.last.color, isNot(const Color(0xFFFF8A6B)));
    await tapKey(t, 'lassoDelete');
    expect(inkOf(t).layer.strokes, hasLength(1));
    await unmountApp(t);
  });

  testWidgets('règle : un trait près du bord est redressé', (t) async {
    await openStylus(t);
    await tapKey(t, 'tool-ruler');
    final canvas = t.widget<InkCanvas>(find.byType(InkCanvas));
    final ruler = canvas.ruler!;
    final r = bodyRect(t);
    final edge = r.topLeft + ruler.center + ruler.normal * 28;
    await trace(t, [edge + const Offset(-200, -10), edge + const Offset(-100, -16), edge + const Offset(0, -20)]);
    final pts = inkOf(t).layer.strokes.single.points;
    final y0 = pts.first.y;
    for (final p in pts) {
      expect(p.y, closeTo(y0, 0.2));
    }
    await unmountApp(t);
  });

  testWidgets('favori : épingler puis appliquer', (t) async {
    await openStylus(t);
    await tapKey(t, 'tool-brush');
    await tapKey(t, 'inkColor-A99BE6');
    await tapKey(t, 'pinTool');
    await tapKey(t, 'tool-pen');
    await tapKey(t, 'fav-0');
    final pen = t.widget<InkCanvas>(find.byType(InkCanvas)).pen;
    expect(pen.tool, InkTool.brush);
    expect(pen.color, const Color(0xFFA99BE6));
    await unmountApp(t);
  });
}
