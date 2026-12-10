import 'package:material_ui/material_ui.dart';
import 'package:super_editor/super_editor.dart';

import '../app/theme.dart';
import 'block_effects.dart';
import '../verses/verse_style.dart';
import '../verses/verse_view.dart';

/// Editor look: Manrope 16 with 1.6 line height on a transparent page, so the
/// note's paper shows through; Outfit headings as in the mockups.
/// [verseStyle] gives the style of a verse block from its `styleId`.
Stylesheet noteStylesheet(
  ThemeData theme, {
  required VerseStyle Function(String? styleId) verseStyle,
  double bottomPadding = 120,
}) {
  final scheme = theme.colorScheme;
  final accent = scheme.brightness == Brightness.light ? SdColors.teal : SdColors.aqua;
  return defaultStylesheet.copyWith(
    documentPadding: EdgeInsets.only(bottom: bottomPadding),
    rules: [
      StyleRule(
        BlockSelector.all,
        (doc, node) => {
          Styles.maxWidth: double.infinity,
          Styles.padding: const CascadingPadding.only(top: 4),
          Styles.textStyle: TextStyle(color: scheme.onSurface, fontFamily: 'Manrope', fontSize: 16, height: 1.6),
        },
      ),
      StyleRule(
        const BlockSelector('header1'),
        (doc, node) => {
          Styles.padding: const CascadingPadding.only(top: 12),
          Styles.textStyle: const TextStyle(
            fontFamily: 'Outfit',
            fontSize: 30,
            fontWeight: FontWeight.w600,
            height: 1.25,
          ),
        },
      ),
      StyleRule(
        const BlockSelector('header2'),
        (doc, node) => {
          Styles.padding: const CascadingPadding.only(top: 8),
          Styles.textStyle: TextStyle(fontFamily: 'Outfit', fontSize: 17, color: accent, height: 1.4),
        },
      ),
      StyleRule(
        const BlockSelector('header3'),
        (doc, node) => {
          Styles.textStyle: const TextStyle(fontFamily: 'Outfit', fontSize: 16, fontWeight: FontWeight.w600),
        },
      ),
      StyleRule(
        const BlockSelector('verse'),
        (doc, node) => {
          Styles.padding: const CascadingPadding.only(top: 8),
          Styles.textStyle: verseTextStyle(verseStyle(node.getMetadataValue('styleId') as String?), scheme.brightness),
        },
      ),
      StyleRule(
        const BlockSelector('blockquote'),
        (doc, node) => {Styles.textStyle: TextStyle(fontStyle: FontStyle.italic, color: scheme.onSurfaceVariant)},
      ),
      blockEffectsRule(scheme),
    ],
  );
}

SelectionStyles noteSelectionStyle(ThemeData theme) =>
    SelectionStyles(selectionColor: theme.colorScheme.primary.withValues(alpha: 0.25));
