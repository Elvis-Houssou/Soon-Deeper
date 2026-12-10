import 'dart:math' as math;
import 'dart:ui';

import 'ink_model.dart';

double _distToLine(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final len = ab.distance;
  if (len == 0) return (p - a).distance;
  return ((p.dx - a.dx) * ab.dy - (p.dy - a.dy) * ab.dx).abs() / len;
}

/// Douglas-Peucker: indices of the kept points of [pts].
List<Offset> _simplify(List<Offset> pts, double eps) {
  if (pts.length < 3) return pts;
  var maxD = 0.0, idx = 0;
  for (var i = 1; i < pts.length - 1; i++) {
    final d = _distToLine(pts[i], pts.first, pts.last);
    if (d > maxD) {
      maxD = d;
      idx = i;
    }
  }
  if (maxD <= eps) return [pts.first, pts.last];
  final left = _simplify(pts.sublist(0, idx + 1), eps);
  final right = _simplify(pts.sublist(idx), eps);
  return [...left.sublist(0, left.length - 1), ...right];
}

/// Corners of a closed stroke; nearly straight "corners" (> 160°) dropped.
List<Offset> _corners(List<Offset> raw, double eps) {
  var far = 0;
  for (var i = 1; i < raw.length; i++) {
    if ((raw[i] - raw.first).distance > (raw[far] - raw.first).distance) far = i;
  }
  final a = _simplify(raw.sublist(0, far + 1), eps);
  final b = _simplify([...raw.sublist(far), raw.first], eps);
  var v = [...a.sublist(0, a.length - 1), ...b.sublist(0, b.length - 1)];
  var changed = true;
  while (changed && v.length > 2) {
    changed = false;
    for (var i = 0; i < v.length; i++) {
      final p = v[(i - 1 + v.length) % v.length], c = v[i], n = v[(i + 1) % v.length];
      final a1 = (p - c).direction, a2 = (n - c).direction;
      var ang = (a1 - a2).abs();
      if (ang > math.pi) ang = 2 * math.pi - ang;
      if (ang > 160 * math.pi / 180 || (c - p).distance < eps) {
        v = [...v]..removeAt(i);
        changed = true;
        break;
      }
    }
  }
  return v;
}

bool _axisAligned(List<Offset> poly) {
  for (var i = 0; i < poly.length; i++) {
    final d = poly[(i + 1) % poly.length] - poly[i];
    final a = math.atan2(d.dy.abs(), d.dx.abs()); // 0..π/2
    final off = math.min(a, math.pi / 2 - a);
    if (off > 10 * math.pi / 180) return false;
  }
  return true;
}

/// Straightens a hand-drawn stroke into a line, rectangle, ellipse or triangle;
/// null when it looks like none of them (the stroke is then kept as drawn).
({ShapeKind kind, List<Offset> points})? recognizeShape(List<Offset> raw) {
  if (raw.length < 2) return null;
  var l = raw.first.dx, t = raw.first.dy, r = l, b = t;
  for (final p in raw) {
    l = math.min(l, p.dx);
    t = math.min(t, p.dy);
    r = math.max(r, p.dx);
    b = math.max(b, p.dy);
  }
  final box = Rect.fromLTRB(l, t, r, b);
  final d = math.sqrt(box.width * box.width + box.height * box.height);
  if (d < 8) return null;
  final closed = (raw.last - raw.first).distance < 0.2 * d;
  if (!closed) {
    final len = (raw.last - raw.first).distance;
    final dev = raw.map((p) => _distToLine(p, raw.first, raw.last)).reduce(math.max);
    return dev < 0.08 * len ? (kind: ShapeKind.line, points: [raw.first, raw.last]) : null;
  }
  final v = _corners(raw, 0.06 * d);
  if (v.length == 3) return (kind: ShapeKind.triangle, points: [...v, v.first]);
  if (v.length == 4) {
    final pts = _axisAligned(v) ? [box.topLeft, box.topRight, box.bottomRight, box.bottomLeft] : v;
    return (kind: ShapeKind.rectangle, points: [...pts, pts.first]);
  }
  final cx = raw.map((p) => p.dx).reduce((a, b) => a + b) / raw.length;
  final cy = raw.map((p) => p.dy).reduce((a, b) => a + b) / raw.length;
  final dists = raw.map((p) => (p - Offset(cx, cy)).distance).toList();
  final mean = dists.reduce((a, b) => a + b) / dists.length;
  final sd = math.sqrt(dists.map((x) => (x - mean) * (x - mean)).reduce((a, b) => a + b) / dists.length);
  if (mean == 0 || sd / mean >= 0.25) return null;
  final c = box.center;
  return (
    kind: ShapeKind.ellipse,
    points: [
      for (var i = 0; i < 48; i++)
        c + Offset(math.cos(i * 2 * math.pi / 48) * box.width / 2, math.sin(i * 2 * math.pi / 48) * box.height / 2),
    ],
  );
}
