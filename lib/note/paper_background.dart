import 'package:material_ui/material_ui.dart';

import '../app/settings.dart';
import '../app/theme.dart';
import '../data/image_store.dart';

/// Whether the note's text must be light on this background. Grid, lined,
/// dotted, blank and photo follow the app theme; the others have a fixed tone.
bool paperIsDark(Paper paper, Color? color, Brightness app) => switch (paper) {
  Paper.abyss => true,
  Paper.parchment || Paper.dawn => false,
  Paper.color => (color ?? SdColors.foam).computeLuminance() < 0.4,
  _ => app == Brightness.dark,
};

/// The note page background (spec §4.3, mode Page).
class PaperBackground extends StatelessWidget {
  const PaperBackground({
    super.key,
    required this.paper,
    this.color,
    this.photo,
    this.store,
    this.theme,
    required this.child,
  });

  final Paper paper;
  final Color? color;

  /// Image store file name, for [Paper.photo].
  final String? photo;
  final ImageStore? store;

  /// The page's own theme (light text on Abysse…), given to [child].
  final ThemeData? theme;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = (theme ?? Theme.of(context)).brightness == Brightness.dark;
    final line = dark ? const Color(0xFF16244A) : const Color(0xFFE3EAF0);
    final Decoration? fill = switch (paper) {
      Paper.parchment => const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF5ECD7), Color(0xFFEAD9B5)],
        ),
      ),
      Paper.abyss => const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [SdColors.abyss, SdColors.deep],
        ),
      ),
      Paper.dawn => BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            SdColors.foam,
            Color.alphaBlend(SdColors.aqua.withValues(alpha: 0.25), SdColors.foam),
            Color.alphaBlend(SdColors.coral.withValues(alpha: 0.2), SdColors.foam),
          ],
        ),
      ),
      Paper.color => BoxDecoration(color: color ?? SdColors.foam),
      _ => null,
    };
    final file = paper == Paper.photo && photo != null ? store?.fileFor(photo!) : null;
    final painter = switch (paper) {
      Paper.grid => _LinesPainter(line, step: 24, vertical: true),
      Paper.lined => _LinesPainter(line, step: 32, margin: 56),
      Paper.dotted => _DotsPainter(line),
      _ => null,
    };
    return Stack(
      fit: StackFit.passthrough,
      children: [
        if (fill != null) Positioned.fill(child: DecoratedBox(decoration: fill)),
        if (file != null && file.existsSync())
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, box) => Image.file(
                file,
                fit: BoxFit.cover,
                cacheWidth: (box.maxWidth * MediaQuery.devicePixelRatioOf(context)).ceil(),
                // Veil so the text stays readable over any photo.
                color: (dark ? SdColors.abyss : SdColors.foam).withValues(alpha: 0.75),
                colorBlendMode: BlendMode.srcOver,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        CustomPaint(
          painter: painter,
          child: theme == null ? child : Theme(data: theme!, child: child),
        ),
      ],
    );
  }
}

class _LinesPainter extends CustomPainter {
  _LinesPainter(this.color, {required this.step, this.vertical = false, this.margin});

  final Color color;
  final double step;
  final bool vertical;
  final double? margin;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    if (vertical) {
      for (var x = step; x < size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
      }
    }
    for (var y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
    if (margin != null) {
      canvas.drawLine(Offset(margin!, 0), Offset(margin!, size.height), p..color = const Color(0x55E57373));
    }
  }

  @override
  bool shouldRepaint(_LinesPainter old) => old.color != color;
}

class _DotsPainter extends CustomPainter {
  _DotsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Color.alphaBlend(color.withValues(alpha: 0.9), color);
    for (var y = 24.0; y < size.height; y += 24) {
      for (var x = 24.0; x < size.width; x += 24) {
        canvas.drawCircle(Offset(x, y), 1.4, p);
      }
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => old.color != color;
}
