import 'package:flutter_test/flutter_test.dart';
import 'package:soon_deeper/data/database.dart';
import 'package:soon_deeper/data/note_repository.dart';
import 'package:soon_deeper/data/verse_index_repository.dart';

void main() {
  late AppDatabase db;
  late NoteRepository notes;
  late VerseIndexRepository verses;
  setUp(() {
    db = AppDatabase.memory();
    notes = NoteRepository(db);
    verses = VerseIndexRepository(db);
  });
  tearDown(() => db.close());

  test('index trié dans l’ordre biblique, notes distinctes', () async {
    final a = await notes.createNote();
    await notes.saveContent(a, title: '', plainText: 'Rm 8:1 et Rm 8:28');
    final b = await notes.createNote();
    await notes.saveContent(b, title: '', plainText: 'Jean 3:16, Romains 8:37');
    final idx = await verses.watchVerseIndex().first;
    expect(idx.map((e) => '${e.book} ${e.chapter}:${e.noteCount}'), ['JHN 3:1', 'ROM 8:2']);
  });

  test('une note en corbeille sort de l’index', () async {
    final a = await notes.createNote();
    await notes.saveContent(a, title: '', plainText: 'Ps 23');
    await notes.trashNote(a);
    expect(await verses.watchVerseIndex().first, isEmpty);
  });
}
