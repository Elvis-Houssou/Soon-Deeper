import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../note/tool_sheet.dart';
import '../l10n/app_localizations.dart';
import 'ink_controller.dart';
import 'ink_model.dart';
import 'ink_settings.dart';

String _hex(Color c) => c.toARGB32().toRadixString(16).substring(2).toUpperCase();

const _icons = <InkTool, IconData>{
  InkTool.fountain: LucideIcons.penLine,
  InkTool.pen: LucideIcons.pen,
  InkTool.pencil: LucideIcons.pencil,
  InkTool.brush: LucideIcons.brush,
  InkTool.highlighter: LucideIcons.highlighter,
  InkTool.eraser: LucideIcons.eraser,
  InkTool.lasso: LucideIcons.lassoSelect,
  InkTool.shape: LucideIcons.shapes,
};

/// Tools in the mockup's order (§2); the ruler toggle comes after them.
const paletteTools = [
  InkTool.fountain,
  InkTool.pen,
  InkTool.pencil,
  InkTool.brush,
  InkTool.highlighter,
  InkTool.eraser,
  InkTool.lasso,
  InkTool.shape,
];

String toolName(AppLocalizations l, InkTool t) => switch (t) {
  InkTool.fountain => l.toolFountain,
  InkTool.pen => l.toolPen,
  InkTool.pencil => l.toolPencil,
  InkTool.brush => l.toolBrush,
  InkTool.highlighter => l.toolHighlighter,
  InkTool.eraser => l.toolEraser,
  InkTool.lasso => l.toolLasso,
  InkTool.shape => l.toolShape,
};

/// The "Stylet" palette: favorites, tools, thickness, opacity, colors, undo.
/// With a lasso selection, its colors and delete come first.
class StylusPalette extends ConsumerWidget {
  const StylusPalette({super.key, required this.ink});

  final InkController ink;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(inkSettingsProvider);
    final n = ref.read(inkSettingsProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final pen = s.current;

    Widget dot(String key, Color c, bool on, VoidCallback onTap) => InkWell(
      key: Key(key),
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: CircleAvatar(
          radius: 14,
          backgroundColor: on ? scheme.primary : Colors.transparent,
          child: CircleAvatar(
            radius: 11,
            backgroundColor: Colors.black12,
            child: CircleAvatar(radius: 10, backgroundColor: c),
          ),
        ),
      ),
    );

    return ListenableBuilder(
      listenable: ink,
      builder: (context, _) => sheetSections(const Key('stylusPalette'), [
        if (ink.selection.isNotEmpty)
          SheetSection(l.secSelection, [
            for (final c in SdColors.inks) dot('lassoColor-${_hex(c)}', c, false, () => ink.recolorSelection(c)),
            IconButton(
              key: const Key('lassoDelete'),
              tooltip: l.deleteSelection,
              icon: const Icon(LucideIcons.trash2),
              onPressed: ink.deleteSelection,
            ),
          ]),
        SheetSection(l.secTools, [
          for (final t in paletteTools)
            IconButton(
              key: Key('tool-${t.name}'),
              tooltip: toolName(l, t),
              isSelected: s.tool == t,
              style: IconButton.styleFrom(backgroundColor: s.tool == t ? scheme.primaryContainer : null),
              icon: Icon(_icons[t], color: t == InkTool.eraser || t == InkTool.lasso ? null : s.pens[t]!.color),
              onPressed: () {
                n.selectTool(t);
                if (t != InkTool.lasso) ink.clearSelection();
              },
            ),
          IconButton(
            key: const Key('inkUndo'),
            tooltip: l.undo,
            icon: const Icon(LucideIcons.undo2),
            onPressed: ink.canUndo ? ink.undo : null,
          ),
          IconButton(
            key: const Key('inkRedo'),
            tooltip: l.redo,
            icon: const Icon(LucideIcons.redo2),
            onPressed: ink.canRedo ? ink.redo : null,
          ),
        ]),
        SheetSection(l.secStroke, [
          Tooltip(
            message: l.inkWidth,
            child: SizedBox(
              width: 150,
              child: Slider(
                key: const Key('inkWidth'),
                min: 1,
                max: 40,
                value: pen.width.clamp(1, 40),
                label: pen.width.round().toString(),
                onChanged: (v) => n.updateCurrent(width: v),
              ),
            ),
          ),
          Tooltip(
            message: l.inkOpacity,
            child: SizedBox(
              width: 150,
              child: Slider(
                key: const Key('inkOpacity'),
                min: 0.1,
                max: 1,
                value: pen.opacity.clamp(0.1, 1),
                onChanged: (v) => n.updateCurrent(opacity: v),
              ),
            ),
          ),
        ]),
        SheetSection(l.secColor, [
          for (final c in SdColors.inks) dot('inkColor-${_hex(c)}', c, pen.color == c, () => n.updateCurrent(color: c)),
          IconButton(
            key: const Key('inkColor-custom'),
            tooltip: l.colorCustom,
            icon: const Icon(LucideIcons.pipette),
            onPressed: () async {
              var picked = pen.color;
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
              if (ok) n.updateCurrent(color: picked);
            },
          ),
        ]),
        SheetSection(l.secRuler, [
          IconButton(
            key: const Key('tool-ruler'),
            tooltip: l.toolRuler,
            style: IconButton.styleFrom(backgroundColor: s.rulerOn ? scheme.primaryContainer : null),
            icon: const Icon(LucideIcons.ruler),
            onPressed: n.toggleRuler,
          ),
          IconButton(
            key: const Key('pinTool'),
            tooltip: l.pinTool,
            icon: const Icon(LucideIcons.pin),
            onPressed: n.pin,
          ),
          for (final (i, f) in s.favorites.indexed)
            GestureDetector(
              key: Key('fav-$i'),
              onLongPress: () => n.unpin(i),
              child: IconButton(
                tooltip: '${toolName(l, f.tool)} · ${l.unpinTool}',
                icon: Icon(_icons[f.tool], color: f.color),
                onPressed: () => n.applyFavorite(i),
              ),
            ),
        ]),
      ]),
    );
  }
}
