import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app/logo.dart';
import '../app/providers.dart';
import '../app/theme.dart';
import '../backup/file_io.dart';
import '../data/models.dart';
import '../export/export_screen.dart';
import '../l10n/app_localizations.dart';
import 'category_chips.dart';
import 'library_controller.dart';
import 'library_sidebar.dart';
import 'note_card.dart';

/// Below this width the sidebar becomes category chips and a browse sheet.
const wideLayout = 840.0;

String _filterKey(NoteFilter f) =>
    '${f.categoryId}|${f.themeId}|${f.speakerId}|${f.verseBook}|${f.verseChapter}|${f.bookmarkedOnly}';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= wideLayout;
    final filter = ref.watch(libraryFilterProvider);
    final title = ref.read(libraryFilterProvider.notifier).title ?? l.libraryTitle;
    ref.listen(unfinishedSaveProvider, (_, next) {
      if (next.value case final name?) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.unfinishedSave(name))));
      }
    });
    final notes = ref.watch(libraryNotesProvider);
    final count = notes.value?.length;

    final body = notes.when(
      loading: () => const SizedBox.shrink(),
      error: (e, _) => Center(child: Text('$e')),
      data: (list) => list.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  filter.isEmpty ? l.emptyLibrary : l.noNotesHere,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 280,
                mainAxisExtent: 168,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: list.length,
              itemBuilder: (_, i) => NoteCard(list[i], key: ValueKey(list[i].id), index: i),
            ),
    );

    final dark = theme.brightness == Brightness.dark;
    final scaffold = Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
              child: Row(
                children: [
                  if (!wide) const SdLogo(wordmark: true, size: 26),
                  const Spacer(),
                  IconButton(
                    key: const Key('exportNotebook'),
                    tooltip: l.exportNotebook,
                    icon: const Icon(LucideIcons.fileDown),
                    onPressed: switch (notes.value) {
                      final list? when list.isNotEmpty => () => context.push(
                        '/export',
                        extra: ExportRequest(noteIds: [for (final n in list) n.id], title: title),
                      ),
                      _ => null,
                    },
                  ),
                  IconButton(
                    tooltip: l.search,
                    icon: const Icon(LucideIcons.search),
                    onPressed: () => context.push('/search'),
                  ),
                  IconButton(
                    tooltip: l.settings,
                    icon: const Icon(LucideIcons.settings2),
                    onPressed: () => context.push('/settings'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 32,
                        fontWeight: FontWeight.w500,
                        height: 1.1,
                      ),
                    ),
                  ),
                  if (count != null && count > 0)
                    Text(
                      '$count',
                      style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                ],
              ),
            ),
            if (!wide) const CategoryChips() else const SizedBox(height: 12),
            Expanded(
              child: AnimatedSwitcher(
                duration: sdDur(context, SdMotion.base),
                switchInCurve: SdMotion.enter,
                child: KeyedSubtree(key: ValueKey(_filterKey(filter)), child: body),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('newNote'),
        tooltip: l.newNote,
        backgroundColor: dark ? SdColors.aqua : SdColors.abyss,
        foregroundColor: dark ? SdColors.abyss : SdColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: const Icon(LucideIcons.penLine),
        label: Text(l.newNote, style: const TextStyle(fontWeight: FontWeight.w600)),
        onPressed: () async {
          final paper = ref.read(settingsProvider).defaultPaper;
          final id = await ref.read(noteRepositoryProvider).createNote(paper: paper);
          if (context.mounted) context.push('/note/$id', extra: true);
        },
      ),
    );

    if (!wide) return scaffold;
    // Material gives the sidebar text styles outside the Scaffold.
    return Material(
      child: Row(
        children: [
          const SizedBox(width: 260, child: LibrarySidebar()),
          Expanded(child: scaffold),
        ],
      ),
    );
  }
}
