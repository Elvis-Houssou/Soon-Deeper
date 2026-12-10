import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/providers.dart';
import '../export/export_screen.dart';
import '../l10n/app_localizations.dart';
import 'library_controller.dart';
import 'library_sidebar.dart';
import 'note_card.dart';

/// Below this width the sidebar becomes a drawer and the grid a list.
const wideLayout = 840.0;

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final wide = MediaQuery.sizeOf(context).width >= wideLayout;
    final filter = ref.watch(libraryFilterProvider);
    final title = ref.read(libraryFilterProvider.notifier).title ?? l.libraryTitle;
    final notes = ref.watch(libraryNotesProvider);

    final body = notes.when(
      loading: () => const SizedBox.shrink(),
      error: (e, _) => Center(child: Text('$e')),
      data: (list) {
        if (list.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                filter.isEmpty ? l.emptyLibrary : l.noNotesHere,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          );
        }
        return wide
            ? GridView.builder(
                padding: const EdgeInsets.all(20),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 280,
                  mainAxisExtent: 190,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: list.length,
                itemBuilder: (_, i) => NoteCard(list[i]),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) => NoteCard(list[i]),
              );
      },
    );

    final scaffold = Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.transparent,
        actions: [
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
          IconButton(tooltip: l.search, icon: const Icon(LucideIcons.search), onPressed: () => context.push('/search')),
          IconButton(
            tooltip: l.settings,
            icon: const Icon(LucideIcons.settings2),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      drawer: wide ? null : const Drawer(child: LibrarySidebar(inDrawer: true)),
      body: body,
      floatingActionButton: FloatingActionButton(
        key: const Key('newNote'),
        tooltip: l.newNote,
        onPressed: () async {
          final paper = ref.read(settingsProvider).defaultPaper;
          final id = await ref.read(noteRepositoryProvider).createNote(paper: paper);
          if (context.mounted) context.push('/note/$id', extra: true);
        },
        child: const Icon(LucideIcons.plus),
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
