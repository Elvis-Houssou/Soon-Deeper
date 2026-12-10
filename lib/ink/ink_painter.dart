import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:perfect_freehand/perfect_freehand.dart';

import 'ink_model.dart';
import 'ruler.dart';

StrokeOptions _options(InkTool tool, double width, bool simulate) => switch (tool) {
  InkTool.fountain => StrokeOptions(
    size: width,
    thinning: 0.6,
    smoothing: 0.5,
    streamline: 0.5,
    simulatePressure: simulate,
  ),
  InkTool.pen => StrokeOptions(size: width, thinning: 0.1, simulatePressure: simulate),
  InkTool.pencil => StrokeOptions(size: width, thinning: 0.3, streamline: 0.3, simulatePressure: simulate),
  InkTool.brush => StrokeOptions(
    size: width,
    thinning: 0.8,
    smoothing: 0.8,
    simulatePressure: simulate,
    start: StrokeEndOptions.start(taperEnabled: true),
    end: StrokeEndOptions.end(taperEnabled: true),
  ),
  InkTool.highlighter => StrokeOptions(
    size: width,
    thinning: 0,
    simulatePressure: false,
    start: StrokeEndOptions.start(cap: false),
    end: StrokeEndOptions.end(cap: false),
  ),
  _ => StrokeOptions(size: width, thinning: 0, simulatePressure: false),
};

/// Paints the finished strokes of a layer. Outlines are cached per stroke
/// (strokes are immutable) and the whole layer per layer instance, so a new
/// point or a scroll never recomputes old strokes.
class InkPainter extends CustomPainter {
  InkPainter({required this.layer, required this.scale, required this.scroll}) : super(repaint: scroll);

  final InkLayer layer;
  final double scale;
  final ScrollController scroll;

  /// Number of outline computations (getStroke calls), for performance tests.
  static int debugTessellations = 0;

  static final _paths = Expando<Path>();
  static final _pictures = Expando<ui.Picture>();

  static Path outline(
    InkTool tool,
    Color color,
    double width,
    List<InkPoint> pts, {
    bool realPressure = false,
    bool shape = false,
  }) {
    if (shape || tool == InkTool.shape) {
      final p = Path();
      if (pts.isEmpty) return p;
      p.moveTo(pts.first.x, pts.first.y);
      for (final q in pts.skip(1)) {
        p.lineTo(q.x, q.y);
      }
      return p;
    }
    debugTessellations++;
    final o = getStroke([
      for (final q in pts) PointVector(q.x, q.y, q.p),
    ], options: _options(tool, width, !realPressure)..isComplete = true);
    final p = Path();
    if (o.isEmpty) return p;
    p.addPolygon(o, true);
    return p;
  }

  static Paint paintFor(InkTool tool, Color color, double width, double opacity, {bool shape = false}) {
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..isAntiAlias = true;
    if (shape || tool == InkTool.shape) {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
    }
    return paint;
  }

  static void drawStroke(Canvas c, InkStroke s) {
    final path = _paths[s] ??= outline(
      s.tool,
      s.color,
      s.width,
      s.points,
      realPressure: s.realPressure,
      shape: s.shape != null,
    );
    c.drawPath(path, paintFor(s.tool, s.color, s.width, s.opacity, shape: s.shape != null));
  }

  static ui.Picture pictureOf(InkLayer layer) => _pictures[layer] ??= () {
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    for (final s in layer.strokes) {
      drawStroke(c, s);
    }
    return rec.endRecording();
  }();

  @override
  void paint(Canvas canvas, Size size) {
    if (layer.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(0, -(scroll.hasClients ? scroll.offset : 0.0));
    canvas.scale(scale);
    canvas.drawPicture(pictureOf(layer));
    canvas.restore();
  }

  @override
  bool shouldRepaint(InkPainter old) => old.layer != layer || old.scale != scale;
}

/// The stroke being drawn (view coordinates), the lasso, the selection box
/// and the ruler: everything that changes on each pointer move.
class LiveInkPainter extends CustomPainter {
  LiveInkPainter({
    required this.points,
    required this.tool,
    required this.color,
    required this.width,
    required this.opacity,
    required this.realPressure,
    required this.lasso,
    required this.selection,
    required this.ruler,
    required this.accent,
    required super.repaint,
  });

  final List<InkPoint> points;
  final InkTool? tool;
  final Color color;
  final double width;
  final double opacity;
  final bool realPressure;
  final List<Offset> lasso;
  final Rect? selection;
  final Ruler? ruler;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final t = tool;
    if (points.isNotEmpty && t != null && t != InkTool.eraser && t != InkTool.lasso) {
      canvas.drawPath(
        InkPainter.outline(t, color, width, points, realPressure: realPressure),
        InkPainter.paintFor(t, color, width, opacity),
      );
    }
    final dash = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    if (lasso.length > 1) canvas.drawPath(Path()..addPolygon(lasso, false), dash);
    if (selection != null) canvas.drawRRect(RRect.fromRectAndRadius(selection!, const Radius.circular(6)), dash);
    final r = ruler;
    if (r != null) {
      canvas.save();
      canvas.translate(r.center.dx, r.center.dy);
      canvas.rotate(r.angle);
      final rect = Rect.fromCenter(center: Offset.zero, width: r.length, height: Ruler.thickness);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        Paint()..color = const Color(0x55A0AEC0),
      );
      final tick = Paint()
        ..color = const Color(0xAA0B1530)
        ..strokeWidth = 1;
      for (var x = -r.length / 2; x <= r.length / 2; x += 10.0) {
        final long = ((x + r.length / 2) % 50.0).abs() < 0.5;
        canvas.drawLine(Offset(x, -Ruler.thickness / 2), Offset(x, -Ruler.thickness / 2 + (long ? 14 : 7)), tick);
      }
      canvas.drawCircle(Offset(r.length / 2 + 22, 0), 14, Paint()..color = accent);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(LiveInkPainter old) => true;
}
