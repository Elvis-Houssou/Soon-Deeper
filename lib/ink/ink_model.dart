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

enum PageItemKind { image, sticker, verse, emoji }

enum ImageFilterKind { none, warm, cool, mono, sepia, fade }

/// A photo, sticker or free verse of the free layer, in page coordinates like strokes.
class PageItem {
  const PageItem({
    required this.id,
    required this.kind,
    required this.ref,
    required this.rect,
    this.rotation = 0,
    this.crop = const Rect.fromLTWH(0, 0, 1, 1),
    this.filter = ImageFilterKind.none,
    this.text,
    this.styleId,
    this.baseWidth,
    this.behind = false,
  });

  final String id;
  final PageItemKind kind;

  /// Image file name in the image store, sticker id, the emoji itself, or a verse's reference label.
  final String ref;
  final Rect rect;

  /// Radians, around the center of [rect].
  final double rotation;

  /// Visible part of the image, normalized 0–1.
  final Rect crop;
  final ImageFilterKind filter;

  /// Free verse: its text, its style, and the width it is laid out at before being scaled into [rect].
  final String? text;
  final String? styleId;
  final double? baseWidth;

  /// Drawn under the text instead of over it.
  final bool behind;

  PageItem copyWith({
    Rect? rect,
    double? rotation,
    Rect? crop,
    ImageFilterKind? filter,
    String? ref,
    String? text,
    bool? behind,
  }) => PageItem(
    id: id,
    kind: kind,
    ref: ref ?? this.ref,
    rect: rect ?? this.rect,
    rotation: rotation ?? this.rotation,
    crop: crop ?? this.crop,
    filter: filter ?? this.filter,
    text: text ?? this.text,
    styleId: styleId,
    baseWidth: baseWidth,
    behind: behind ?? this.behind,
  );
}

/// Image files a layer refers to.
Iterable<String> imageRefs(InkLayer layer) => layer.items.where((i) => i.kind == PageItemKind.image).map((i) => i.ref);

class InkLayer {
  const InkLayer({this.strokes = const [], this.items = const [], this.frameWidth});

  final List<InkStroke> strokes;
  final List<PageItem> items;

  /// Width of the note body (logical px) when the first stroke was drawn.
  final double? frameWidth;

  bool get isEmpty => strokes.isEmpty && items.isEmpty;

  /// Computed once per layer (layers are immutable).
  Rect get bounds => _bounds[this] ??= isEmpty
      ? Rect.zero
      : [...strokes.map((s) => s.bounds), ...items.map((i) => i.rect)].reduce((a, b) => a.expandToInclude(b));

  static final _bounds = Expando<Rect>();

  InkLayer withStrokes(List<InkStroke> s, {double? frameWidth}) =>
      InkLayer(strokes: s, items: items, frameWidth: this.frameWidth ?? frameWidth);

  InkLayer withItems(List<PageItem> i, {double? frameWidth}) =>
      InkLayer(strokes: strokes, items: i, frameWidth: this.frameWidth ?? frameWidth);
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
    if (layer.items.isNotEmpty)
      'items': [
        for (final i in layer.items)
          {
            'id': i.id,
            'k': i.kind.name,
            'r': i.ref,
            'x': _r(i.rect.left, 1),
            'y': _r(i.rect.top, 1),
            'w': _r(i.rect.width, 1),
            'h': _r(i.rect.height, 1),
            if (i.rotation != 0) 'rot': _r(i.rotation, 4),
            if (i.crop != const Rect.fromLTWH(0, 0, 1, 1))
              'crop': [_r(i.crop.left, 4), _r(i.crop.top, 4), _r(i.crop.right, 4), _r(i.crop.bottom, 4)],
            if (i.filter != ImageFilterKind.none) 'f': i.filter.name,
            'tx': ?i.text,
            'st': ?i.styleId,
            if (i.baseWidth != null) 'bw': _r(i.baseWidth!, 1),
            if (i.behind) 'bh': true,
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
    final j = jsonDecode(json) as Map<String, dynamic>;
    // An item kind this version does not know would be dropped on save: never overwrite it.
    final kinds = PageItemKind.values.asNameMap();
    return j['v'] == 1 && (j['items'] as List? ?? const []).every((i) => kinds.containsKey((i as Map)['k']));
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
    final items = <PageItem>[];
    for (final i in (j['items'] as List? ?? const [])) {
      // One damaged item is skipped, like a stroke.
      try {
        final m = i as Map<String, dynamic>;
        double d(String k) => (m[k] as num).toDouble();
        final crop = (m['crop'] as List?)?.cast<num>();
        items.add(
          PageItem(
            id: m['id'] as String,
            kind: PageItemKind.values.byName(m['k'] as String),
            ref: m['r'] as String,
            rect: Rect.fromLTWH(d('x'), d('y'), d('w'), d('h')),
            rotation: (m['rot'] as num?)?.toDouble() ?? 0,
            crop: crop == null
                ? const Rect.fromLTWH(0, 0, 1, 1)
                : Rect.fromLTRB(crop[0].toDouble(), crop[1].toDouble(), crop[2].toDouble(), crop[3].toDouble()),
            filter: m['f'] == null ? ImageFilterKind.none : ImageFilterKind.values.byName(m['f'] as String),
            text: m['tx'] as String?,
            styleId: m['st'] as String?,
            baseWidth: (m['bw'] as num?)?.toDouble(),
            behind: m['bh'] == true,
          ),
        );
      } catch (_) {}
    }
    return InkLayer(strokes: strokes, items: items, frameWidth: (j['fw'] as num?)?.toDouble());
  } catch (_) {
    return const InkLayer();
  }
}
