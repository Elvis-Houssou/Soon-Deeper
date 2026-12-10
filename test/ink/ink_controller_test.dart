import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/ink/ink_controller.dart';
import 'package:soon_deeper/ink/ink_model.dart';

int _n = 0;
InkStroke line(List<Offset> pts, {double width = 2}) => InkStroke(
  id: 's${_n++}',
  tool: InkTool.pen,
  color: const Color(0xFF0B1530),
  width: width,
  opacity: 1,
  points: [for (final p in pts) InkPoint(p.dx, p.dy)],
);

void main() {
  test('objets : ajouter, déplacer, supprimer, annuler', () {
    final c = InkController();
    const it = PageItem(id: 'p', kind: PageItemKind.sticker, ref: 'dove', rect: Rect.fromLTWH(0, 0, 96, 96));
    c.addItem(it, viewWidth: 800);
    c.beginTransform();
    for (var i = 1; i <= 3; i++) {
      c.updateItem(it.copyWith(rect: it.rect.shift(Offset(10.0 * i, 0))));
    }
    c.endTransform();
    expect(c.layer.items.single.rect.left, 30);
    c.selectItem('p');
    expect(c.selectedItemId, 'p');
    c.removeItem('p');
    expect(c.layer.items, isEmpty);
    expect(c.selectedItemId, isNull);
    c.undo();
    expect(c.layer.items.single.rect.left, 30);
    c.undo();
    expect(c.layer.items.single.rect.left, 0);
    c.undo();
    expect(c.layer.isEmpty, isTrue);
    expect(c.canUndo, isFalse);
  });

  test('geste annulé : le calque revient tel quel, sans étape', () {
    final c = InkController();
    c.addStroke(line([const Offset(0, 0), const Offset(100, 0)]), viewWidth: 800);
    final before = c.layer;
    c.beginTransform();
    c.erase([const Offset(50, 0)], 5);
    expect(c.layer.strokes, isEmpty);
    c.cancelTransform();
    expect(c.layer, same(before));
    c.undo();
    expect(c.layer.strokes, isEmpty);
    expect(c.canUndo, isFalse);
  });

  test('ajouter puis annuler puis rétablir', () {
    final c = InkController();
    c.addStroke(line([Offset.zero, const Offset(10, 0)]), viewWidth: 400);
    c.addStroke(line([Offset.zero, const Offset(0, 10)]), viewWidth: 400);
    c.undo();
    expect(c.layer.strokes, hasLength(1));
    expect(c.canRedo, isTrue);
    c.redo();
    expect(c.layer.strokes, hasLength(2));
    c.undo();
    c.addStroke(line([Offset.zero, const Offset(5, 5)]), viewWidth: 400);
    expect(c.canRedo, isFalse);
  });

  test('la gomme retire les traits touchés, en une étape', () {
    final c = InkController();
    c.addStroke(line([Offset.zero, const Offset(100, 0)]), viewWidth: 400);
    c.addStroke(line([const Offset(0, 50), const Offset(100, 50)]), viewWidth: 400);
    final keep = line([const Offset(0, 200), const Offset(100, 200)]);
    c.addStroke(keep, viewWidth: 400);
    c.erase([const Offset(50, -10), const Offset(50, 60)], 8);
    expect(c.layer.strokes.map((s) => s.id), [keep.id]);
    c.undo();
    expect(c.layer.strokes, hasLength(3));
  });

  test('lasso : moitié des points dedans', () {
    final square = [Offset.zero, const Offset(100, 0), const Offset(100, 100), const Offset(0, 100)];
    final c = InkController();
    final half = line([const Offset(10, 10), const Offset(20, 20), const Offset(200, 200), const Offset(300, 300)]);
    final quarter = line([
      const Offset(10, 10),
      const Offset(200, 200),
      const Offset(300, 300),
      const Offset(400, 400),
    ]);
    c.addStroke(half, viewWidth: 400);
    c.addStroke(quarter, viewWidth: 400);
    c.selectLasso(square);
    expect(c.selection, {half.id});
  });

  test('déplacer, agrandir, recolorer, supprimer la sélection', () {
    final c = InkController();
    final s = line([const Offset(10, 10), const Offset(20, 10)], width: 2);
    c.addStroke(s, viewWidth: 400);
    c.selectLasso([Offset.zero, const Offset(50, 0), const Offset(50, 50), const Offset(0, 50)]);
    c.moveSelection(const Offset(10, 5));
    expect(c.layer.strokes.single.points.first.offset, const Offset(20, 15));
    c.undo();
    expect(c.layer.strokes.single.points.first.offset, const Offset(10, 10));
    c.scaleSelection(2, const Offset(10, 10));
    expect(c.layer.strokes.single.points.last.offset, const Offset(30, 10));
    expect(c.layer.strokes.single.width, 4);
    c.undo();
    c.recolorSelection(const Color(0xFFFF8A6B));
    expect(c.layer.strokes.single.color, const Color(0xFFFF8A6B));
    c.undo();
    c.beginTransform();
    for (var i = 0; i < 3; i++) {
      c.moveSelection(const Offset(1, 0));
    }
    c.endTransform();
    expect(c.layer.strokes.single.points.first.offset, const Offset(13, 10));
    c.undo();
    expect(c.layer.strokes.single.points.first.offset, const Offset(10, 10));
    c.deleteSelection();
    expect(c.layer.isEmpty, isTrue);
    c.undo();
    expect(c.layer.strokes, hasLength(1));
  });

  test('frameWidth fixée au premier trait', () {
    final c = InkController();
    c.addStroke(line([Offset.zero, const Offset(1, 1)]), viewWidth: 412);
    c.addStroke(line([Offset.zero, const Offset(2, 2)]), viewWidth: 900);
    expect(c.layer.frameWidth, 412);
  });
}
