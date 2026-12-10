import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/ink/ink_model.dart';
import 'package:soon_deeper/ink/shape_recognizer.dart';

final _rnd = math.Random(42);
Offset _noise(Offset p) => p + Offset(_rnd.nextDouble() * 6 - 3, _rnd.nextDouble() * 6 - 3);

/// Points every ~4 px along the given corners.
List<Offset> path(List<Offset> corners) {
  final out = <Offset>[];
  for (var i = 0; i + 1 < corners.length; i++) {
    final a = corners[i], b = corners[i + 1];
    final n = ((b - a).distance / 4).ceil();
    for (var k = 0; k < n; k++) {
      out.add(_noise(Offset.lerp(a, b, k / n)!));
    }
  }
  out.add(_noise(corners.last));
  return out;
}

void main() {
  test('trait presque droit → ligne', () {
    final r = recognizeShape(path([Offset.zero, const Offset(200, 8)]))!;
    expect(r.kind, ShapeKind.line);
    expect(r.points, hasLength(2));
    expect((r.points.first - Offset.zero).distance, lessThan(6));
    expect((r.points.last - const Offset(200, 8)).distance, lessThan(6));
  });

  test('boucle carrée → rectangle', () {
    const c = [Offset(50, 50), Offset(200, 50), Offset(200, 200), Offset(50, 200), Offset(50, 50)];
    final r = recognizeShape(path(c))!;
    expect(r.kind, ShapeKind.rectangle);
    for (final corner in c.take(4)) {
      expect(r.points.map((p) => (p - corner).distance).reduce(math.min), lessThan(10));
    }
  });

  test('boucle ronde → ellipse', () {
    final circle = [
      for (var i = 0; i <= 90; i++) _noise(const Offset(200, 200) + Offset.fromDirection(i * math.pi / 45, 80)),
    ];
    final r = recognizeShape(circle)!;
    expect(r.kind, ShapeKind.ellipse);
    final cx = r.points.map((p) => p.dx).reduce((a, b) => a + b) / r.points.length;
    final cy = r.points.map((p) => p.dy).reduce((a, b) => a + b) / r.points.length;
    expect((Offset(cx, cy) - const Offset(200, 200)).distance, lessThan(6));
    final radius = r.points.map((p) => (p - Offset(cx, cy)).distance).reduce((a, b) => a + b) / r.points.length;
    expect(radius, closeTo(80, 8));
  });

  test('triangle', () {
    final r = recognizeShape(path(const [Offset(100, 50), Offset(200, 220), Offset(0, 220), Offset(100, 50)]))!;
    expect(r.kind, ShapeKind.triangle);
  });

  test('gribouillis → rien', () {
    final zig = [for (var i = 0; i <= 12; i++) Offset(i * 20.0, i.isEven ? 0 : 60)];
    expect(recognizeShape(path(zig)), isNull);
  });
}
