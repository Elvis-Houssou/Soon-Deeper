import 'package:material_ui/material_ui.dart';

import '../app/settings.dart';

/// Notebook page: 18 px grid or plain.
class PaperBackground extends StatelessWidget {
  const PaperBackground({super.key, required this.paper, required this.child});

  final Paper paper;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return CustomPaint(
      painter: paper == Paper.grid ? _GridPainter(dark ? const Color(0xFF16244A) : const Color(0xFFEEF3F7)) : null,
      child: child,
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter(this.color);
  final Color color;
  static const step = 18.0;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (var y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.color != color;
}
