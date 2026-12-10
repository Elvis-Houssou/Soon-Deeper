import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:super_editor/super_editor.dart';

import '../app/providers.dart';
import '../data/models.dart';
import '../l10n/app_localizations.dart';
import '../library/library_controller.dart';
import '../verses/verse_parser.dart';
import '../verses/verse_ref.dart';
import '../verses/verse_style.dart';
import '../verses/verse_view.dart';
import 'quick_styles.dart';
import 'verse_block.dart';

/// Settings of the selected verse block (mockup §1, right panel): style
/// gallery and actions. A right column on wide screens, a bottom sheet on phones.
class ElementPanel extends ConsumerStatefulWidget {
  const ElementPanel({super.key, required this.editor, required this.nodeId, this.onDone, this.onFloat});

  /// « Placer librement sur la page »: the note lifts the verse out of the text.
  final VoidCallback? onFloat;

  final Editor editor;
  final String nodeId;

  /// Called after an action that ends the panel's job (bottom sheet closes).
  final VoidCallback? onDone;

  @override
  ConsumerState<ElementPanel> createState() => _ElementPanelState();
}

class _ElementPanelState extends ConsumerState<ElementPanel> {
  MutableDocument get _doc => widget.editor.context.document;

  void _docChanged(_) {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _doc.addListener(_docChanged);
  }

  @override
  void dispose() {
    _doc.removeListener(_docChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final node = _doc.getNodeById(widget.nodeId);
    if (node == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final custom = ref.watch(customVerseStylesProvider).value ?? const <VerseStyle>[];
    final defaultId = ref.watch(settingsProvider.select((s) => s.defaultVerseStyleId));
    final current = resolveVerseStyle(node.getMetadataValue('styleId') as String?, custom, defaultId);
    final verseRef = verseRefOf(node);
    final label = verseRef == null
        ? (node.getMetadataValue('refText') as String? ?? '')
        : formatVerseRef(verseRef, lang);
    final heading = theme.textTheme.labelSmall?.copyWith(letterSpacing: 1.4, fontWeight: FontWeight.w700);

    Widget action(String key, IconData icon, String text, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: OutlinedButton.icon(
        key: Key(key),
        style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft, minimumSize: const Size.fromHeight(40)),
        icon: Icon(icon, size: 18),
        label: Text(text),
        onPressed: onTap,
      ),
    );

    return Material(
      key: const Key('elementPanel'),
      color: theme.colorScheme.surfaceContainerLowest,
      // Not a ListView: every action is built, so it can be scrolled to.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.verseStyle.toUpperCase(), style: heading),
            if (label.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(l.verseDetected(label), style: theme.textTheme.bodySmall),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in [...builtinVerseStyles, ...custom])
                  _Thumb(
                    style: s,
                    selected: s.id == current.id,
                    onTap: () => setVerseStyle(widget.editor, widget.nodeId, s.id),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text(l.verseSizePlace.toUpperCase(), style: heading),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(l.verseTextSize, style: theme.textTheme.bodySmall),
                Expanded(
                  child: Slider(
                    key: const Key('verseScale'),
                    min: .7,
                    max: 1.6,
                    divisions: 9,
                    value: ((node.getMetadataValue('verseScale') as num?)?.toDouble() ?? 1).clamp(.7, 1.6),
                    label: '${(((node.getMetadataValue('verseScale') as num?) ?? 1) * 100).round()} %',
                    onChanged: (v) => setVerseLayout(widget.editor, widget.nodeId, scale: v),
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (w, label) in [(.5, '½'), (.75, '¾'), (1.0, l.verseWidthFull)])
                  ChoiceChip(
                    key: Key('verseWidth-${(w * 100).round()}'),
                    label: Text(label),
                    selected: ((node.getMetadataValue('verseWidth') as num?) ?? 1) == w,
                    onSelected: (_) => setVerseLayout(widget.editor, widget.nodeId, width: w),
                  ),
                const SizedBox(width: 8),
                for (final (a, icon) in [
                  ('start', LucideIcons.alignLeft),
                  ('center', LucideIcons.alignCenter),
                  ('end', LucideIcons.alignRight),
                ])
                  ChoiceChip(
                    key: Key('verseAlign-$a'),
                    showCheckmark: false,
                    label: Icon(icon, size: 18),
                    selected: (node.getMetadataValue('verseAlign') ?? 'start') == a,
                    onSelected: (_) => setVerseLayout(widget.editor, widget.nodeId, align: a),
                  ),
              ],
            ),
            if (widget.onFloat != null) ...[
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                key: const Key('verseFloat'),
                icon: const Icon(LucideIcons.move, size: 18),
                label: Text(l.verseFloat),
                onPressed: widget.onFloat,
              ),
            ],
            const SizedBox(height: 16),
            action(
              'applyToAll',
              LucideIcons.repeat,
              l.applyToAllVerses,
              () => applyVerseStyleToAll(widget.editor, current.id),
            ),
            action(
              'makeDefault',
              LucideIcons.star,
              l.useAsDefault,
              () => ref.read(settingsProvider.notifier).setDefaultVerseStyle(current.id),
            ),
            action('saveAsStyle', LucideIcons.save, l.saveAsStyle, () => context.push('/styles/new', extra: current)),
            if (verseRef != null)
              action(
                'seeNotesWithPassage',
                LucideIcons.link,
                l.seeNotesWith(formatVerseRef(VerseRef(verseRef.book, verseRef.chapter), lang)),
                () {
                  ref
                      .read(libraryFilterProvider.notifier)
                      .select(
                        NoteFilter(verseBook: verseRef.book, verseChapter: verseRef.chapter),
                        title: formatVerseRef(VerseRef(verseRef.book, verseRef.chapter), lang),
                      );
                  widget.onDone?.call();
                  context.go('/');
                },
              ),
            action('unverse', LucideIcons.removeFormatting, l.removeVerseStyle, () {
              unverse(widget.editor, widget.nodeId);
              widget.onDone?.call();
            }),
          ],
        ),
      ),
    );
  }
}

/// A small live preview of a style in the gallery.
class _Thumb extends StatelessWidget {
  const _Thumb({required this.style, required this.selected, required this.onTap});

  final VerseStyle style;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      key: Key('style-${style.id}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 116,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? scheme.primary : scheme.outlineVariant, width: selected ? 2 : 1),
        ),
        child: Column(
          children: [
            SizedBox(
              height: 60,
              child: IgnorePointer(
                child: FittedBox(
                  child: SizedBox(
                    width: 240,
                    child: VerseView(style: style, refLabel: 'Ps 23:1', text: 'L’Éternel est mon berger'),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              style.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}
