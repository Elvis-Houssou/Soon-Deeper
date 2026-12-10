import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// The brand drop, alone or with the « soon deeper » word mark (docs/brand).
class SdLogo extends StatelessWidget {
  const SdLogo({super.key, this.size = 28, this.wordmark = false, this.on});

  final double size;
  final bool wordmark;

  /// Background brightness; defaults to the theme's.
  final Brightness? on;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = (on ?? theme.brightness) == Brightness.dark;
    final drop = SvgPicture.asset(
      'assets/brand/logo-symbole-${dark ? 'sombre' : 'clair'}.svg',
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
    if (!wordmark) return drop;
    final ink = dark ? const Color(0xFFE8EEF2) : SdColors.abyss;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        drop,
        SizedBox(width: size * .3),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'soon',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontWeight: FontWeight.w400,
                fontSize: size * .34,
                height: 1,
                letterSpacing: size * .14,
                color: dark ? SdColors.aqua : SdColors.teal,
              ),
            ),
            Text(
              'deeper',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontWeight: FontWeight.w300,
                fontSize: size * .9,
                height: 1.05,
                color: ink,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The drop drawing itself once, then its three waves widening (welcome screen).
class AnimatedDrop extends StatefulWidget {
  const AnimatedDrop({super.key, this.size = 120, this.delay = Duration.zero});

  final double size;
  final Duration delay;

  @override
  State<AnimatedDrop> createState() => _AnimatedDropState();
}

class _AnimatedDropState extends State<AnimatedDrop> with SingleTickerProviderStateMixin {
  // 1.5 s outline, waves start .45 s before it ends and take .9 s + 2 × 130 ms stagger.
  static const _total = 2210;
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _total),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (sdDur(context, SdMotion.base) == Duration.zero) {
      _c.value = 1;
    } else if (!_c.isAnimating && _c.value == 0) {
      if (widget.delay == Duration.zero) {
        _c.forward();
      } else {
        Future.delayed(widget.delay, () {
          if (mounted) _c.forward();
        });
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, _) {
      final ms = _c.value * _total;
      final outline = Curves.easeInOut.transform((ms / 1500).clamp(0, 1));
      final waves = ((ms - 1050) / 1160).clamp(0.0, 1.0);
      return CustomPaint(
        size: Size.square(widget.size),
        painter: DropPainter(outline: outline, waves: waves),
      );
    },
  );
}

class DropPainter extends CustomPainter {
  DropPainter({required this.outline, required this.waves});

  /// 0..1: share of the drop outline drawn; 0..1: progress of the three waves.
  final double outline, waves;

  static final _drop = Path()
    ..moveTo(32, 4)
    ..cubicTo(44, 20, 52, 30, 52, 40)
    ..arcToPoint(const Offset(12, 40), radius: const Radius.circular(20))
    ..cubicTo(12, 30, 20, 20, 32, 4)
    ..close();

  static const _waves = [
    (y: 40.0, dy: 6.0, half: 12.0, w: 2.4, a: 1.0),
    (y: 47.0, dy: 5.0, half: 9.0, w: 2.0, a: .7),
    (y: 53.0, dy: 3.0, half: 5.0, w: 1.7, a: .45),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [SdColors.aqua, SdColors.blue],
      ).createShader(const Rect.fromLTWH(0, 4, 64, 56));
    if (outline > 0) {
      final m = _drop.computeMetrics().first;
      canvas.drawPath(m.extractPath(0, m.length * outline), stroke);
    }
    for (var i = 0; i < _waves.length; i++) {
      final w = _waves[i];
      final t = Curves.easeOutExpo.transform(((waves * 1160 - i * 130) / 900).clamp(0, 1));
      if (t == 0) continue;
      final h = w.half * t;
      canvas.drawPath(
        Path()
          ..moveTo(32 - h, w.y)
          ..quadraticBezierTo(32, w.y - w.dy * t, 32 + h, w.y),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w.w
          ..strokeCap = StrokeCap.round
          ..color = SdColors.aqua.withValues(alpha: w.a),
      );
    }
  }

  @override
  bool shouldRepaint(DropPainter old) => old.outline != outline || old.waves != waves;
}
