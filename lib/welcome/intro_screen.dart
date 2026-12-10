import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/logo.dart';
import '../app/theme.dart';

const _total = Duration(milliseconds: 2100);

/// Launch scene: the drop draws itself, ripples spread like on water, the name rises, then the library fades in.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> with SingleTickerProviderStateMixin {
  late final _ripples = AnimationController(vsync: this, duration: _total);
  bool _left = false;

  void _leave() {
    if (_left || !mounted) return;
    _left = true;
    context.go('/');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ripples.isAnimating || _ripples.isCompleted) return;
    if (sdDur(context, SdMotion.base) == Duration.zero) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _leave());
    } else {
      _ripples.forward().whenComplete(_leave);
    }
  }

  @override
  void dispose() {
    _ripples.dispose();
    super.dispose();
  }

  /// Fades [child] in and lifts it by [dy] px between [from] and [to] ms of the scene.
  Widget _rise(int from, int to, double dy, Widget child) {
    final a = CurvedAnimation(
      parent: _ripples,
      curve: Interval(from / _total.inMilliseconds, to / _total.inMilliseconds, curve: SdMotion.enter),
    );
    return AnimatedBuilder(
      animation: a,
      builder: (_, c) => Opacity(
        opacity: a.value,
        child: Transform.translate(offset: Offset(0, dy * (1 - a.value)), child: c),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: _leave,
    // A Material surface gives the words their text style.
    child: Material(
      color: SdColors.abyss,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 300,
              height: 190,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Ripples spread from the drop's base.
                  Positioned.fill(
                    top: 120,
                    child: AnimatedBuilder(
                      animation: _ripples,
                      builder: (_, _) => CustomPaint(painter: _RipplePainter(_ripples.value * _total.inMilliseconds)),
                    ),
                  ),
                  const Positioned(top: 10, child: AnimatedDrop(size: 110)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _rise(
              1100,
              1700,
              10,
              const Text(
                'soon',
                style: TextStyle(fontFamily: 'Outfit', fontSize: 18, letterSpacing: 8, color: SdColors.aqua),
              ),
            ),
            _rise(
              1250,
              1950,
              16,
              const Text(
                'deeper',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 44,
                  fontWeight: FontWeight.w300,
                  color: Color(0xFFE8EEF2),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Three rings, 700–1700 ms, each growing to 140 px and fading out.
class _RipplePainter extends CustomPainter {
  _RipplePainter(this.ms);

  final double ms;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, 0);
    for (var i = 0; i < 3; i++) {
      final t = ((ms - 700 - i * 220) / 780).clamp(0.0, 1.0);
      if (t == 0 || t == 1) continue;
      final e = Curves.easeOutCubic.transform(t);
      canvas.drawOval(
        Rect.fromCenter(center: c, width: 280 * e, height: 70 * e),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = SdColors.aqua.withValues(alpha: .5 * (1 - t)),
      );
    }
  }

  @override
  bool shouldRepaint(_RipplePainter old) => old.ms != ms;
}
