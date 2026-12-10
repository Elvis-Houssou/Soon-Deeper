import 'package:flutter_test/flutter_test.dart';
import 'package:soon_deeper/data/database.dart';
import 'package:soon_deeper/data/models.dart';
import 'package:soon_deeper/data/note_repository.dart';
import 'package:soon_deeper/verses/verse_ref.dart';

void main() {
  late AppDatabase db;
  late NoteRepository notes;
  setUp(() {
    db = AppDatabase.memory();
    notes = NoteRepository(db);
  });
  tearDown(() => db.close());

  test('créer puis enregistrer une note', () async {
    final id = await notes.createNote();
    await notes.saveContent(id, title: 'La paix', plainText: 'Philippiens 4:7 gardera vos cœurs');
    final n = await notes.getNote(id);
    expect(n!.title, 'La paix');
    final list = await notes.watchNotes(const NoteFilter()).first;
    expect(list.single.verses, [const VerseRef('PHP', 4, 7)]);
  });

  test('recherche insensible aux accents et à la casse', () async {
    final id = await notes.createNote();
    await notes.saveContent(id, title: 'Ésaïe et la PAIX', plainText: 'texte');
    expect((await notes.search('esaie')).map((n) => n.id), [id]);
    expect((await notes.search('paix')).map((n) => n.id), [id]);
  });

  test('rechercher une référence trouve les notes qui citent ce chapitre', () async {
    final id = await notes.createNote();
    await notes.saveContent(id, title: 'Vainqueurs', plainText: 'Romains 8:37');
    expect((await notes.search('Rom 8')).map((n) => n.id), [id]);
  });

  test('corbeille : retirée des listes, restaurable, purge', () async {
    final id = await notes.createNote();
    await notes.trashNote(id);
    expect(await notes.watchNotes(const NoteFilter()).first, isEmpty);
    expect((await notes.watchTrash().first).single.id, id);
    await notes.restoreNote(id);
    expect((await notes.watchNotes(const NoteFilter()).first).single.id, id);
    await notes.trashNote(id);
    expect(await notes.purgeTrashedBefore(DateTime.now().add(const Duration(days: 1))), 1);
    expect(await notes.getNote(id), isNull);
  });

  test('réenregistrer remplace les versets détectés', () async {
    final id = await notes.createNote();
    await notes.saveContent(id, title: '', plainText: 'Jean 3:16');
    await notes.saveContent(id, title: '', plainText: 'Ps 23');
    expect((await notes.watchNotes(const NoteFilter()).first).single.verses, [const VerseRef('PSA', 23)]);
  });

  test('titre vide : première ligne non vide, sinon chaîne vide', () async {
    final a = await notes.createNote();
    await notes.saveContent(a, title: '', plainText: '\n  Venez à moi\nsuite');
    final b = await notes.createNote();
    final list = await notes.watchNotes(const NoteFilter()).first;
    expect(list.firstWhere((n) => n.id == a).title, 'Venez à moi');
    expect(list.firstWhere((n) => n.id == b).title, '');
  });

  test('une requête avec guillemets ou symboles ne plante pas', () async {
    final id = await notes.createNote();
    await notes.saveContent(id, title: 'Foi', plainText: 'texte');
    expect(await notes.search('"foi*'), hasLength(1));
    expect(await notes.search('   '), isEmpty);
  });

  test('suppression définitive : seulement depuis la corbeille', () async {
    final id = await notes.createNote();
    await notes.deleteTrashedNote(id);
    expect(await notes.getNote(id), isNotNull);
    await notes.trashNote(id);
    await notes.deleteTrashedNote(id);
    expect(await notes.getNote(id), isNull);
  });

  test('le JSON du document est conservé et le texte reste cherchable', () async {
    final id = await notes.createNote();
    await notes.saveContent(id, title: '', plainText: 'Romains 8:28 tout concourt', documentJson: '{"document":{}}');
    expect((await notes.getNote(id))!.documentJson, '{"document":{}}');
    expect((await notes.search('concourt')).single.id, id);
    expect((await notes.search('Rom 8')).single.id, id);
  });

  test('saveContent enregistre et relit inkJson ; null laisse la valeur', () async {
    final id = await notes.createNote();
    await notes.saveContent(id, title: '', plainText: '', inkJson: '{"v":1}');
    expect((await notes.getNote(id))!.inkJson, '{"v":1}');
    await notes.saveContent(id, title: 'T', plainText: '');
    expect((await notes.getNote(id))!.inkJson, '{"v":1}');
  });
}
