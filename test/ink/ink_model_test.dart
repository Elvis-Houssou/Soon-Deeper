import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/ink/ink_model.dart';

void main() {
  test('objets de page : aller-retour JSON', () {
    const img = PageItem(
      id: 'i1',
      kind: PageItemKind.image,
      ref: 'a.jpg',
      rect: Rect.fromLTWH(10, 20, 300, 200),
      rotation: 0.3,
      crop: Rect.fromLTRB(0.1, 0.2, 0.9, 0.8),
      filter: ImageFilterKind.sepia,
    );
    const st = PageItem(id: 's1', kind: PageItemKind.sticker, ref: 'dove', rect: Rect.fromLTWH(5, 5, 96, 96));
    final back = inkFromJson(inkToJson(const InkLayer(items: [img, st], frameWidth: 800)));
    expect(back.isEmpty, isFalse);
    expect(back.strokes, isEmpty);
    final a = back.items.first, b = back.items.last;
    expect(
      (a.id, a.kind, a.ref, a.rect, a.rotation, a.crop, a.filter),
      ('i1', PageItemKind.image, 'a.jpg', img.rect, 0.3, img.crop, ImageFilterKind.sepia),
    );
    expect(
      (b.kind, b.ref, b.rect, b.rotation, b.crop, b.filter),
      (PageItemKind.sticker, 'dove', st.rect, 0.0, const Rect.fromLTWH(0, 0, 1, 1), ImageFilterKind.none),
    );
    expect(imageRefs(back), ['a.jpg']);
    expect(back.bounds, const Rect.fromLTWH(5, 5, 305, 215));
  });

  test('un objet abîmé est ignoré', () {
    const json =
        '{"v":1,"strokes":[],"items":[{"id":"a","k":"image","r":"x.jpg","x":0,"y":0,"w":10,"h":10},'
        '{"id":"b","k":"hologramme"}]}';
    expect(inkFromJson(json).items.map((i) => i.id), ['a']);
  });

  test('un trait abîmé est ignoré, les autres restent', () {
    const json =
        '{"v":1,"fw":800,"strokes":['
        '{"id":"a","t":"pen","c":"FF000000","w":2,"o":1,"pts":[0,0,0.5,10,10,0.5]},'
        '{"id":"b","t":"crayonMagique","c":"FF000000","w":2,"o":1,"pts":[0,0,0.5]},'
        '{"id":"c","t":"pen","c":"FF000000","w":2,"o":1,"pts":[5,5,0.5,9,9,0.5]}]}';
    expect(inkFromJson(json).strokes.map((s) => s.id), ['a', 'c']);
    expect(inkReadable(json), isTrue);
  });

  test('encre lisible ou non', () {
    expect(inkReadable(null), isTrue);
    expect(inkReadable(''), isTrue);
    expect(inkReadable('{"v":1,"strokes":[]}'), isTrue);
    expect(inkReadable('{"v":2,"strokes":[]}'), isFalse);
    expect(inkReadable('pas du json'), isFalse);
  });

  test('aller-retour JSON', () {
    const l = InkLayer(
      frameWidth: 900,
      strokes: [
        InkStroke(
          id: 'a',
          tool: InkTool.fountain,
          color: Color(0xFF0B1530),
          width: 3,
          opacity: 1,
          realPressure: true,
          points: [InkPoint(10.04, 20.06, 0.234), InkPoint(30, 40, 0.5), InkPoint(50.55, 60, 0.9)],
        ),
        InkStroke(
          id: 'b',
          tool: InkTool.shape,
          color: Color(0xFFFF8A6B),
          width: 2.5,
          opacity: 0.5,
          shape: ShapeKind.rectangle,
          points: [InkPoint(0, 0), InkPoint(100, 0), InkPoint(100, 100)],
        ),
      ],
    );
    final r = inkFromJson(inkToJson(l));
    expect(r.frameWidth, 900);
    expect(r.strokes, hasLength(2));
    for (var i = 0; i < 2; i++) {
      final a = l.strokes[i], b = r.strokes[i];
      expect(b.id, a.id);
      expect(b.tool, a.tool);
      expect(b.color, a.color);
      expect(b.width, a.width);
      expect(b.opacity, a.opacity);
      expect(b.shape, a.shape);
      expect(b.realPressure, a.realPressure);
      for (var j = 0; j < a.points.length; j++) {
        expect(b.points[j].x, closeTo(a.points[j].x, 0.1));
        expect(b.points[j].y, closeTo(a.points[j].y, 0.1));
        expect(b.points[j].p, closeTo(a.points[j].p, 0.01));
      }
    }
  });

  test('calque vide → null', () => expect(inkToJson(const InkLayer()), isNull));

  test('JSON abîmé ou futur → calque vide, sans erreur', () {
    expect(inkFromJson('{pas du json').isEmpty, isTrue);
    expect(inkFromJson('{"v":2,"strokes":[]}').isEmpty, isTrue);
    expect(inkFromJson(null).isEmpty, isTrue);
    final r = inkFromJson(
      '{"v":1,"fw":400,"strokes":[{"id":"x","t":"pen","c":"FF000000","w":2,"o":1,"zz":1,"pts":[1,2,0.5,3,4,0.5]}]}',
    );
    expect(r.strokes.single.points, hasLength(2));
  });

  test('échelle : grand écran vers téléphone', () {
    const l = InkLayer(frameWidth: 1000);
    expect(inkScale(l, 400), 0.4);
    expect(inkScale(l, 1200), 1.0);
    expect(inkScale(const InkLayer(), 400), 1.0);
    final back = fromFrame(toFrame(const Offset(100, 50), 0.4), 0.4);
    expect(back.dx, closeTo(100, 1e-9));
    expect(back.dy, closeTo(50, 1e-9));
  });
}
