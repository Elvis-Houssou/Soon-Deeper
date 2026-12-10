import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

/// Drawing tools of the stylus palette (the ruler is a toggle, not a tool).
enum InkTool { fountain, pen, pencil, brush, highlighter, shape, eraser, lasso }

/// Shapes the shape tool straightens a stroke into.
enum ShapeKind { line, rectangle, ellipse, triangle }

class InkPoint {
  const InkPoint(this.x, this.y, [this.p = 0.5]);

  final double x, y;

  /// Pressure, 0–1.
  final double p;

  Offset get offset => Offset(x, y);
}

/// One stroke of the free layer; immutable (undo keeps references to old ones).
class InkStroke {
  const InkStroke({
    required this.id,
    required this.tool,
    required this.color,
    required this.width,
    required this.opacity,
    required this.points,
    this.realPressure = false,
    this.shape,
  });

  final String id;
  final InkTool tool;
  final Color color;
  final double width;
  final double opacity;
  final List<InkPoint> points;

  /// True when the device gave pressure; otherwise it is simulated from speed.
  final bool realPressure;
  final ShapeKind? shape;

  InkStroke copyWith({Color? color, double? width, List<InkPoint>? points}) => InkStroke(
    id: id,
    tool: tool,
    color: color ?? this.color,
    width: width ?? this.width,
    opacity: opacity,
    points: points ?? this.points,
    realPressure: realPressure,
    shape: shape,
  );

  Rect get bounds => _bounds[this] ??= _computeBounds();
  static final _bounds = Expando<Rect>();

  Rect _computeBounds() {
    if (points.isEmpty) return Rect.zero;
    var l = points.first.x, t = points.first.y, r = l, b = t;
    for (final p in points) {
      l = math.min(l, p.x);
      t = math.min(t, p.y);
      r = math.max(r, p.x);
      b = math.max(b, p.y);
    }
    return Rect.fromLTRB(l, t, r, b).inflate(width / 2);
  }
}

class InkLayer {
  const InkLayer({this.strokes = const [], this.frameWidth});

  final List<InkStroke> strokes;

  /// Width of the note body (logical px) when the first stroke was drawn.
  final double? frameWidth;

  bool get isEmpty => strokes.isEmpty;

  /// Computed once per layer (layers are immutable).
  Rect get bounds => _bounds[this] ??= strokes.isEmpty
      ? Rect.zero
      : strokes.map((s) => s.bounds).reduce((a, b) => a.expandToInclude(b));

  static final _bounds = Expando<Rect>();

  InkLayer withStrokes(List<InkStroke> s, {double? frameWidth}) =>
      InkLayer(strokes: s, frameWidth: this.frameWidth ?? frameWidth);
}

/// Display scale: a drawing made on a wider screen shrinks to fit, never grows.
double inkScale(InkLayer layer, double viewWidth) {
  final fw = layer.frameWidth;
  return fw == null || fw <= 0 ? 1.0 : math.min(1.0, viewWidth / fw);
}

Offset toFrame(Offset view, double scale) => view / scale;

Offset fromFrame(Offset frame, double scale) => frame * scale;

double _r(double v, int digits) {
  final f = math.pow(10, digits);
  return (v * f).roundToDouble() / f;
}

/// Ink JSON v1, described in docs/formats/encre-v1.md. Null when empty.
String? inkToJson(InkLayer layer) {
  if (layer.isEmpty) return null;
  return jsonEncode({
    'v': 1,
    'fw': ?layer.frameWidth,
    'strokes': [
      for (final s in layer.strokes)
        {
          'id': s.id,
          't': s.tool.name,
          'c': s.color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase(),
          'w': s.width,
          'o': s.opacity,
          if (s.realPressure) 'rp': true,
          's': ?s.shape?.name,
          'pts': [
            for (final p in s.points) ...[_r(p.x, 1), _r(p.y, 1), _r(p.p, 2)],
          ],
        },
    ],
  });
}

/// Reads ink JSON; anything unreadable or of another version gives an empty layer.
/// False when stored ink exists but cannot be read (damaged, or written by a
/// newer version): the note must then never overwrite it.
bool inkReadable(String? json) {
  if (json == null || json.isEmpty) return true;
  try {
    return (jsonDecode(json) as Map<String, dynamic>)['v'] == 1;
  } catch (_) {
    return false;
  }
}

InkLayer inkFromJson(String? json) {
  if (json == null || json.isEmpty) return const InkLayer();
  try {
    final j = jsonDecode(json) as Map<String, dynamic>;
    if (j['v'] != 1) return const InkLayer();
    final strokes = <InkStroke>[];
    for (final s in (j['strokes'] as List? ?? const [])) {
      // One damaged stroke is skipped, not the whole drawing.
      try {
        final m = s as Map<String, dynamic>;
        final pts = (m['pts'] as List).cast<num>();
        strokes.add(
          InkStroke(
            id: m['id'] as String,
            tool: InkTool.values.byName(m['t'] as String),
            color: Color(int.parse(m['c'] as String, radix: 16)),
            width: (m['w'] as num).toDouble(),
            opacity: (m['o'] as num).toDouble(),
            realPressure: m['rp'] == true,
            shape: m['s'] == null ? null : ShapeKind.values.byName(m['s'] as String),
            points: [
              for (var i = 0; i + 2 < pts.length; i += 3)
                InkPoint(pts[i].toDouble(), pts[i + 1].toDouble(), pts[i + 2].toDouble()),
            ],
          ),
        );
      } catch (_) {}
    }
    return InkLayer(strokes: strokes, frameWidth: (j['fw'] as num?)?.toDouble());
  } catch (_) {
    return const InkLayer();
  }
}
