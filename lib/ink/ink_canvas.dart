import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../app/theme.dart';
import 'ink_controller.dart';
import 'ink_model.dart';
import 'ink_painter.dart';
import 'ruler.dart';
import 'shape_recognizer.dart';

/// A tool with its settings.
class InkPen {
  const InkPen({required this.tool, required this.color, required this.width, required this.opacity});

  final InkTool tool;
  final Color color;
  final double width;
  final double opacity;

  InkPen copyWith({Color? color, double? width, double? opacity}) =>
      InkPen(tool: tool, color: color ?? this.color, width: width ?? this.width, opacity: opacity ?? this.opacity);

  Map<String, dynamic> toJson() => {'t': tool.name, 'c': color.toARGB32(), 'w': width, 'o': opacity};

  static InkPen? fromJson(Map<String, dynamic> j) {
    try {
      return InkPen(
        tool: InkTool.values.byName(j['t'] as String),
        color: Color(j['c'] as int),
        width: (j['w'] as num).toDouble(),
        opacity: (j['o'] as num).toDouble(),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is InkPen && other.tool == tool && other.color == color && other.width == width && other.opacity == opacity;

  @override
  int get hashCode => Object.hash(tool, color, width, opacity);
}

/// Default settings of each tool (plan 3, "Valeurs par défaut des outils").
const defaultPens = <InkTool, InkPen>{
  InkTool.fountain: InkPen(tool: InkTool.fountain, color: SdColors.abyss, width: 3, opacity: 1),
  InkTool.pen: InkPen(tool: InkTool.pen, color: SdColors.abyss, width: 2, opacity: 1),
  InkTool.pencil: InkPen(tool: InkTool.pencil, color: Color(0xFF4A5568), width: 2, opacity: 0.75),
  InkTool.brush: InkPen(tool: InkTool.brush, color: SdColors.teal, width: 10, opacity: 0.9),
  InkTool.highlighter: InkPen(tool: InkTool.highlighter, color: SdColors.saffron, width: 18, opacity: 0.35),
  InkTool.shape: InkPen(tool: InkTool.shape, color: SdColors.abyss, width: 2.5, opacity: 1),
  InkTool.eraser: InkPen(tool: InkTool.eraser, color: SdColors.abyss, width: 16, opacity: 1),
  InkTool.lasso: InkPen(tool: InkTool.lasso, color: SdColors.abyss, width: 2, opacity: 1),
};

enum _Gesture { none, draw, erase, lasso, move, scale, rulerMove, rulerRotate }

/// The free layer over the note body. Inactive (text mode): visible, catches
/// nothing. Active (stylus mode): stylus, mouse and finger draw; once a stylus
/// has been seen, fingers scroll (palm on the screen); two fingers scroll.
class InkCanvas extends StatefulWidget {
  const InkCanvas({
    super.key,
    required this.controller,
    required this.scroll,
    required this.pen,
    required this.active,
    this.ruler,
    this.onRulerChanged,
  });

  final InkController controller;
  final ScrollController scroll;
  final InkPen pen;
  final bool active;
  final Ruler? ruler;
  final ValueChanged<Ruler>? onRulerChanged;

  @override
  State<InkCanvas> createState() => InkCanvasState();
}

class InkCanvasState extends State<InkCanvas> {
  final _repaint = ValueNotifier(0);
  List<InkPoint> _live = [];
  List<Offset> _lasso = [];
  bool _realPressure = false;
  InkTool? _liveTool;
  int? _pointer;
  _Gesture _g = _Gesture.none;
  bool _stylusSeen = false;
  final _touches = <int, Offset>{};
  PointerDeviceKind? _kind;
  Ruler? _dragRuler; // several moves can arrive before the parent rebuilds
  Offset _last = Offset.zero;
  Offset _anchor = Offset.zero;
  double _width = 1;

  InkController get _c => widget.controller;
  double get _scale => inkScale(_c.layer, _width);
  double get _offset => widget.scroll.hasClients ? widget.scroll.offset : 0;

  Offset _toFrame(Offset view) => toFrame(Offset(view.dx, view.dy + _offset), _scale);
  Offset _toView(Offset frame) {
    final v = fromFrame(frame, _scale);
    return Offset(v.dx, v.dy - _offset);
  }

  Rect? get _selectionView {
    final b = _c.selectionBounds;
    return b == null ? null : Rect.fromPoints(_toView(b.topLeft), _toView(b.bottomRight));
  }

  @override
  void dispose() {
    commitLive();
    _repaint.dispose();
    super.dispose();
  }

  void _tick() => _repaint.value++;

  /// Ends the stroke being drawn as if the pen had been lifted (note closed, app paused).
  void commitLive() {
    if (_g == _Gesture.draw && _live.isNotEmpty) _finishStroke();
    if (_g == _Gesture.erase || _g == _Gesture.move || _g == _Gesture.scale) _c.endTransform();
    _reset();
  }

  void _reset() {
    _g = _Gesture.none;
    _pointer = null;
    _kind = null;
    _live = [];
    _lasso = [];
    _liveTool = null;
  }

  double _pressure(PointerEvent e) {
    // Fingers report a pressure range too, but it is not pen pressure.
    final pen = e.kind == PointerDeviceKind.stylus || e.kind == PointerDeviceKind.invertedStylus;
    if (pen && e.pressureMax > e.pressureMin) {
      _realPressure = true;
      return ((e.pressure - e.pressureMin) / (e.pressureMax - e.pressureMin)).clamp(0.0, 1.0);
    }
    _realPressure = false;
    return 0.5;
  }

  void _scrollBy(double dy) {
    final s = widget.scroll;
    if (!s.hasClients) return;
    s.jumpTo((s.offset - dy).clamp(0.0, s.position.maxScrollExtent));
  }

  _Gesture? _rulerHit(Offset p) {
    final r = widget.ruler;
    if (r == null) return null;
    final rel = p - r.center;
    final along = rel.dx * r.direction.dx + rel.dy * r.direction.dy;
    final across = rel.dx * r.normal.dx + rel.dy * r.normal.dy;
    if ((p - (r.center + r.direction * (r.length / 2 + 22))).distance < 22) return _Gesture.rulerRotate;
    if (along.abs() <= r.length / 2 && across.abs() < Ruler.thickness / 4) return _Gesture.rulerMove;
    return null;
  }

  /// A finger joined a one-finger gesture: it was the start of a two-finger scroll.
  void _cancelGesture() {
    switch (_g) {
      case _Gesture.erase || _Gesture.move || _Gesture.scale:
        _c.cancelTransform();
      default:
        break;
    }
    _reset();
    _tick();
  }

  void _down(PointerDownEvent e) {
    final p = e.localPosition;
    final pen = e.kind != PointerDeviceKind.touch;
    if (e.kind == PointerDeviceKind.stylus || e.kind == PointerDeviceKind.invertedStylus) _stylusSeen = true;
    if (!pen) {
      // Palm while the pen is down: ignored, it neither scrolls nor cancels.
      if (_pointer != null && _kind != PointerDeviceKind.touch) return;
      final ruler = _pointer == null && _touches.isEmpty ? _rulerHit(p) : null;
      if (ruler == null) {
        _touches[e.pointer] = p;
        if (_stylusSeen || _touches.length >= 2) {
          if (_pointer != null) {
            _touches[_pointer!] = _last;
            _cancelGesture();
          }
          return;
        }
      }
    }
    if (_pointer != null) return;
    _pointer = e.pointer;
    _kind = e.kind;
    _last = p;
    final ruler = _rulerHit(p);
    if (ruler != null) {
      _g = ruler;
      _dragRuler = widget.ruler;
      return;
    }
    final sel = _selectionView;
    if (sel != null) {
      if ((p - sel.bottomRight).distance < 24) {
        _g = _Gesture.scale;
        _anchor = _c.selectionBounds!.topLeft;
        _c.beginTransform();
        return;
      }
      if (sel.contains(p)) {
        _g = _Gesture.move;
        _c.beginTransform();
        return;
      }
      _c.clearSelection();
    }
    final tool = e.kind == PointerDeviceKind.invertedStylus ? InkTool.eraser : widget.pen.tool;
    switch (tool) {
      case InkTool.eraser:
        _g = _Gesture.erase;
        _c.beginTransform();
        _c.erase([_toFrame(p)], _eraserRadius);
      case InkTool.lasso:
        _g = _Gesture.lasso;
        _lasso = [p];
      default:
        _g = _Gesture.draw;
        _liveTool = tool;
        _live = [InkPoint(p.dx, p.dy, _pressure(e))];
    }
    _tick();
  }

  double get _eraserRadius =>
      (widget.pen.tool == InkTool.eraser ? widget.pen.width : defaultPens[InkTool.eraser]!.width) / 2 / _scale;

  void _move(PointerMoveEvent e) {
    final p = e.localPosition;
    if (_touches.containsKey(e.pointer) && e.pointer != _pointer) {
      // Touch scrolling, never while the pen is drawing.
      if (_pointer == null) _scrollBy(e.delta.dy / _touches.length);
      _touches[e.pointer] = p;
      return;
    }
    if (e.pointer != _pointer) return;
    switch (_g) {
      case _Gesture.draw:
        _live.add(InkPoint(p.dx, p.dy, _pressure(e)));
      case _Gesture.erase:
        _c.erase([_toFrame(_last), _toFrame(p)], _eraserRadius);
      case _Gesture.lasso:
        _lasso.add(p);
      case _Gesture.move:
        _c.moveSelection((p - _last) / _scale);
      case _Gesture.scale:
        final a = _toView(_anchor);
        final before = (_last - a).distance, after = (p - a).distance;
        if (before > 4) _c.scaleSelection(after / before, _anchor);
      case _Gesture.rulerMove:
        _dragRuler = _dragRuler!.copyWith(center: _dragRuler!.center + (p - _last));
        widget.onRulerChanged?.call(_dragRuler!);
      case _Gesture.rulerRotate:
        _dragRuler = _dragRuler!.copyWith(angle: (p - _dragRuler!.center).direction);
        widget.onRulerChanged?.call(_dragRuler!);
      default:
        break;
    }
    _last = p;
    _tick();
  }

  void _up(PointerEvent e) {
    _touches.remove(e.pointer);
    if (e.pointer != _pointer) return;
    switch (_g) {
      case _Gesture.draw:
        _finishStroke();
      case _Gesture.erase || _Gesture.move || _Gesture.scale:
        _c.endTransform();
      case _Gesture.lasso:
        _c.selectLasso([for (final p in _lasso) _toFrame(p)]);
      default:
        break;
    }
    _reset();
    _tick();
  }

  List<Offset> _snapped(List<Offset> pts) => widget.ruler == null ? pts : snapToRuler(pts, widget.ruler!);

  void _finishStroke() {
    final tool = _liveTool ?? widget.pen.tool;
    var view = _live.map((q) => q.offset).toList();
    if (view.length == 1) view = [view.first, view.first];
    ShapeKind? shape;
    view = _snapped(view);
    if (tool == InkTool.shape) {
      final r = recognizeShape(view);
      if (r != null) {
        shape = r.kind;
        view = r.points;
      }
    }
    final pressures = _live.map((q) => q.p).toList();
    final pts = [
      for (var i = 0; i < view.length; i++)
        () {
          final f = _toFrame(view[i]);
          return InkPoint(f.dx, f.dy, shape == null && i < pressures.length ? pressures[i] : 0.5);
        }(),
    ];
    final pen = widget.pen.tool == tool ? widget.pen : defaultPens[tool]!;
    _c.addStroke(
      InkStroke(
        id: const Uuid().v4(),
        tool: tool,
        color: pen.color,
        width: pen.width / _scale,
        opacity: pen.opacity,
        points: pts,
        realPressure: _realPressure && shape == null,
        shape: shape,
      ),
      viewWidth: _width,
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).brightness == Brightness.light ? SdColors.teal : SdColors.aqua;
    return LayoutBuilder(
      builder: (context, box) {
        _width = box.maxWidth;
        return IgnorePointer(
          ignoring: !widget.active,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _down,
            onPointerMove: _move,
            onPointerUp: _up,
            onPointerCancel: _up,
            onPointerSignal: (s) {
              if (s is PointerScrollEvent) _scrollBy(-s.scrollDelta.dy);
            },
            onPointerPanZoomUpdate: (e) => _scrollBy(e.panDelta.dy),
            child: ListenableBuilder(
              listenable: Listenable.merge([_c, widget.scroll]),
              builder: (context, _) {
                final sel = _selectionView;
                return Stack(
                  children: [
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: InkPainter(layer: _c.layer, scale: _scale, scroll: widget.scroll),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: ValueListenableBuilder(
                          valueListenable: _repaint,
                          builder: (context, _, _) => CustomPaint(
                            painter: LiveInkPainter(
                              points: widget.ruler == null || _live.isEmpty
                                  ? _live
                                  : [
                                      for (final (i, o) in _snapped(_live.map((q) => q.offset).toList()).indexed)
                                        InkPoint(o.dx, o.dy, _live[i].p),
                                    ],
                              tool: _liveTool,
                              color: widget.pen.color,
                              width: widget.pen.width,
                              opacity: widget.pen.opacity,
                              realPressure: _realPressure,
                              lasso: _lasso,
                              selection: _selectionView,
                              ruler: widget.ruler,
                              accent: accent,
                              repaint: _repaint,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (sel != null && widget.active)
                      Positioned(
                        left: sel.right - 14,
                        top: sel.bottom - 14,
                        child: IgnorePointer(
                          child: Container(
                            key: const Key('lassoResize'),
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                            child: const Icon(LucideIcons.maximize2, size: 16, color: Colors.white),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
