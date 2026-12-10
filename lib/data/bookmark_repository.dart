import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'database.dart';
import 'note_repository.dart' show displayTitle;

class BookmarkEntry {
  const BookmarkEntry({
    required this.id,
    required this.noteId,
    required this.noteTitle,
    this.offset,
    this.label,
    required this.createdAt,
  });
  final String id;
  final String noteId;

  /// '' means "Untitled".
  final String noteTitle;
  final int? offset;
  final String? label;
  final DateTime createdAt;
}

class BookmarkRepository {
  BookmarkRepository(this.db);

  final AppDatabase db;

  Future<String> addBookmark(String noteId, {int? offset, String? label}) async {
    final id = const Uuid().v4();
    await db
        .into(db.bookmarks)
        .insert(
          BookmarksCompanion.insert(
            id: id,
            noteId: noteId,
            offset: Value(offset),
            label: Value(label),
            createdAt: DateTime.now(),
          ),
        );
    return id;
  }

  Future<void> removeBookmark(String id) => (db.delete(db.bookmarks)..where((t) => t.id.equals(id))).go();

  /// Newest first, notes in the trash hidden.
  Stream<List<BookmarkEntry>> watchBookmarks() {
    final q = db.select(db.bookmarks).join([innerJoin(db.notes, db.notes.id.equalsExp(db.bookmarks.noteId))])
      ..where(db.notes.trashedAt.isNull())
      ..orderBy([OrderingTerm.desc(db.bookmarks.createdAt), OrderingTerm.desc(db.bookmarks.rowId)]);
    return q.watch().map(
      (rows) => [
        for (final r in rows)
          () {
            final b = r.readTable(db.bookmarks);
            final n = r.readTable(db.notes);
            return BookmarkEntry(
              id: b.id,
              noteId: b.noteId,
              noteTitle: displayTitle(n.title, n.plainText),
              offset: b.offset,
              label: b.label,
              createdAt: b.createdAt,
            );
          }(),
      ],
    );
  }
}
