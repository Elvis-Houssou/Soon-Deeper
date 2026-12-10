import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';

/// Room left under the sheet's content for the floating dock.
const dockRoom = 92.0;

/// Bottom panel holding the current tool's palette. Drag it down to close it.
class ToolSheet extends StatefulWidget {
  const ToolSheet({super.key, required this.open, required this.child, required this.onClose});

  final bool open;

  /// The palette; give it a key per tool so switching cross-fades.
  final Widget child;
  final VoidCallback onClose;

  @override
  State<ToolSheet> createState() => _ToolSheetState();
}

class _ToolSheetState extends State<ToolSheet> {
  double _drag = 0;

  @override
  void didUpdateWidget(ToolSheet old) {
    super.didUpdateWidget(old);
    if (old.open != widget.open) _drag = 0;
  }

  Widget _sheet(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Transform.translate(
      offset: Offset(0, _drag),
      child: Material(
        color: dark ? SdColors.night : SdColors.white,
        elevation: 12,
        shadowColor: Colors.black45,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(SdRadius.sheet)),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .55),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GestureDetector(
                key: const Key('sheetHandle'),
                behavior: HitTestBehavior.opaque,
                onVerticalDragUpdate: (d) => setState(() => _drag = math.max(0, _drag + d.delta.dy)),
                onVerticalDragEnd: (d) {
                  if (_drag > 64 || (d.primaryVelocity ?? 0) > 700) {
                    widget.onClose();
                  } else {
                    setState(() => _drag = 0);
                  }
                },
                child: SizedBox(
                  height: 26,
                  child: Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.onSurfaceVariant.withValues(alpha: .35),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, dockRoom),
                  child: AnimatedSize(
                    duration: sdDur(context, SdMotion.base),
                    curve: SdMotion.move,
                    alignment: Alignment.topCenter,
                    child: AnimatedSwitcher(
                      duration: sdDur(context, SdMotion.quick),
                      layoutBuilder: (cur, prev) => Stack(alignment: Alignment.topLeft, children: [...prev, ?cur]),
                      child: widget.child,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: sdDur(context, SdMotion.sheet),
    reverseDuration: sdDur(context, SdMotion.quick),
    switchInCurve: SdMotion.enter,
    switchOutCurve: SdMotion.exit,
    transitionBuilder: (child, a) => SlideTransition(
      position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(a),
      child: child,
    ),
    layoutBuilder: (cur, prev) => Stack(alignment: Alignment.bottomCenter, children: [...prev, ?cur]),
    child: widget.open ? KeyedSubtree(key: const ValueKey('sheet'), child: _sheet(context)) : const SizedBox.shrink(),
  );
}

/// A labelled group of controls in a tool sheet; groups sit side by side when there is room.
class SheetSection extends StatelessWidget {
  const SheetSection(this.label, this.children, {super.key});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (PaletteBar.of(context)) {
      return Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: children);
    }
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: children),
        ],
      ),
    );
  }
}

/// Lays out [SheetSection]s: in rows on wide screens, stacked on phones; in a [PaletteBar], one
/// toolbar with a thin line between groups.
Widget sheetSections(Key key, List<Widget> sections) => Builder(
  key: key,
  builder: (context) => PaletteBar.of(context)
      ? Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final (i, s) in sections.indexed) ...[
              if (i > 0) const SizedBox(height: 26, child: VerticalDivider(width: 1)),
              s,
            ],
          ],
        )
      : Wrap(spacing: 28, runSpacing: 0, children: sections),
);

/// Tablet and desktop: the palette under it is a toolbar above the page, not a bottom sheet.
class PaletteBar extends InheritedWidget {
  const PaletteBar({super.key, required super.child});

  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<PaletteBar>() != null;

  @override
  bool updateShouldNotify(PaletteBar oldWidget) => false;
}
