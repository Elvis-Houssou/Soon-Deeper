import 'package:flutter_test/flutter_test.dart';
import 'package:soon_deeper/data/database.dart';
import 'package:soon_deeper/data/models.dart';
import 'package:soon_deeper/data/note_repository.dart';
import 'package:soon_deeper/data/taxonomy_repository.dart';

void main() {
  late AppDatabase db;
  late NoteRepository notes;
  late TaxonomyRepository tax;
  setUp(() {
    db = AppDatabase.memory();
    notes = NoteRepository(db);
    tax = TaxonomyRepository(db);
  });
  tearDown(() => db.close());

  test('arbre de catégories avec comptes incluant les sous-catégories', () async {
    final med = await tax.addCategory('Méditations');
    final paix = await tax.addCategory('Paix', parentId: med);
    final id = await notes.createNote();
    await notes.setCategory(id, paix);
    final tree = await tax.watchCategoryTree().first;
    expect(tree.single.name, 'Méditations');
    expect(tree.single.noteCount, 1);
    expect(tree.single.children.single.noteCount, 1);
  });

  test('supprimer une catégorie ne supprime aucune note', () async {
    final med = await tax.addCategory('Méditations');
    final paix = await tax.addCategory('Paix', parentId: med);
    final id = await notes.createNote();
    await notes.setCategory(id, paix);
    await tax.deleteCategory(paix);
    expect((await notes.getNote(id))!.categoryId, med);
    await tax.deleteCategory(med);
    expect((await notes.getNote(id))!.categoryId, isNull);
  });

  test('supprimer une catégorie remonte ses sous-catégories', () async {
    final a = await tax.addCategory('A');
    final b = await tax.addCategory('B', parentId: a);
    await tax.addCategory('C', parentId: b);
    await tax.deleteCategory(b);
    final tree = await tax.watchCategoryTree().first;
    expect(tree.single.children.single.name, 'C');
  });

  test('supprimer un thème ou un orateur garde la note', () async {
    final th = await tax.addTheme('Foi');
    final sp = await tax.addSpeaker('Past. Jean K.');
    final id = await notes.createNote();
    await notes.setThemes(id, [th]);
    await notes.setSpeakers(id, [sp]);
    await tax.deleteTheme(th);
    await tax.deleteSpeaker(sp);
    final n = await notes.getNote(id);
    expect(n, isNotNull);
    expect(n!.themeIds, isEmpty);
    expect(n.speakerIds, isEmpty);
  });

  test('pas de doublon d’orateur', () async {
    final a = await tax.addSpeaker('Past. Jean K.');
    expect(await tax.addSpeaker('  past. jean k. '), a);
  });

  test('filtrer par catégorie inclut les sous-catégories', () async {
    final med = await tax.addCategory('Méditations');
    final paix = await tax.addCategory('Paix', parentId: med);
    final id = await notes.createNote();
    await notes.setCategory(id, paix);
    expect((await notes.watchNotes(NoteFilter(categoryId: med)).first).single.id, id);
  });

  test('les notes en corbeille ne comptent pas', () async {
    final th = await tax.addTheme('Foi');
    final sp = await tax.addSpeaker('Marie');
    final id = await notes.createNote();
    await notes.setThemes(id, [th]);
    await notes.setSpeakers(id, [sp]);
    await notes.trashNote(id);
    expect((await tax.watchThemeTree().first).single.noteCount, 0);
    expect((await tax.watchSpeakers().first).single.noteCount, 0);
  });

  test('une note sur un thème et son sous-thème compte une fois', () async {
    final foi = await tax.addTheme('Foi');
    final epreuve = await tax.addTheme('Épreuve', parentId: foi);
    final id = await notes.createNote();
    await notes.setThemes(id, [foi, epreuve]);
    expect((await tax.watchThemeTree().first).single.noteCount, 1);
  });
}
