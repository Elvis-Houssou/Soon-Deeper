import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/logo.dart';
import '../app/theme.dart';
import '../data/models.dart';
import '../data/taxonomy_repository.dart';
import '../l10n/app_localizations.dart';
import '../verses/verse_parser.dart';
import '../verses/verse_ref.dart';
import 'library_controller.dart';

/// Categories, themes, speakers, verses and bookmarks, each with counts.
/// Category and theme trees fold; the branch holding the selection starts open.
class LibrarySidebar extends ConsumerStatefulWidget {
  const LibrarySidebar({super.key, this.inDrawer = false, this.scrollController});

  /// In a drawer or sheet: picking closes it.
  final bool inDrawer;

  /// Set when hosted in a draggable sheet (transparent background).
  final ScrollController? scrollController;

  @override
  ConsumerState<LibrarySidebar> createState() => _LibrarySidebarState();
}

class _LibrarySidebarState extends ConsumerState<LibrarySidebar> {
  /// Folded state the user chose; absent = open only if it holds the selection.
  final _open = <String, bool>{};

  @override
  Widget build(BuildContext context) {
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
      if (widget.inDrawer) Navigator.of(context).pop();
    }

    Widget item(String label, int? count, bool on, VoidCallback onTap, {int depth = 0, IconData? icon}) =>
        _Item(label: label, count: count, selected: on, onTap: onTap, depth: depth, icon: icon);

    bool holds(TreeNode n, String? id) => id != null && (n.id == id || n.children.any((c) => holds(c, id)));

    List<Widget> tree(List<TreeNode> nodes, String? selectedId, NoteFilter Function(String id) make, [int depth = 0]) =>
        [
          for (final n in nodes) ...[
            if (n.children.isEmpty)
              item(n.name, n.noteCount, selectedId == n.id, () => pick(make(n.id), n.name), depth: depth)
            else ...[
              _Item(
                label: n.name,
                count: n.noteCount,
                selected: selectedId == n.id,
                onTap: () => pick(make(n.id), n.name),
                depth: depth,
                expanded: _open[n.id] ?? holds(n, selectedId),
                onToggle: () => setState(() => _open[n.id] = !(_open[n.id] ?? holds(n, selectedId))),
              ),
              AnimatedSize(
                duration: sdDur(context, SdMotion.base),
                curve: SdMotion.enter,
                alignment: Alignment.topCenter,
                child: (_open[n.id] ?? holds(n, selectedId))
                    ? Column(children: tree(n.children, selectedId, make, depth + 1))
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ],
        ];

    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: widget.scrollController != null
          ? Colors.transparent
          : (dark ? const Color(0xFF0E1A3A) : const Color(0xFFF3F7FA)),
      child: SafeArea(
        child: ListView(
          controller: widget.scrollController,
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 24),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(10, 0, 10, 8),
              child: Align(alignment: Alignment.centerLeft, child: SdLogo(wordmark: true)),
            ),
            item(
              l.allNotes,
              null,
              filter.isEmpty,
              () => pick(const NoteFilter(), null),
              icon: LucideIcons.notebookText,
            ),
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
              if (widget.inDrawer) Navigator.of(context).pop();
              context.push('/trash');
            }, icon: LucideIcons.trash2),
          ],
        ),
      ),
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
    this.expanded,
    this.onToggle,
  });

  /// Set for a node with children: shows a chevron that folds it.
  final bool? expanded;
  final VoidCallback? onToggle;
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
                if (onToggle != null)
                  InkResponse(
                    onTap: onToggle,
                    radius: 18,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: AnimatedRotation(
                        turns: expanded! ? .25 : 0,
                        duration: sdDur(context, SdMotion.base),
                        curve: SdMotion.enter,
                        child: Icon(LucideIcons.chevronRight, size: 16, color: fg),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
