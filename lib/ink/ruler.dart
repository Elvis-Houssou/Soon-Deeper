import 'dart:math' as math;
import 'dart:ui';

/// The on-page ruler: a 56 px wide bar strokes can be drawn along.
class Ruler {
  const Ruler({required this.center, this.angle = 0, this.length = 600});

  static const thickness = 56.0;

  final Offset center;

  /// Radians, 0 = horizontal.
  final double angle;
  final double length;

  Offset get direction => Offset(math.cos(angle), math.sin(angle));

  /// Unit normal pointing to the "top" edge.
  Offset get normal => Offset(math.sin(angle), -math.cos(angle));

  Ruler copyWith({Offset? center, double? angle}) =>
      Ruler(center: center ?? this.center, angle: angle ?? this.angle, length: length);
}

double _dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;

/// A stroke started within [tolerance] of a ruler edge becomes straight along it.
List<Offset> snapToRuler(List<Offset> raw, Ruler r, {double tolerance = 24}) {
  if (raw.isEmpty) return raw;
  final first = raw.first;
  if (_dot(first - r.center, r.direction).abs() > r.length / 2 + tolerance) return raw;
  for (final side in const [1.0, -1.0]) {
    final edge = r.center + r.normal * (side * Ruler.thickness / 2);
    if (_dot(first - edge, r.normal).abs() <= tolerance) {
      return [for (final p in raw) p - r.normal * _dot(p - edge, r.normal)];
    }
  }
  return raw;
}
