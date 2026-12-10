import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../l10n/app_localizations.dart';
import 'note_screen.dart' show NoteMode;

/// Tablet and desktop: the four note tools as labelled pills along the top of the note.
class ModeBar extends StatelessWidget {
  const ModeBar({super.key, required this.mode, required this.onTap, this.disabled = const {}, this.disabledTip});

  final NoteMode mode;
  final void Function(NoteMode) onTap;
  final Set<NoteMode> disabled;
  final String? disabledTip;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final tools = [
      (NoteMode.text, LucideIcons.type, l.modeText),
      (NoteMode.stylus, LucideIcons.penLine, l.modeStylus),
      (NoteMode.insert, LucideIcons.plus, l.modeInsert),
      (NoteMode.page, LucideIcons.layers, l.modePage),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          for (final (m, icon, label) in tools) ...[
            Tooltip(
              message: disabled.contains(m) ? (disabledTip ?? label) : label,
              child: Material(
                color: m == mode ? (dark ? SdColors.aqua : SdColors.abyss) : Colors.transparent,
                shape: const StadiumBorder(),
                child: InkWell(
                  key: Key('mode-${m.name}'),
                  customBorder: const StadiumBorder(),
                  onTap: disabled.contains(m) ? null : () => onTap(m),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          icon,
                          size: 18,
                          color: m == mode
                              ? (dark ? SdColors.abyss : Colors.white)
                              : theme.colorScheme.onSurfaceVariant.withValues(alpha: disabled.contains(m) ? .4 : 1),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          label,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: m == mode ? (dark ? SdColors.abyss : Colors.white) : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }
}
