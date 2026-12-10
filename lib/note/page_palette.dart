import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../app/settings.dart';
import '../app/theme.dart';
import '../data/models.dart';
import '../insert/insert_palette.dart';
import '../l10n/app_localizations.dart';
import 'paper_background.dart';

String paperName(AppLocalizations l, Paper p) => switch (p) {
  Paper.blank => l.paperBlank,
  Paper.grid => l.paperGrid,
  Paper.lined => l.paperLined,
  Paper.dotted => l.paperDotted,
  Paper.parchment => l.paperParchment,
  Paper.abyss => l.paperAbyss,
  Paper.dawn => l.paperDawn,
  Paper.photo => l.paperPhoto,
  Paper.color => l.paperColor,
};

const _brand = [
  SdColors.foam, SdColors.abyss, SdColors.deep, SdColors.teal, SdColors.aqua, //
  SdColors.coral, SdColors.saffron, SdColors.sage, SdColors.lilac, SdColors.blue,
];

/// The "Page" palette: nine backgrounds for this note.
class PagePalette extends ConsumerWidget {
  const PagePalette({super.key, required this.note, required this.onChanged});

  final NoteDetail note;

  /// The background was saved: reload the note.
  final VoidCallback onChanged;

  Future<void> _pick(BuildContext context, WidgetRef ref, Paper p) async {
    final repo = ref.read(noteRepositoryProvider);
    switch (p) {
      case Paper.photo:
        final path = await ref.read(pickImageProvider)(context);
        if (path == null) return;
        final name = await ref.read(imageStoreProvider).importFile(path);
        await repo.setPaper(note.id, p, photo: name);
      case Paper.color:
        var picked = note.paperColor ?? SdColors.foam;
        final ok = await ColorPicker(
          color: picked,
          enableShadesSelection: false,
          pickersEnabled: const {
            ColorPickerType.custom: true,
            ColorPickerType.wheel: true,
            ColorPickerType.primary: false,
            ColorPickerType.accent: false,
          },
          customColorSwatchesAndNames: {for (final c in _brand) ColorTools.createPrimarySwatch(c): ''},
          onColorChanged: (c) => picked = c,
        ).showPickerDialog(context);
        if (!ok) return;
        await repo.setPaper(note.id, p, color: picked);
      default:
        await repo.setPaper(note.id, p);
    }
    onChanged();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    final store = ref.read(imageStoreProvider);
    return SingleChildScrollView(
      key: const Key('pagePalette'),
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          for (final p in Paper.values)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Tooltip(
                message: paperName(l, p),
                child: InkWell(
                  key: Key('paper-${p.name}'),
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _pick(context, ref, p),
                  child: Container(
                    width: 44,
                    height: 44,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: note.paper == p ? accent : Theme.of(context).colorScheme.outlineVariant,
                        width: note.paper == p ? 3 : 1,
                      ),
                    ),
                    child: switch (p) {
                      Paper.photo when note.paperPhoto == null => const Icon(LucideIcons.imagePlus),
                      Paper.color when note.paperColor == null => const Icon(LucideIcons.palette),
                      _ => PaperBackground(
                        paper: p,
                        color: note.paperColor,
                        photo: note.paperPhoto,
                        store: store,
                        child: const SizedBox.expand(),
                      ),
                    },
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
