import 'package:flutter_test/flutter_test.dart';
import 'package:soon_deeper/data/bookmark_repository.dart';
import 'package:soon_deeper/data/database.dart';
import 'package:soon_deeper/data/models.dart';
import 'package:soon_deeper/data/note_repository.dart';

void main() {
  late AppDatabase db;
  late NoteRepository notes;
  late BookmarkRepository marks;
  setUp(() {
    db = AppDatabase.memory();
    notes = NoteRepository(db);
    marks = BookmarkRepository(db);
  });
  tearDown(() => db.close());

  test('marque-page sur une note et à une position', () async {
    final a = await notes.createNote();
    await notes.saveContent(a, title: 'Repos', plainText: 'Mt 11:28');
    await marks.addBookmark(a, offset: 3, label: 'À relire');
    final list = await marks.watchBookmarks().first;
    expect(list.single.noteTitle, 'Repos');
    expect(list.single.offset, 3);
    expect((await notes.watchNotes(const NoteFilter(bookmarkedOnly: true)).first).single.id, a);
    expect((await notes.watchNotes(const NoteFilter()).first).single.bookmarked, isTrue);
  });

  test('retirer un marque-page ; note en corbeille masquée', () async {
    final a = await notes.createNote();
    final m = await marks.addBookmark(a);
    await notes.trashNote(a);
    expect(await marks.watchBookmarks().first, isEmpty);
    await notes.restoreNote(a);
    await marks.removeBookmark(m);
    expect(await marks.watchBookmarks().first, isEmpty);
  });
}
