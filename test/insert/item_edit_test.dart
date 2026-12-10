import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/ink/ink_model.dart';
import 'package:super_editor/super_editor.dart';

import '../helpers.dart';
import 'insert_test_helpers.dart';

/// Opens a new note in Insérer mode with a 200×100 photo placed and selected.
Future<(Widget, PageItem)> withPhoto(WidgetTester t) async {
  final photo = (await t.runAsync(() => pngFile(200, 100)))!;
  final app = appWithPhoto(photo);
  await openInsert(t, app);
  await tapWithIo(t, 'insert-photo');
  final item = inkOf(t).layer.items.single;
  await t.tap(find.byKey(Key('item-${item.id}')));
  await t.pumpAndSettle();
  return (app, item);
}

PageItem current(WidgetTester t) => inkOf(t).layer.items.single;

Future<void> undoKey(WidgetTester t) async {
  await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await t.sendKeyEvent(LogicalKeyboardKey.keyZ);
  await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('déplacer puis annuler', (t) async {
    final (_, item) = await withPhoto(t);
    await t.dragFrom(t.getCenter(find.byKey(Key('item-${item.id}'))), const Offset(50, 40));
    await t.pumpAndSettle();
    expect(current(t).rect.topLeft, item.rect.topLeft + const Offset(50, 40));
    await undoKey(t);
    expect(current(t).rect.topLeft, item.rect.topLeft);
    await unmountApp(t);
  });

  testWidgets('redimensionner garde les proportions', (t) async {
    final (_, item) = await withPhoto(t);
    expect(item.rect.size, const Size(200, 100));
    await t.dragFrom(t.getCenter(find.byKey(const Key('itemResize'))), const Offset(100, 0));
    await t.pumpAndSettle();
    expect(current(t).rect.width, closeTo(300, 1));
    expect(current(t).rect.height, closeTo(150, 1));
    await unmountApp(t);
  });

  testWidgets('pivoter', (t) async {
    final (_, item) = await withPhoto(t);
    final c = t.getCenter(find.byKey(Key('item-${item.id}')));
    final h = t.getCenter(find.byKey(const Key('itemRotate')));
    final r = (h - c).distance;
    final g = await t.startGesture(h);
    for (var i = 1; i <= 8; i++) {
      final a = -math.pi / 2 + (math.pi / 2) * i / 8;
      await g.moveTo(c + Offset(math.cos(a), math.sin(a)) * r);
    }
    await g.up();
    await t.pumpAndSettle();
    expect(current(t).rotation, closeTo(math.pi / 2, 0.05));
    await unmountApp(t);
  });

  testWidgets('recadrer et filtrer, enregistré', (t) async {
    final (app, _) = await withPhoto(t);
    final id = noteIdOf(t);
    await tapKey(t, 'itemCrop');
    final box = t.getRect(find.byKey(const Key('cropArea')));
    await t.dragFrom(t.getCenter(find.byKey(const Key('cropTL'))), Offset(box.width / 2, box.height / 2));
    await t.pumpAndSettle();
    await tapKey(t, 'cropOk');
    expect(current(t).crop.left, closeTo(0.5, 0.03));
    expect(current(t).crop.top, closeTo(0.5, 0.03));
    await tapKey(t, 'filter-mono');
    expect(current(t).filter, ImageFilterKind.mono);
    await t.pump(const Duration(milliseconds: 700));
    await settleIo(t);
    final saved = inkFromJson((await savedNote(t, app, id)).inkJson).items.single;
    expect(saved.crop.left, closeTo(0.5, 0.03));
    expect(saved.filter, ImageFilterKind.mono);
    await unmountApp(t);
  });

  testWidgets('supprimer', (t) async {
    await withPhoto(t);
    await tapKey(t, 'itemDelete');
    expect(inkOf(t).layer.items, isEmpty);
    await undoKey(t);
    expect(inkOf(t).layer.items, hasLength(1));
    await unmountApp(t);
  });

  testWidgets('en mode Stylet, un objet ne capte rien et reçoit l’encre', (t) async {
    final (_, item) = await withPhoto(t);
    await t.tap(find.byKey(const Key('mode-stylus')));
    await t.pumpAndSettle();
    final r = t.getRect(find.byKey(Key('item-${item.id}')));
    await t.dragFrom(r.centerLeft + const Offset(20, 0), const Offset(120, 10));
    await t.pumpAndSettle();
    expect(inkOf(t).layer.strokes, hasLength(1));
    expect(current(t).rect, item.rect);
    await unmountApp(t);
  });

  testWidgets('en mode Insérer, glisser le fond fait défiler la note', (t) async {
    await openInsert(t, appWithPhoto(null));
    final ed = editorOf(t);
    ed.execute([
      for (var i = 0; i < 80; i++)
        InsertNodeAtEndOfDocumentRequest(ParagraphNode(id: 'p$i', text: AttributedText('Ligne $i'))),
    ]);
    await t.pumpAndSettle();
    final scroll = t.widget<SuperEditor>(find.byKey(const Key('noteBody')).last).scrollController!;
    expect(scroll.offset, 0);
    await t.dragFrom(const Offset(640, 700), const Offset(0, -300));
    await t.pumpAndSettle();
    expect(scroll.offset, greaterThan(100));
    await unmountApp(t);
  });

  testWidgets('redimensionner une photo garde le même décodage, sans clignoter', (t) async {
    final (_, item) = await withPhoto(t);
    Image img() =>
        t.widget<Image>(find.descendant(of: find.byKey(Key('item-${item.id}')), matching: find.byType(Image)));
    final before = (img().image as ResizeImage).width;
    expect(img().gaplessPlayback, isTrue);
    await t.dragFrom(t.getCenter(find.byKey(const Key('itemResize'))), const Offset(20, 0));
    await t.pumpAndSettle();
    expect(current(t).rect.width, greaterThan(item.rect.width + 10));
    expect((img().image as ResizeImage).width, before);
    await unmountApp(t);
  });
}
