import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/bookmark_repository.dart';
import '../data/database.dart';
import '../data/note_repository.dart';
import '../data/taxonomy_repository.dart';
import '../data/verse_index_repository.dart';

export 'settings.dart' show settingsProvider;

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});

final noteRepositoryProvider = Provider((ref) => NoteRepository(ref.watch(databaseProvider)));

final taxonomyRepositoryProvider = Provider((ref) => TaxonomyRepository(ref.watch(databaseProvider)));

final verseIndexRepositoryProvider = Provider((ref) => VerseIndexRepository(ref.watch(databaseProvider)));

final bookmarkRepositoryProvider = Provider((ref) => BookmarkRepository(ref.watch(databaseProvider)));
