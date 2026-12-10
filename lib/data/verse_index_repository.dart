import 'package:drift/drift.dart';

import '../verses/bible_books.dart';
import '../verses/verse_ref.dart';
import 'database.dart';

class VerseIndexEntry {
  const VerseIndexEntry(this.book, this.chapter, this.noteCount);
  final String book;
  final int chapter;
  final int noteCount;
}

class VerseIndexRepository {
  VerseIndexRepository(this.db);

  final AppDatabase db;

  /// One entry per book + chapter (distinct notes outside the trash), in
  /// biblical order.
  Stream<List<VerseIndexEntry>> watchVerseIndex() => db
      .customSelect(
        'SELECT v.book, v.chapter, COUNT(DISTINCT v.note_id) AS c FROM note_verses v '
        'JOIN notes n ON n.id = v.note_id WHERE n.trashed_at IS NULL GROUP BY v.book, v.chapter',
        readsFrom: {db.noteVerses, db.notes},
      )
      .watch()
      .map((rows) {
        final list = [for (final r in rows) VerseIndexEntry(r.read('book'), r.read('chapter'), r.read('c'))];
        int order(String b) => bookByOsis(b)?.order ?? 999;
        list.sort((a, b) {
          final o = order(a.book).compareTo(order(b.book));
          return o != 0 ? o : a.chapter.compareTo(b.chapter);
        });
        return list;
      });

  /// References used in notes outside the trash, those of the most recently edited notes first, without repeats.
  Future<List<VerseRef>> recentRefs({int limit = 8}) async {
    final rows = await db
        .customSelect(
          'SELECT v.book, v.chapter, v.verse_start, v.verse_end, MAX(n.updated_at) AS u FROM note_verses v '
          'JOIN notes n ON n.id = v.note_id WHERE n.trashed_at IS NULL '
          'GROUP BY v.book, v.chapter, v.verse_start, v.verse_end ORDER BY u DESC LIMIT ?',
          variables: [Variable.withInt(limit)],
          readsFrom: {db.noteVerses, db.notes},
        )
        .get();
    return [
      for (final r in rows)
        VerseRef(
          r.read<String>('book'),
          r.read<int>('chapter'),
          r.read<int?>('verse_start'),
          r.read<int?>('verse_end'),
        ),
    ];
  }
}
