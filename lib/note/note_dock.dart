import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../l10n/app_localizations.dart';
import 'note_screen.dart' show NoteMode;

const _w = 54.0, _h = 50.0, _gap = 13.0;

/// Floating pill with the four note tools; the current one sits on a sliding aqua pill.
class NoteDock extends StatelessWidget {
  const NoteDock({
    super.key,
    required this.mode,
    required this.sheetOpen,
    required this.onTap,
    this.disabled = const {},
    this.disabledTip,
  });

  final NoteMode mode;
  final bool sheetOpen;
  final void Function(NoteMode) onTap;
  final Set<NoteMode> disabled;

  /// Tooltip of a disabled tool.
  final String? disabledTip;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tools = [
      (NoteMode.text, LucideIcons.type, l.modeText),
      (NoteMode.stylus, LucideIcons.penLine, l.modeStylus),
      (NoteMode.insert, LucideIcons.plus, l.modeInsert),
      (NoteMode.page, LucideIcons.layers, l.modePage),
    ];
    double left(NoteMode m) => m.index * _w + (m == NoteMode.page ? _gap : 0);
    return Material(
      color: dark ? SdColors.nightDock : SdColors.abyss,
      elevation: 10,
      shadowColor: Colors.black54,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(color: Colors.white.withValues(alpha: .10)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: SizedBox(
          width: 4 * _w + _gap,
          height: _h,
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: sdDur(context, SdMotion.base),
                curve: SdMotion.enter,
                left: left(mode),
                top: 0,
                width: _w,
                height: _h,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: sheetOpen ? SdColors.aqua : SdColors.aqua.withValues(alpha: .22),
                    borderRadius: BorderRadius.circular(21),
                  ),
                ),
              ),
              Positioned(
                left: 3 * _w + _gap / 2 - .5,
                top: 14,
                bottom: 14,
                child: Container(width: 1, color: Colors.white24),
              ),
              for (final (m, icon, tip) in tools)
                Positioned(
                  left: left(m),
                  top: 0,
                  width: _w,
                  height: _h,
                  child: _DockButton(
                    key: Key('mode-${m.name}'),
                    icon: icon,
                    tooltip: disabled.contains(m) ? (disabledTip ?? tip) : tip,
                    on: m == mode,
                    filled: m == mode && sheetOpen,
                    enabled: !disabled.contains(m),
                    onTap: () => onTap(m),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockButton extends StatefulWidget {
  const _DockButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.on,
    required this.filled,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool on, filled, enabled;
  final VoidCallback onTap;

  @override
  State<_DockButton> createState() => _DockButtonState();
}

class _DockButtonState extends State<_DockButton> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) {
    final color = widget.filled
        ? SdColors.abyss
        : widget.on
        ? SdColors.aqua
        : Colors.white.withValues(alpha: widget.enabled ? .78 : .3);
    Widget icon = Icon(widget.icon, size: 22, color: color);
    if (_taps > 0 && sdDur(context, SdMotion.base) != Duration.zero) {
      icon = icon.animate(key: ValueKey(_taps)).scale(
        begin: const Offset(.86, .86),
        end: const Offset(1, 1),
        duration: 450.ms,
        curve: Curves.elasticOut,
      );
    }
    return Tooltip(
      message: widget.tooltip,
      child: InkResponse(
        onTap: widget.enabled
            ? () {
                setState(() => _taps++);
                widget.onTap();
              }
            : null,
        radius: 26,
        child: Center(child: icon),
      ),
    );
  }
}
