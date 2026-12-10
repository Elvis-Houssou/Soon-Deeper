import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// Shows the whole image with the crop rectangle; returns the new normalized
/// crop (0–1), or null when cancelled. [aspect] is the image's width / height.
Future<Rect?> showCropDialog(
  BuildContext context, {
  required File file,
  required double aspect,
  required Rect initial,
}) {
  final l = AppLocalizations.of(context);
  var crop = initial;
  return showDialog<Rect>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l.itemCrop),
      content: SizedBox(
        width: 360,
        height: 360,
        child: Center(
          child: AspectRatio(
            aspectRatio: aspect,
            child: StatefulBuilder(
              builder: (ctx, setState) => LayoutBuilder(
                builder: (ctx, box) {
                  final size = box.biggest;
                  const min = 0.1;
                  Widget corner(String key, Offset at, void Function(Offset delta) onDrag) => Positioned(
                    left: at.dx - 14,
                    top: at.dy - 14,
                    width: 28,
                    height: 28,
                    child: GestureDetector(
                      key: Key(key),
                      dragStartBehavior: DragStartBehavior.down,
                      onPanUpdate: (d) =>
                          setState(() => onDrag(Offset(d.delta.dx / size.width, d.delta.dy / size.height))),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Theme.of(ctx).colorScheme.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                  );
                  final r = Rect.fromLTRB(
                    crop.left * size.width,
                    crop.top * size.height,
                    crop.right * size.width,
                    crop.bottom * size.height,
                  );
                  return Stack(
                    key: const Key('cropArea'),
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: Image.file(file, fit: BoxFit.fill, cacheWidth: (size.width * 2).ceil()),
                      ),
                      // Veil outside the kept part.
                      Positioned.fill(child: CustomPaint(painter: _Veil(r))),
                      corner('cropTL', r.topLeft, (d) {
                        crop = Rect.fromLTRB(
                          (crop.left + d.dx).clamp(0, crop.right - min),
                          (crop.top + d.dy).clamp(0, crop.bottom - min),
                          crop.right,
                          crop.bottom,
                        );
                      }),
                      corner('cropBR', r.bottomRight, (d) {
                        crop = Rect.fromLTRB(
                          crop.left,
                          crop.top,
                          math.max(crop.left + min, math.min(1, crop.right + d.dx)),
                          math.max(crop.top + min, math.min(1, crop.bottom + d.dy)),
                        );
                      }),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
        TextButton(onPressed: () => Navigator.pop(ctx, const Rect.fromLTWH(0, 0, 1, 1)), child: Text(l.cropReset)),
        FilledButton(key: const Key('cropOk'), onPressed: () => Navigator.pop(ctx, crop), child: Text(l.ok)),
      ],
    ),
  );
}

class _Veil extends CustomPainter {
  _Veil(this.keep);

  final Rect keep;

  @override
  void paint(Canvas canvas, Size size) {
    final outside = Path.combine(PathOperation.difference, Path()..addRect(Offset.zero & size), Path()..addRect(keep));
    canvas.drawPath(outside, Paint()..color = const Color(0x99000000));
    canvas.drawRect(
      keep,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_Veil old) => old.keep != keep;
}
