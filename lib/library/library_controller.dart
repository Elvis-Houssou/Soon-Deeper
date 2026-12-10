import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/providers.dart';
import '../data/bookmark_repository.dart';
import '../data/models.dart';
import '../data/taxonomy_repository.dart';
import '../data/verse_index_repository.dart';

/// Current library filter. [LibraryFilterNotifier.title] names it for the
/// app bar (null = "My notes").
final libraryFilterProvider = NotifierProvider<LibraryFilterNotifier, NoteFilter>(LibraryFilterNotifier.new);

class LibraryFilterNotifier extends Notifier<NoteFilter> {
  String? title;

  @override
  NoteFilter build() => const NoteFilter();

  void select(NoteFilter filter, {String? title}) {
    this.title = title;
    state = filter;
  }

  void clear() => select(const NoteFilter());
}

final libraryNotesProvider = StreamProvider<List<NoteSummary>>(
  (ref) => ref.watch(noteRepositoryProvider).watchNotes(ref.watch(libraryFilterProvider)),
);

final categoryTreeProvider = StreamProvider<List<TreeNode>>(
  (ref) => ref.watch(taxonomyRepositoryProvider).watchCategoryTree(),
);

final themeTreeProvider = StreamProvider<List<TreeNode>>(
  (ref) => ref.watch(taxonomyRepositoryProvider).watchThemeTree(),
);

final speakersProvider = StreamProvider<List<SpeakerCount>>(
  (ref) => ref.watch(taxonomyRepositoryProvider).watchSpeakers(),
);

final verseIndexProvider = StreamProvider<List<VerseIndexEntry>>(
  (ref) => ref.watch(verseIndexRepositoryProvider).watchVerseIndex(),
);

final bookmarksProvider = StreamProvider<List<BookmarkEntry>>(
  (ref) => ref.watch(bookmarkRepositoryProvider).watchBookmarks(),
);
