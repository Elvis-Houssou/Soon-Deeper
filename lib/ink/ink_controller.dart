import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'ink_model.dart';

/// Edits the free layer: every change is one undo step (unlimited, per session).
class InkController extends ChangeNotifier {
  InkController([InkLayer initial = const InkLayer()]) : _layer = initial;

  InkLayer _layer;
  InkLayer get layer => _layer;

  final _undo = <InkLayer>[];
  final _redo = <InkLayer>[];
  bool _inTransform = false;

  Set<String> selection = {};

  /// Page item selected in insert mode.
  String? selectedItemId;

  String? toJson() => inkToJson(_layer);

  bool get canUndo => _undo.isNotEmpty;

  /// Steps that undo can take back.
  int get undoDepth => _undo.length;
  bool get canRedo => _redo.isNotEmpty;

  void _commit(InkLayer next) {
    if (!_inTransform) {
      _undo.add(_layer);
      _redo.clear();
    }
    _layer = next;
    notifyListeners();
  }

  void undo() {
    if (_undo.isEmpty) return;
    _redo.add(_layer);
    _layer = _undo.removeLast();
    _dropStaleSelection();
    notifyListeners();
  }

  void redo() {
    if (_redo.isEmpty) return;
    _undo.add(_layer);
    _layer = _redo.removeLast();
    _dropStaleSelection();
    notifyListeners();
  }

  void _dropStaleSelection() {
    final ids = {for (final s in _layer.strokes) s.id};
    selection = selection.intersection(ids);
    if (!_layer.items.any((i) => i.id == selectedItemId)) selectedItemId = null;
  }

  void addItem(PageItem item, {required double viewWidth}) =>
      _commit(_layer.withItems([..._layer.items, item], frameWidth: viewWidth));

  void updateItem(PageItem item) =>
      _commit(_layer.withItems([for (final i in _layer.items) i.id == item.id ? item : i]));

  void removeItem(String id) {
    _commit(
      _layer.withItems([
        for (final i in _layer.items)
          if (i.id != id) i,
      ]),
    );
    _dropStaleSelection();
  }

  void selectItem(String? id) {
    if (id == selectedItemId) return;
    selectedItemId = id;
    notifyListeners();
  }

  void addStroke(InkStroke s, {required double viewWidth}) =>
      _commit(_layer.withStrokes([..._layer.strokes, s], frameWidth: viewWidth));

  /// Removes every stroke the eraser path touches (whole strokes, one step).
  void erase(List<Offset> path, double radius) {
    if (path.isEmpty) return;
    var area = Rect.fromPoints(path.first, path.first);
    for (final p in path) {
      area = area.expandToInclude(Rect.fromPoints(p, p));
    }
    final kept = [
      for (final s in _layer.strokes)
        // Bounding-box check first: only nearby strokes get the segment test.
        if (!s.bounds.overlaps(area.inflate(radius + s.width / 2 + 1)) || !_touches(s, path, radius + s.width / 2)) s,
    ];
    if (kept.length != _layer.strokes.length) _commit(_layer.withStrokes(kept));
  }

  static bool _touches(InkStroke s, List<Offset> path, double r) {
    final pts = s.points.map((p) => p.offset).toList();
    if (pts.length == 1) pts.add(pts.first);
    final epts = path.length == 1 ? [path.first, path.first] : path;
    for (var i = 0; i + 1 < pts.length; i++) {
      for (var j = 0; j + 1 < epts.length; j++) {
        if (_segDist(pts[i], pts[i + 1], epts[j], epts[j + 1]) <= r) return true;
      }
    }
    return false;
  }

  static double _pointSeg(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final len2 = ab.distanceSquared;
    final t = len2 == 0 ? 0.0 : (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / len2).clamp(0.0, 1.0);
    return (p - (a + ab * t)).distance;
  }

  static double _cross(Offset o, Offset a, Offset b) => (a.dx - o.dx) * (b.dy - o.dy) - (a.dy - o.dy) * (b.dx - o.dx);

  static double _segDist(Offset a, Offset b, Offset c, Offset d) {
    final d1 = _cross(c, d, a), d2 = _cross(c, d, b), d3 = _cross(a, b, c), d4 = _cross(a, b, d);
    if (((d1 > 0) != (d2 > 0)) && ((d3 > 0) != (d4 > 0))) return 0; // segments cross
    return [_pointSeg(a, c, d), _pointSeg(b, c, d), _pointSeg(c, a, b), _pointSeg(d, a, b)].reduce(math.min);
  }

  static bool _inside(Offset p, List<Offset> poly) {
    var inside = false;
    for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
      final a = poly[i], b = poly[j];
      if ((a.dy > p.dy) != (b.dy > p.dy) && p.dx < (b.dx - a.dx) * (p.dy - a.dy) / (b.dy - a.dy) + a.dx) {
        inside = !inside;
      }
    }
    return inside;
  }

  /// Selects strokes with at least half of their points inside [polygon].
  void selectLasso(List<Offset> polygon) {
    selection = polygon.length < 3
        ? {}
        : {
            for (final s in _layer.strokes)
              if (s.points.isNotEmpty &&
                  s.points.where((p) => _inside(p.offset, polygon)).length * 2 >= s.points.length)
                s.id,
          };
    notifyListeners();
  }

  void clearSelection() {
    if (selection.isEmpty) return;
    selection = {};
    notifyListeners();
  }

  Rect? get selectionBounds {
    final sel = _layer.strokes.where((s) => selection.contains(s.id)).map((s) => s.bounds);
    return sel.isEmpty ? null : sel.reduce((a, b) => a.expandToInclude(b));
  }

  void _mapSelection(InkStroke Function(InkStroke) f) {
    if (selection.isEmpty) return;
    _commit(_layer.withStrokes([for (final s in _layer.strokes) selection.contains(s.id) ? f(s) : s]));
  }

  /// Undoes everything since [beginTransform] and leaves no undo step.
  void cancelTransform() {
    if (!_inTransform) return;
    _inTransform = false;
    _layer = _undo.removeLast();
    _dropStaleSelection();
    notifyListeners();
  }

  /// Groups the moves/scales of one drag into a single undo step.
  void beginTransform() {
    _undo.add(_layer);
    _redo.clear();
    _inTransform = true;
  }

  void endTransform() {
    if (!_inTransform) return;
    _inTransform = false;
    // Nothing changed during the gesture: no empty undo step.
    if (_undo.isNotEmpty && identical(_undo.last, _layer)) _undo.removeLast();
  }

  void moveSelection(Offset delta) => _mapSelection(
    (s) => s.copyWith(points: [for (final p in s.points) InkPoint(p.x + delta.dx, p.y + delta.dy, p.p)]),
  );

  void scaleSelection(double factor, Offset anchor) {
    final f = factor.clamp(0.1, 10.0);
    _mapSelection(
      (s) => s.copyWith(
        width: s.width * f,
        points: [
          for (final p in s.points) InkPoint(anchor.dx + (p.x - anchor.dx) * f, anchor.dy + (p.y - anchor.dy) * f, p.p),
        ],
      ),
    );
  }

  void recolorSelection(Color c) => _mapSelection((s) => s.copyWith(color: c));

  void deleteSelection() {
    if (selection.isEmpty) return;
    final sel = selection;
    selection = {};
    _commit(
      _layer.withStrokes([
        for (final s in _layer.strokes)
          if (!sel.contains(s.id)) s,
      ]),
    );
  }
}
