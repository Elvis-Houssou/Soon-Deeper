import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/bookmark_repository.dart';
import '../data/database.dart';
import '../data/image_store.dart';
import '../data/note_repository.dart';
import '../data/taxonomy_repository.dart';
import '../data/verse_index_repository.dart';
import '../data/verse_style_repository.dart';
import '../verses/verse_style.dart';
import 'settings.dart';

export 'settings.dart' show settingsProvider;

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});

/// Overridden at startup (main) with the app support folder, and in tests.
final imageStoreProvider = Provider<ImageStore>((ref) => throw UnimplementedError('imageStoreProvider'));

final noteRepositoryProvider = Provider((ref) => NoteRepository(ref.watch(databaseProvider)));

final taxonomyRepositoryProvider = Provider((ref) => TaxonomyRepository(ref.watch(databaseProvider)));

final verseIndexRepositoryProvider = Provider((ref) => VerseIndexRepository(ref.watch(databaseProvider)));

final bookmarkRepositoryProvider = Provider((ref) => BookmarkRepository(ref.watch(databaseProvider)));

final verseStyleRepositoryProvider = Provider((ref) => VerseStyleRepository(ref.watch(databaseProvider)));

final customVerseStylesProvider = StreamProvider((ref) => ref.watch(verseStyleRepositoryProvider).watchCustomStyles());

/// Deletes a custom style; if it was the default, the default goes back to Surligné.
final deleteVerseStyleProvider = Provider<Future<void> Function(String id)>(
  (ref) => (id) async {
    await ref.read(verseStyleRepositoryProvider).deleteStyle(id);
    if (ref.read(settingsProvider).defaultVerseStyleId == id) {
      await ref.read(settingsProvider.notifier).setDefaultVerseStyle(defaultVerseStyleId);
    }
  },
);

/// Launch intro before the library; main turns it on for a returning user.
final showIntroProvider = Provider<bool>((_) => false);
