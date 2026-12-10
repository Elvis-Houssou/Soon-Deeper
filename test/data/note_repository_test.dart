import 'dart:io';

import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/app/settings.dart';
import 'package:soon_deeper/ink/ink_model.dart';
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

  test('le résumé porte le fond de la note', () async {
    final id = await notes.createNote();
    await notes.setPaper(id, Paper.color, color: const Color(0xFFEAF4EE));
    final n = (await notes.watchNotes(const NoteFilter()).first).single;
    expect(n.paper, Paper.color);
    expect(n.paperColor, const Color(0xFFEAF4EE));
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

  test('fond de note et refs d’images, corbeille comprise', () async {
    final a = await notes.createNote();
    await notes.setPaper(a, Paper.photo, photo: 'p.jpg');
    final n = (await notes.getNote(a))!;
    expect((n.paper, n.paperPhoto, n.paperColor), (Paper.photo, 'p.jpg', null));
    await notes.setPaper(a, Paper.color, color: const Color(0xFF202020));
    final m = (await notes.getNote(a))!;
    expect((m.paper, m.paperPhoto, m.paperColor), (Paper.color, null, const Color(0xFF202020)));
    await notes.setPaper(a, Paper.photo, photo: 'p.jpg');
    final b = await notes.createNote();
    const item = PageItem(id: 'i', kind: PageItemKind.image, ref: 'a.png', rect: Rect.fromLTWH(0, 0, 10, 10));
    const sticker = PageItem(id: 's', kind: PageItemKind.sticker, ref: 'dove', rect: Rect.fromLTWH(0, 0, 10, 10));
    await notes.saveContent(
      b,
      title: 'B',
      plainText: '',
      inkJson: inkToJson(const InkLayer(items: [item, sticker])),
    );
    await notes.trashNote(b);
    expect(await notes.allImageRefs(), {'a.png', 'p.jpg'});
  });

  test('encre illisible ou d’une version plus récente : ses images restent référencées', () async {
    final a = await notes.createNote();
    await notes.saveContent(
      a,
      title: 'Future',
      plainText: '',
      inkJson: '{"v":2,"items":[{"k":"image","r":"futur.jpg"}]}',
    );
    final b = await notes.createNote();
    // v1, but one item this version cannot parse.
    await notes.saveContent(
      b,
      title: 'Abîmé',
      plainText: '',
      inkJson: '{"v":1,"strokes":[],"items":[{"k":"video","r":"clip.jpg"}]}',
    );
    expect(await notes.allImageRefs(), containsAll(['futur.jpg', 'clip.jpg']));
  });

  test('migration 3 → 4 garde les notes', () async {
    final dir = await Directory.systemTemp.createTemp('sd_mig');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    final v4 = AppDatabase.forExecutor(NativeDatabase(file));
    final id = await NoteRepository(v4).createNote();
    await NoteRepository(v4).saveContent(id, title: 'Ancienne', plainText: 'texte');
    // Back to a schema-3 file: without the two new columns.
    await v4.customStatement('ALTER TABLE notes DROP COLUMN paper_color');
    await v4.customStatement('ALTER TABLE notes DROP COLUMN paper_photo');
    await v4.customStatement('PRAGMA user_version = 3');
    await v4.close();
    final re = AppDatabase.forExecutor(NativeDatabase(file));
    addTearDown(re.close);
    final n = (await NoteRepository(re).getNote(id))!;
    expect((n.title, n.paperPhoto), ('Ancienne', null));
    await NoteRepository(re).setPaper(id, Paper.photo, photo: 'x.jpg');
    expect((await NoteRepository(re).getNote(id))!.paperPhoto, 'x.jpg');
  });
}
