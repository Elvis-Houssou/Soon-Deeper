import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:super_editor/super_editor.dart';

import '../app/theme.dart';
import '../note/tool_sheet.dart';
import '../l10n/app_localizations.dart';
import '../verses/verse_style.dart';
import 'formatting.dart';
import 'quick_styles.dart';

const paletteFonts = [
  'Manrope',
  'Outfit',
  'Caveat',
  'Playfair Display',
  'Cormorant Garamond',
  'Kalam',
  'Space Mono',
  'Abril Fatface',
];

/// Brand highlighters + Sarcelle + Abysse (spec §5).
const paletteColors = [
  SdColors.coral,
  SdColors.saffron,
  SdColors.sage,
  SdColors.lilac,
  SdColors.blue,
  SdColors.teal,
  SdColors.abyss,
];

String _hex(Color c) => c.toARGB32().toRadixString(16).substring(2).toUpperCase();

/// The Text palette, in labelled sections for the tool sheet.
class TextPalette extends StatelessWidget {
  const TextPalette({super.key, required this.editor, required this.customStyles});

  final Editor editor;
  final List<VerseStyle> customStyles;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget quick(String label, QuickStyle q, {TextStyle? style}) => ActionChip(
      key: Key('quick-${q.name}'),
      label: Text(label, style: style),
      onPressed: () => applyQuickStyle(editor, q),
    );
    Widget icon(String key, IconData i, String tip, VoidCallback onTap) =>
        IconButton(key: Key(key), tooltip: tip, icon: Icon(i), onPressed: onTap);

    return sheetSections(const Key('textPalette'), [
      SheetSection(l.secStyles, [
        quick(
          l.quickTitle,
          QuickStyle.title,
          style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600),
        ),
        quick(l.quickSubtitle, QuickStyle.subtitle, style: const TextStyle(fontFamily: 'Outfit')),
        quick(l.quickVerse, QuickStyle.verse),
        quick(l.quickRevelation, QuickStyle.revelation, style: const TextStyle(fontFamily: 'Caveat', fontSize: 17)),
        quick(l.quickQuote, QuickStyle.quote, style: const TextStyle(fontStyle: FontStyle.italic)),
        quick('🙏 ${l.quickPrayer}', QuickStyle.prayer),
        PopupMenuButton<String>(
          key: const Key('myStyles'),
          tooltip: l.myStyles,
          itemBuilder: (_) => customStyles.isEmpty
              ? [PopupMenuItem(enabled: false, child: Text(l.noCustomStyles))]
              : [for (final s in customStyles) PopupMenuItem(value: s.id, child: Text(s.name))],
          onSelected: (id) => applyQuickStyle(editor, QuickStyle.verse, verseStyleId: id),
          child: Chip(label: Text('＋ ${l.myStyles}')),
        ),
      ]),
      SheetSection(l.secFormat, [
        PopupMenuButton<String>(
          key: const Key('font'),
          tooltip: l.font,
          icon: const Icon(LucideIcons.type),
          itemBuilder: (_) => [
            for (final f in paletteFonts)
              PopupMenuItem(
                value: f,
                child: Text(f, style: TextStyle(fontFamily: f)),
              ),
          ],
          onSelected: (f) => setFont(editor, f == 'Manrope' ? null : f),
        ),
        icon('sizeDown', LucideIcons.aArrowDown, l.textSizeDown, () => stepFontSize(editor, -1)),
        icon('sizeUp', LucideIcons.aArrowUp, l.textSizeUp, () => stepFontSize(editor, 1)),
        icon('bold', LucideIcons.bold, l.bold, () => toggleInline(editor, boldAttribution)),
        icon('italic', LucideIcons.italic, l.italic, () => toggleInline(editor, italicsAttribution)),
        icon('underline', LucideIcons.underline, l.underline, () => toggleInline(editor, underlineAttribution)),
        icon(
          'strikethrough',
          LucideIcons.strikethrough,
          l.strikethrough,
          () => toggleInline(editor, strikethroughAttribution),
        ),
        PopupMenuButton<String>(
          key: const Key('effect'),
          tooltip: l.effect,
          icon: const Icon(LucideIcons.sparkles),
          itemBuilder: (_) => [
            PopupMenuItem(value: 'shadow', child: Text(l.effectShadow)),
            PopupMenuItem(value: 'glow', child: Text(l.effectGlow)),
          ],
          onSelected: (e) => setEffect(editor, e),
        ),
        icon('undo', LucideIcons.undo2, l.undo, editor.undo),
        icon('redo', LucideIcons.redo2, l.redo, editor.redo),
      ]),
      SheetSection(l.secColor, [
        _ColorMenu(
          buttonKey: const Key('textColor'),
          icon: LucideIcons.baseline,
          tooltip: l.textColor,
          colors: SdColors.inks,
          onColor: (c) => setTextColor(editor, c),
        ),
        _ColorMenu(
          buttonKey: const Key('highlighter'),
          icon: LucideIcons.highlighter,
          tooltip: l.highlighter,
          colors: paletteColors,
          onColor: (c) => setHighlight(editor, c),
        ),
      ]),
      SheetSection(l.alignment, [
        PopupMenuButton<TextAlign>(
          key: const Key('align'),
          tooltip: l.alignment,
          icon: const Icon(LucideIcons.alignLeft),
          itemBuilder: (_) => [
            PopupMenuItem(value: TextAlign.left, child: Text(l.alignLeft)),
            PopupMenuItem(value: TextAlign.center, child: Text(l.alignCenter)),
            PopupMenuItem(value: TextAlign.right, child: Text(l.alignRight)),
          ],
          onSelected: (a) => setAlignment(editor, a),
        ),
        icon('bullets', LucideIcons.list, l.bullets, () => toggleList(editor, ListItemType.unordered)),
        icon('numbers', LucideIcons.listOrdered, l.numbers, () => toggleList(editor, ListItemType.ordered)),
        icon('todo', LucideIcons.squareCheck, l.checklist, () => toggleTodo(editor)),
        icon('frame', LucideIcons.square, l.frame, () => toggleFrame(editor)),
      ]),
    ]);
  }
}

/// Palette colors, "none" and a free color picker.
class _ColorMenu extends StatelessWidget {
  const _ColorMenu({
    required this.buttonKey,
    required this.icon,
    required this.tooltip,
    required this.colors,
    required this.onColor,
  });

  final List<Color> colors;

  final Key buttonKey;
  final IconData icon;
  final String tooltip;
  final void Function(Color?) onColor;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PopupMenuButton<Object>(
      key: buttonKey,
      tooltip: tooltip,
      icon: Icon(icon),
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in colors)
                InkWell(
                  key: Key('color-${_hex(c)}'),
                  customBorder: const CircleBorder(),
                  onTap: () {
                    Navigator.pop(context);
                    onColor(c);
                  },
                  child: CircleAvatar(
                    radius: 13,
                    backgroundColor: Colors.black12,
                    child: CircleAvatar(radius: 12, backgroundColor: c),
                  ),
                ),
            ],
          ),
        ),
        PopupMenuItem(key: const Key('color-none'), value: 'none', child: Text(l.colorNone)),
        PopupMenuItem(key: const Key('color-custom'), value: 'custom', child: Text(l.colorCustom)),
      ],
      onSelected: (v) async {
        if (v == 'none') return onColor(null);
        var picked = SdColors.teal;
        final ok = await ColorPicker(
          color: picked,
          enableShadesSelection: false,
          pickersEnabled: const {
            ColorPickerType.wheel: true,
            ColorPickerType.primary: false,
            ColorPickerType.accent: false,
          },
          onColorChanged: (c) => picked = c,
        ).showPickerDialog(context);
        if (ok) onColor(picked);
      },
    );
  }
}
