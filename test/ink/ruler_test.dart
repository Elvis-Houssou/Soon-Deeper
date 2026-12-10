import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/ink/ruler.dart';

void main() {
  const r = Ruler(center: Offset(300, 300));

  test('trait commencé près du bord : redressé sur le bord', () {
    final out = snapToRuler([const Offset(100, 275), const Offset(250, 268), const Offset(400, 262)], r);
    for (final p in out) {
      expect(p.dy, closeTo(272, 1e-6));
    }
  });

  test('trait commencé loin : inchangé', () {
    final raw = [const Offset(100, 100), const Offset(200, 120)];
    expect(snapToRuler(raw, r), raw);
  });

  test('règle tournée de 45°', () {
    const rr = Ruler(center: Offset(300, 300), angle: math.pi / 4);
    // A point on the edge 28 px from the centre line, then two loose points.
    final edge = const Offset(300, 300) + Offset.fromDirection(math.pi / 4 - math.pi / 2, 28);
    final out = snapToRuler([
      edge + const Offset(2, 1),
      edge + const Offset(80, 70),
      edge + const Offset(150, 160),
    ], rr);
    final dir = Offset.fromDirection(math.pi / 4);
    for (final p in out) {
      final v = p - out.first;
      expect(v.dx * dir.dy - v.dy * dir.dx, closeTo(0, 1e-6));
    }
  });
}
