import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:soon_deeper/app/settings.dart';
import 'package:soon_deeper/backup/backup.dart';
import 'package:soon_deeper/data/bookmark_repository.dart';
import 'package:soon_deeper/data/database.dart';
import 'package:soon_deeper/data/image_store.dart';
import 'package:soon_deeper/data/note_repository.dart';
import 'package:soon_deeper/data/taxonomy_repository.dart';
import 'package:soon_deeper/ink/ink_model.dart';
import 'package:material_ui/material_ui.dart' show Rect;

late Directory tmp;

ImageStore newStore(String name) => ImageStore(Directory('${tmp.path}/$name'));

/// Every table as JSON, for whole-database comparisons.
Future<Map<String, List<Map<String, dynamic>>>> dump(AppDatabase db) async => {
  'notes': [for (final r in await db.select(db.notes).get()) r.toJson()],
  'categories': [for (final r in await db.select(db.categories).get()) r.toJson()],
  'themes': [for (final r in await db.select(db.themes).get()) r.toJson()],
  'speakers': [for (final r in await db.select(db.speakers).get()) r.toJson()],
  'noteThemes': [for (final r in await db.select(db.noteThemes).get()) r.toJson()],
  'noteSpeakers': [for (final r in await db.select(db.noteSpeakers).get()) r.toJson()],
  'noteVerses': [for (final r in await db.select(db.noteVerses).get()) r.toJson()],
  'bookmarks': [for (final r in await db.select(db.bookmarks).get()) r.toJson()],
  'verseStyles': [for (final r in await db.select(db.verseStyles).get()) r.toJson()],
};

Uint8List zipOf(Map<String, List<int>> files) {
  final a = Archive();
  files.forEach((name, bytes) => a.addFile(ArchiveFile(name, bytes.length, bytes)));
  return Uint8List.fromList(ZipEncoder().encode(a));
}

List<int> manifest({int v = 1, Map<String, Object?> tables = const {}}) =>
    utf8.encode(jsonEncode({'format': backupFormat, 'v': v, 'createdAt': 0, 'tables': tables}));

void main() {
  setUp(() async => tmp = await Directory.systemTemp.createTemp('sd_backup'));
  tearDown(() => tmp.delete(recursive: true));

  test('aller-retour complet', () async {
    final db = AppDatabase.memory();
    final store = newStore('a');
    final notes = NoteRepository(db);
    final tax = TaxonomyRepository(db);
    final id = await notes.createNote();
    final src = File('${tmp.path}/p.png')..writeAsBytesSync([1, 2, 3, 4]);
    final img = await store.importFile(src.path);
    final bg = await store.importFile(src.path);
    await notes.saveContent(
      id,
      title: 'Culte',
      plainText: 'x',
      documentJson: '{"nodes":[]}',
      inkJson: inkToJson(
        InkLayer(
          items: [PageItem(id: 'i', kind: PageItemKind.image, ref: img, rect: const Rect.fromLTWH(0, 0, 9, 9))],
        ),
      ),
    );
    await notes.setPaper(id, Paper.photo, photo: bg);
    await notes.setCategory(id, await tax.addCategory('Cultes'));
    await notes.setThemes(id, [await tax.addTheme('Foi'), await tax.addTheme('Grâce')]);
    await notes.setSpeakers(id, [await tax.addSpeaker('Past. Jean')]);
    await db
        .into(db.noteVerses)
        .insert(
          NoteVersesCompanion.insert(noteId: id, position: 0, book: 'JHN', chapter: 3, verseStart: const Value(16)),
        );
    await BookmarkRepository(db).addBookmark(id, label: 'ici');
    await db
        .into(db.verseStyles)
        .insert(VerseStylesCompanion.insert(id: 'st', name: 'Mien', json: '{}', createdAt: DateTime(2026)));

    final bytes = await createBackup(db, store);
    final db2 = AppDatabase.memory();
    final store2 = newStore('b');
    final s = await restoreBackup(db2, store2, bytes);
    expect((s.added, s.updated, s.kept), (1, 0, 0));
    expect(await dump(db2), await dump(db));
    for (final r in [img, bg]) {
      expect(store2.fileFor(r).readAsBytesSync(), [1, 2, 3, 4]);
    }
  });

  test('fusion : rien de local ne disparaît', () async {
    final src = AppDatabase.memory();
    final local = AppDatabase.memory();
    final a = await NoteRepository(local).createNote();
    await NoteRepository(local).saveContent(a, title: 'A', plainText: '');
    final b = await NoteRepository(local).createNote();
    await NoteRepository(local).saveContent(b, title: 'B', plainText: '');
    // The backup holds A (edited later) and C.
    final row = await (local.select(local.notes)..where((t) => t.id.equals(a))).getSingle();
    await src
        .into(src.notes)
        .insert(row.copyWith(title: 'A modifiée', updatedAt: row.updatedAt.add(const Duration(hours: 1))));
    final c = await NoteRepository(src).createNote();
    await NoteRepository(src).saveContent(c, title: 'C', plainText: '');
    final s = await restoreBackup(local, newStore('l'), await createBackup(src, newStore('s')));
    expect((s.added, s.updated, s.kept), (1, 1, 0));
    final titles = {for (final n in await local.select(local.notes).get()) n.id: n.title};
    expect(titles, {a: 'A modifiée', b: 'B', c: 'C'});
  });

  test('fusion : la note locale plus récente est gardée', () async {
    final src = AppDatabase.memory();
    final local = AppDatabase.memory();
    final a = await NoteRepository(local).createNote();
    await NoteRepository(local).saveContent(a, title: 'Locale', plainText: '');
    final row = await (local.select(local.notes)..where((t) => t.id.equals(a))).getSingle();
    await src
        .into(src.notes)
        .insert(row.copyWith(title: 'Ancienne', updatedAt: row.updatedAt.subtract(const Duration(days: 1))));
    final s = await restoreBackup(local, newStore('l'), await createBackup(src, newStore('s')));
    expect((s.added, s.updated, s.kept), (0, 0, 1));
    expect((await local.select(local.notes).getSingle()).title, 'Locale');
  });

  test('fusion : rien de supprimé localement ne revient, et les signets suivent la note gagnante', () async {
    final src = AppDatabase.memory();
    final local = AppDatabase.memory();
    final tax = TaxonomyRepository(src);
    // Local note A, also in the backup but older there, with a bookmark.
    final a = await NoteRepository(local).createNote();
    await NoteRepository(local).saveContent(a, title: 'A', plainText: '');
    final row = await (local.select(local.notes)..where((t) => t.id.equals(a))).getSingle();
    await src.into(src.notes).insert(row.copyWith(updatedAt: row.updatedAt.subtract(const Duration(days: 1))));
    await BookmarkRepository(src).addBookmark(a, label: 'ancien');
    // In the backup: an unused category (deleted on the device since) and one used by a new note C.
    await tax.addCategory('Supprimée');
    final used = await tax.addCategory('Cultes');
    final c = await NoteRepository(src).createNote();
    await NoteRepository(src).setCategory(c, used);
    await restoreBackup(local, newStore('l'), await createBackup(src, newStore('s')));
    expect([for (final k in await local.select(local.categories).get()) k.name], ['Cultes']);
    expect(await local.select(local.bookmarks).get(), isEmpty);
  });

  test('appareil neuf : toute la taxonomie revient', () async {
    final src = AppDatabase.memory();
    final local = AppDatabase.memory();
    await TaxonomyRepository(src).addCategory('Vide');
    await restoreBackup(local, newStore('l'), await createBackup(src, newStore('s')));
    expect([for (final k in await local.select(local.categories).get()) k.name], ['Vide']);
  });

  Future<void> expectRefused(Uint8List bytes, BackupError error) async {
    final db = AppDatabase.memory();
    final store = newStore('r');
    final id = await NoteRepository(db).createNote();
    final before = await dump(db);
    await expectLater(
      restoreBackup(db, store, bytes),
      throwsA(isA<BackupException>().having((e) => e.error, 'error', error)),
    );
    expect(await dump(db), before);
    expect(await store.listRefs(), isEmpty);
    expect(id, isNotEmpty);
  }

  test('version plus récente refusée', () async {
    await expectRefused(
      zipOf({
        'backup.json': manifest(v: 2),
        'images/x.png': [1],
      }),
      BackupError.newerVersion,
    );
  });

  test('pas une sauvegarde', () async {
    await expectRefused(Uint8List.fromList(List.generate(200, (i) => i * 7 % 256)), BackupError.notABackup);
    await expectRefused(zipOf({'autre.txt': utf8.encode('bonjour')}), BackupError.notABackup);
  });

  test('sauvegarde abîmée', () async {
    final src = AppDatabase.memory();
    final ok = await NoteRepository(src).createNote();
    final good = (await (src.select(src.notes)..where((t) => t.id.equals(ok))).getSingle()).toJson();
    final bad = Map.of(good)..remove('id');
    await expectRefused(
      zipOf({
        'backup.json': manifest(
          tables: {
            'notes': [good, bad],
          },
        ),
      }),
      BackupError.damaged,
    );
  });

  test('noms hostiles ignorés', () async {
    final db = AppDatabase.memory();
    final store = newStore('h');
    await restoreBackup(
      db,
      store,
      zipOf({
        'backup.json': manifest(),
        'images/../evil.png': [6],
        'images/a/b.png': [6],
        '/abs.png': [6],
        'images/ok.png': [7],
      }),
    );
    final everything = tmp.listSync(recursive: true).whereType<File>().map((f) => f.uri.pathSegments.last).toList();
    expect(everything, isNot(contains('evil.png')));
    expect(everything, isNot(contains('b.png')));
    expect(everything, isNot(contains('abs.png')));
    expect(await store.listRefs(), ['ok.png']);
  });

  test('écriture des images impossible : erreur claire, notes intactes', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final bytes = zipOf({
      'backup.json': manifest(),
      'images/a.jpg': [1, 2, 3],
    });
    await expectLater(
      restoreBackup(db, _FailingStore(Directory('${tmp.path}/f')), bytes),
      throwsA(isA<BackupException>().having((e) => e.error, 'error', BackupError.writeFailed)),
    );
  });
}

class _FailingStore extends ImageStore {
  _FailingStore(super.root);

  @override
  Future<void> writeFile(String ref, List<int> bytes) async => throw const FileSystemException('disk full');
}
