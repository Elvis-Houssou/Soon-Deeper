import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../app/settings.dart';
import '../app/theme.dart';
import '../editor/text_palette.dart' show paletteColors;
import '../l10n/app_localizations.dart';
import '../note/paper_background.dart';
import 'verse_parser.dart';
import 'verse_ref.dart';
import 'verse_style.dart';
import 'verse_view.dart';

const creatorFonts = ['Manrope', 'Playfair Display', 'Cormorant Garamond', 'Caveat', 'Kalam', 'Outfit', 'Space Mono'];
const creatorIcons = ['', '📖', '🕊', '✝', '🔥', '👑'];

String _hex(Color c) => c.toARGB32().toRadixString(16).substring(2).toUpperCase();

/// "Créer mon style" (mockup §5): settings with a live preview. Opened from a
/// built-in (or nothing), it saves a new custom style; opened from a custom
/// style, it updates it.
class StyleCreatorScreen extends ConsumerStatefulWidget {
  const StyleCreatorScreen({super.key, this.initial, this.editing = false});

  final VerseStyle? initial;

  /// [initial] is a custom style being edited (saved in place).
  final bool editing;

  @override
  ConsumerState<StyleCreatorScreen> createState() => _StyleCreatorScreenState();
}

class _StyleCreatorScreenState extends ConsumerState<StyleCreatorScreen> {
  late VerseStyle _style;
  final _name = TextEditingController();
  bool _makeDefault = false;

  @override
  void initState() {
    super.initState();
    final base = widget.initial ?? builtinVerseStyles.first;
    _style = widget.editing ? base : base.copyWith(id: '', builtin: () => null);
    _name.text = widget.editing ? base.name : '';
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _set(VerseStyle s) => setState(() => _style = s);

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final name = _name.text.trim().isEmpty ? l.defaultStyleName : _name.text.trim();
    final id = await ref.read(verseStyleRepositoryProvider).saveStyle(_style.copyWith(name: name));
    if (_makeDefault) await ref.read(settingsProvider.notifier).setDefaultVerseStyle(id);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = _style;
    final lang = Localizations.localeOf(context).languageCode;
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final heading = Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.8);

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text(text.toUpperCase(), style: heading),
    );
    Widget choices<T>(Map<T, String> options, T current, void Function(T) onPick) => Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final e in options.entries)
          ChoiceChip(label: Text(e.value), selected: e.key == current, onSelected: (_) => onPick(e.key)),
      ],
    );

    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        label(l.startFrom),
        choices(
          {
            VerseBase.highlight: l.baseHighlight,
            VerseBase.card: l.baseCard,
            VerseBase.bubble: l.baseBubble,
            VerseBase.frame: l.baseFrame,
            VerseBase.plain: l.basePlain,
          },
          s.base,
          (v) => _set(s.copyWith(base: v)),
        ),
        label(l.verseFont),
        DropdownButton<String>(
          isExpanded: true,
          value: creatorFonts.contains(s.font) ? s.font : null,
          items: [
            for (final f in creatorFonts)
              DropdownMenuItem(
                value: f,
                child: Text(f, style: TextStyle(fontFamily: f)),
              ),
          ],
          onChanged: (f) => _set(s.copyWith(font: f)),
        ),
        label(l.sizeLabel(s.size.round())),
        Slider(
          min: 12,
          max: 30,
          divisions: 18,
          value: s.size.clamp(12, 30),
          onChanged: (v) => _set(s.copyWith(size: v)),
        ),
        label(l.mainColor),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in paletteColors)
              InkWell(
                key: Key('color-${_hex(c)}'),
                customBorder: const CircleBorder(),
                onTap: () => _set(s.copyWith(color: c)),
                child: CircleAvatar(
                  radius: 15,
                  backgroundColor: s.color == c ? SdColors.abyss : Colors.transparent,
                  child: CircleAvatar(radius: 12, backgroundColor: c),
                ),
              ),
            IconButton(
              key: const Key('color-custom'),
              tooltip: l.colorCustom,
              icon: const Icon(LucideIcons.pipette),
              onPressed: () async {
                var picked = s.color;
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
                if (ok) _set(_style.copyWith(color: picked));
              },
            ),
          ],
        ),
        label(l.reference),
        choices(
          {RefPosition.top: l.refTop, RefPosition.bottom: l.refBottom, RefPosition.badge: l.refBadge},
          s.refPosition,
          (v) => _set(s.copyWith(refPosition: v)),
        ),
        label(l.alignment),
        choices(
          {TextAlign.left: l.alignLeft, TextAlign.center: l.alignCenter},
          s.align,
          (v) => _set(s.copyWith(align: v)),
        ),
        label(l.iconLabel),
        choices(
          {for (final i in creatorIcons) i: i.isEmpty ? l.colorNone : i},
          s.icon,
          (v) => _set(s.copyWith(icon: v)),
        ),
        label(l.effects),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (fx, name) in [
              (VerseEffect.italic, l.italic),
              (VerseEffect.shadow, l.effectShadow),
              (VerseEffect.tilt, l.fxTilt),
              (VerseEffect.glow, l.effectGlow),
            ])
              FilterChip(
                label: Text(name),
                selected: s.effects.contains(fx),
                onSelected: (on) => _set(s.copyWith(effects: on ? {...s.effects, fx} : ({...s.effects}..remove(fx)))),
              ),
          ],
        ),
        label(l.styleName),
        TextField(
          key: const Key('styleName'),
          controller: _name,
          decoration: InputDecoration(hintText: l.defaultStyleName, border: const OutlineInputBorder()),
        ),
        CheckboxListTile(
          key: const Key('styleDefault'),
          contentPadding: EdgeInsets.zero,
          value: _makeDefault,
          title: Text(l.useAsDefault),
          onChanged: (v) => setState(() => _makeDefault = v ?? false),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          key: const Key('saveStyle'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          icon: const Icon(LucideIcons.save),
          label: Text(l.save),
          onPressed: _save,
        ),
        const SizedBox(height: 24),
      ],
    );

    final previewBox = KeyedSubtree(
      key: const Key('stylePreview'),
      child: PaperBackground(
        paper: Paper.grid,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: VerseView(
                style: s,
                refLabel: formatVerseRef(const VerseRef('PHP', 4, 7), lang),
                text: l.sampleVerse,
              ),
            ),
          ),
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l.styleCreator)),
      body: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 340,
                  child: SingleChildScrollView(padding: const EdgeInsets.all(18), child: controls),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: previewBox),
              ],
            )
          : SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(height: 260, child: previewBox),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: controls),
                ],
              ),
            ),
    );
  }
}

/// Réglages → Mes styles de versets: default style, custom styles to edit or delete.
class VerseStylesScreen extends ConsumerWidget {
  const VerseStylesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final custom = ref.watch(customVerseStylesProvider).value ?? const <VerseStyle>[];
    final defaultId = ref.watch(settingsProvider.select((s) => s.defaultVerseStyleId));
    final all = [...builtinVerseStyles, ...custom];
    return Scaffold(
      appBar: AppBar(title: Text(l.myVerseStyles)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('newStyle'),
        onPressed: () => context.push('/styles/new'),
        icon: const Icon(LucideIcons.plus),
        label: Text(l.newStyle),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          ListTile(
            title: Text(l.defaultVerseStyle),
            trailing: DropdownButton<String>(
              key: const Key('defaultStylePicker'),
              value: resolveVerseStyle(defaultId, custom, defaultVerseStyleId).id,
              items: [for (final s in all) DropdownMenuItem(value: s.id, child: Text(s.name))],
              onChanged: (id) => ref.read(settingsProvider.notifier).setDefaultVerseStyle(id!),
            ),
          ),
          const Divider(),
          if (custom.isEmpty) ListTile(title: Text(l.noCustomStyles)),
          for (final (i, s) in custom.indexed)
            ListTile(
              title: Text(s.name),
              subtitle: SizedBox(
                height: 64,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    child: SizedBox(
                      width: 300,
                      child: VerseView(style: s, refLabel: 'Ps 23:1', text: 'L’Éternel est mon berger'),
                    ),
                  ),
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    key: Key('editStyle-$i'),
                    tooltip: l.edit,
                    icon: const Icon(LucideIcons.penLine),
                    onPressed: () => context.push('/styles/${s.id}'),
                  ),
                  IconButton(
                    key: Key('deleteStyle-$i'),
                    tooltip: l.delete,
                    icon: const Icon(LucideIcons.trash2),
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (d) => AlertDialog(
                          content: Text(l.deleteStyleConfirm(s.name)),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(d, false), child: Text(l.cancel)),
                            TextButton(
                              key: const Key('confirmDelete'),
                              onPressed: () => Navigator.pop(d, true),
                              child: Text(l.delete),
                            ),
                          ],
                        ),
                      );
                      if (ok == true) await ref.read(deleteVerseStyleProvider)(s.id);
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// /styles/:id — waits for the custom style, then edits it.
class EditStyleRoute extends ConsumerWidget {
  const EditStyleRoute({super.key, required this.styleId});

  final String styleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final found = ref.watch(customVerseStylesProvider).value?.where((s) => s.id == styleId).firstOrNull;
    return found == null ? Scaffold(appBar: AppBar()) : StyleCreatorScreen(initial: found, editing: true);
  }
}
