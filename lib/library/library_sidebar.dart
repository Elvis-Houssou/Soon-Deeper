import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/taxonomy_repository.dart';
import '../l10n/app_localizations.dart';
import '../verses/verse_parser.dart';
import '../verses/verse_ref.dart';
import 'library_controller.dart';

/// Categories, themes, speakers, verses and bookmarks, each with counts.
class LibrarySidebar extends ConsumerWidget {
  const LibrarySidebar({super.key, this.inDrawer = false});

  final bool inDrawer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final filter = ref.watch(libraryFilterProvider);
    final notifier = ref.read(libraryFilterProvider.notifier);
    final cats = ref.watch(categoryTreeProvider).value ?? const [];
    final themes = ref.watch(themeTreeProvider).value ?? const [];
    final speakers = ref.watch(speakersProvider).value ?? const [];
    final verses = ref.watch(verseIndexProvider).value ?? const [];
    final marks = ref.watch(bookmarksProvider).value ?? const [];

    void pick(NoteFilter f, String? title) {
      notifier.select(f, title: title);
      if (inDrawer) Navigator.of(context).pop();
    }

    Widget item(String label, int? count, bool on, VoidCallback onTap, {int depth = 0, IconData? icon}) =>
        _Item(label: label, count: count, selected: on, onTap: onTap, depth: depth, icon: icon);

    List<Widget> tree(List<TreeNode> nodes, String? selectedId, NoteFilter Function(String id) make, [int depth = 0]) =>
        [
          for (final n in nodes) ...[
            item(n.name, n.noteCount, selectedId == n.id, () => pick(make(n.id), n.name), depth: depth),
            ...tree(n.children, selectedId, make, depth + 1),
          ],
        ];

    return Container(
      color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF0E1A3A) : const Color(0xFFF3F7FA),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 24),
          children: [
            const Padding(padding: EdgeInsets.fromLTRB(10, 0, 10, 8), child: _Wordmark()),
            item(l.allNotes, null, filter.isEmpty, () => pick(const NoteFilter(), null), icon: LucideIcons.notebookText),
            if (cats.isNotEmpty) ...[
              _Header(l.categories),
              ...tree(cats, filter.categoryId, (id) => NoteFilter(categoryId: id)),
            ],
            if (themes.isNotEmpty) ...[
              _Header(l.themes),
              ...tree(themes, filter.themeId, (id) => NoteFilter(themeId: id)),
            ],
            if (speakers.isNotEmpty) ...[
              _Header(l.speakers),
              for (final s in speakers)
                item(s.name, s.noteCount, filter.speakerId == s.id, () => pick(NoteFilter(speakerId: s.id), s.name)),
            ],
            if (verses.isNotEmpty) ...[
              _Header(l.verses),
              for (final v in verses)
                () {
                  final label = formatVerseRef(VerseRef(v.book, v.chapter), lang);
                  return item(
                    label,
                    v.noteCount,
                    filter.verseBook == v.book && filter.verseChapter == v.chapter,
                    () => pick(NoteFilter(verseBook: v.book, verseChapter: v.chapter), label),
                  );
                }(),
            ],
            if (marks.isNotEmpty) ...[
              _Header(l.bookmarks),
              item(
                l.bookmarks,
                marks.map((m) => m.noteId).toSet().length,
                filter.bookmarkedOnly,
                () => pick(const NoteFilter(bookmarkedOnly: true), l.bookmarks),
                icon: LucideIcons.bookmark,
              ),
            ],
            const Divider(height: 32),
            item(l.trash, null, false, () {
              if (inDrawer) Navigator.of(context).pop();
              context.push('/trash');
            }, icon: LucideIcons.trash2),
          ],
        ),
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.onSurface;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'soon',
          style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w300, fontSize: 11, letterSpacing: 4, color: c),
        ),
        Text(
          'deeper',
          style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w300, fontSize: 22, color: c),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 18, 10, 6),
    child: Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall
          ?.copyWith(letterSpacing: 1.6, color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}

class _Item extends StatelessWidget {
  const _Item({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.depth = 0,
    this.icon,
  });

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;
  final int depth;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = selected ? (dark ? scheme.primary : const Color(0xFF0B1530)) : Colors.transparent;
    final fg = selected ? (dark ? scheme.onPrimary : Colors.white) : scheme.onSurface;
    return Padding(
      padding: EdgeInsets.only(left: 12.0 * depth, bottom: 2),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 8)],
                Expanded(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: fg, fontSize: 13.5),
                  ),
                ),
                if (count != null) Text('$count', style: TextStyle(color: fg.withValues(alpha: .7), fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
