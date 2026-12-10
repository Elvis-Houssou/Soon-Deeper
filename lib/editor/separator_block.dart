import 'package:material_ui/material_ui.dart';
import 'package:super_editor/super_editor.dart';

import '../app/theme.dart';

/// Decorative separators: `line`, `dots`, `ornament`, `wave` (metadata `sepStyle`).
const separatorStyles = ['line', 'dots', 'ornament', 'wave'];

class SeparatorViewModel extends HorizontalRuleComponentViewModel {
  SeparatorViewModel({required super.nodeId, required this.sepStyle, required super.caretColor});

  final String sepStyle;

  @override
  SeparatorViewModel copy() => SeparatorViewModel(nodeId: nodeId, sepStyle: sepStyle, caretColor: caretColor)
    ..selection = selection
    ..selectionColor = selectionColor
    ..maxWidth = maxWidth
    ..padding = padding
    ..opacity = opacity
    ..caret = caret;

  @override
  bool operator ==(Object other) => super == other && other is SeparatorViewModel && other.sepStyle == sepStyle;

  @override
  int get hashCode => Object.hash(super.hashCode, sepStyle);
}

class SeparatorComponentBuilder implements ComponentBuilder {
  const SeparatorComponentBuilder();

  @override
  SingleColumnLayoutComponentViewModel? createViewModel(Document document, DocumentNode node) =>
      node is HorizontalRuleNode
      ? SeparatorViewModel(
          nodeId: node.id,
          sepStyle: node.getMetadataValue('sepStyle') as String? ?? 'line',
          caretColor: Colors.transparent,
        )
      : null;

  @override
  Widget? createComponent(SingleColumnDocumentComponentContext context, SingleColumnLayoutComponentViewModel vm) {
    if (vm is! SeparatorViewModel) return null;
    return IgnorePointer(
      child: SelectableBox(
        selection: vm.selection?.nodeSelection as UpstreamDownstreamNodeSelection?,
        selectionColor: vm.selectionColor,
        child: BoxComponent(
          key: context.componentKey,
          opacity: vm.opacity,
          child: SizedBox(
            height: 32,
            child: Builder(
              builder: (context) {
                final dark = Theme.of(context).brightness == Brightness.dark;
                return CustomPaint(
                  key: Key('separator-${vm.sepStyle}'),
                  painter: _SeparatorPainter(vm.sepStyle, dark ? SdColors.aqua : SdColors.teal),
                  size: const Size(double.infinity, 32),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// A separator drawn alone, for menus.
class SeparatorPreview extends StatelessWidget {
  const SeparatorPreview({super.key, required this.style});

  final String style;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _SeparatorPainter(style, Theme.of(context).brightness == Brightness.dark ? SdColors.aqua : SdColors.teal),
    size: const Size(double.infinity, 24),
  );
}

class _SeparatorPainter extends CustomPainter {
  _SeparatorPainter(this.style, this.color);

  final String style;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2, cx = size.width / 2;
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    switch (style) {
      case 'dots':
        for (final dx in [-18.0, 0.0, 18.0]) {
          canvas.drawCircle(Offset(cx + dx, y), 2.5, Paint()..color = color);
        }
      case 'ornament':
        canvas.drawLine(Offset(size.width * 0.15, y), Offset(cx - 18, y), p);
        canvas.drawLine(Offset(cx + 18, y), Offset(size.width * 0.85, y), p);
        // Four-pointed star.
        final star = Path()
          ..moveTo(cx, y - 8)
          ..quadraticBezierTo(cx, y, cx + 8, y)
          ..quadraticBezierTo(cx, y, cx, y + 8)
          ..quadraticBezierTo(cx, y, cx - 8, y)
          ..quadraticBezierTo(cx, y, cx, y - 8);
        canvas.drawPath(star, Paint()..color = color);
      case 'wave':
        final w = Path()..moveTo(size.width * 0.2, y);
        for (var x = size.width * 0.2; x < size.width * 0.8; x += 24) {
          w.quadraticBezierTo(x + 6, y - 5, x + 12, y);
          w.quadraticBezierTo(x + 18, y + 5, x + 24, y);
        }
        canvas.drawPath(w, p);
      default:
        canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(_SeparatorPainter old) => old.style != style || old.color != color;
}
