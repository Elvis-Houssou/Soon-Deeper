import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart';

import '../data/database.dart';
import '../data/image_store.dart';

/// Backup file: docs/formats/sauvegarde-v1.md.
const backupFormat = 'soon-deeper-backup';
const backupVersion = 1;

class RestoreSummary {
  const RestoreSummary({required this.added, required this.updated, required this.kept});

  /// Notes not on the device / backup copy more recent / local copy kept.
  final int added, updated, kept;
}

enum BackupError { notABackup, newerVersion, damaged }

class BackupException implements Exception {
  const BackupException(this.error);

  final BackupError error;

  @override
  String toString() => 'BackupException($error)';
}

Future<Uint8List> createBackup(AppDatabase db, ImageStore store, {DateTime? now}) async {
  List<Map<String, dynamic>> rows(List<DataClass> list) => [for (final r in list) r.toJson()];
  final tables = {
    'notes': rows(await db.select(db.notes).get()),
    'categories': rows(await db.select(db.categories).get()),
    'themes': rows(await db.select(db.themes).get()),
    'speakers': rows(await db.select(db.speakers).get()),
    'noteThemes': rows(await db.select(db.noteThemes).get()),
    'noteSpeakers': rows(await db.select(db.noteSpeakers).get()),
    'noteVerses': rows(await db.select(db.noteVerses).get()),
    'bookmarks': rows(await db.select(db.bookmarks).get()),
    'verseStyles': rows(await db.select(db.verseStyles).get()),
  };
  final archive = Archive();
  final json = utf8.encode(
    jsonEncode({
      'format': backupFormat,
      'v': backupVersion,
      'createdAt': (now ?? DateTime.now()).millisecondsSinceEpoch,
      'tables': tables,
    }),
  );
  archive.addFile(ArchiveFile('backup.json', json.length, json));
  for (final ref in await store.listRefs()) {
    final bytes = await store.fileFor(ref).readAsBytes();
    archive.addFile(ArchiveFile('images/$ref', bytes.length, bytes));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

/// Merges [bytes] into the device: adds what is missing, replaces a note only
/// when the backup copy is more recent, never deletes anything.
Future<RestoreSummary> restoreBackup(AppDatabase db, ImageStore store, Uint8List bytes) async {
  // 1. Read and validate everything before writing anything.
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes);
  } catch (_) {
    throw const BackupException(BackupError.notABackup);
  }
  final manifestFile = archive.findFile('backup.json');
  if (manifestFile == null) throw const BackupException(BackupError.notABackup);
  final Map<String, dynamic> manifest;
  try {
    manifest = jsonDecode(utf8.decode(manifestFile.content as List<int>)) as Map<String, dynamic>;
  } catch (_) {
    throw const BackupException(BackupError.damaged);
  }
  if (manifest['format'] != backupFormat) throw const BackupException(BackupError.notABackup);
  final v = manifest['v'];
  if (v is! int) throw const BackupException(BackupError.damaged);
  if (v > backupVersion) throw const BackupException(BackupError.newerVersion);

  late final List<Note> notes;
  late final List<Category> categories;
  late final List<Theme> themes;
  late final List<Speaker> speakers;
  late final List<NoteTheme> noteThemes;
  late final List<NoteSpeaker> noteSpeakers;
  late final List<NoteVerse> noteVerses;
  late final List<Bookmark> bookmarks;
  late final List<VerseStyleRow> verseStyles;
  try {
    final t = (manifest['tables'] as Map<String, dynamic>?) ?? const {};
    List<T> parse<T>(String name, T Function(Map<String, dynamic>) f) => [
      for (final r in (t[name] as List?) ?? const []) f(r as Map<String, dynamic>),
    ];
    notes = parse('notes', Note.fromJson);
    categories = parse('categories', Category.fromJson);
    themes = parse('themes', Theme.fromJson);
    speakers = parse('speakers', Speaker.fromJson);
    noteThemes = parse('noteThemes', NoteTheme.fromJson);
    noteSpeakers = parse('noteSpeakers', NoteSpeaker.fromJson);
    noteVerses = parse('noteVerses', NoteVerse.fromJson);
    bookmarks = parse('bookmarks', Bookmark.fromJson);
    verseStyles = parse('verseStyles', VerseStyleRow.fromJson);
  } catch (_) {
    throw const BackupException(BackupError.damaged);
  }

  // 2. Images: only `images/<valid ref>` entries; anything else is ignored.
  for (final f in archive.files) {
    if (!f.isFile || !f.name.startsWith('images/')) continue;
    final ref = f.name.substring('images/'.length);
    if (!isValidImageRef(ref)) continue;
    final data = f.content as List<int>;
    final existing = store.fileFor(ref);
    if (await existing.exists() && await existing.length() == data.length) continue;
    await store.writeFile(ref, data);
  }

  // 3. Rows, in one transaction.
  var added = 0, updated = 0, kept = 0;
  try {
    await db.transaction(() async {
      Future<void> ignore<T extends Table, D>(TableInfo<T, D> table, List<Insertable<D>> rows) async {
        for (final r in rows) {
          await db.into(table).insert(r, mode: InsertMode.insertOrIgnore);
        }
      }

      await ignore(db.categories, categories);
      await ignore(db.themes, themes);
      await ignore(db.speakers, speakers);
      await ignore(db.verseStyles, verseStyles);
      final written = <String>{};
      for (final n in notes) {
        final local = await (db.select(db.notes)..where((t) => t.id.equals(n.id))).getSingleOrNull();
        if (local == null) {
          added++;
        } else if (n.updatedAt.isAfter(local.updatedAt)) {
          updated++;
        } else {
          kept++;
          continue;
        }
        await db.into(db.notes).insertOnConflictUpdate(n);
        written.add(n.id);
      }
      // A note's links follow the copy that won.
      for (final id in written) {
        await (db.delete(db.noteThemes)..where((t) => t.noteId.equals(id))).go();
        await (db.delete(db.noteSpeakers)..where((t) => t.noteId.equals(id))).go();
        await (db.delete(db.noteVerses)..where((t) => t.noteId.equals(id))).go();
      }
      await ignore(db.noteThemes, [
        for (final r in noteThemes)
          if (written.contains(r.noteId)) r,
      ]);
      await ignore(db.noteSpeakers, [
        for (final r in noteSpeakers)
          if (written.contains(r.noteId)) r,
      ]);
      await ignore(db.noteVerses, [
        for (final r in noteVerses)
          if (written.contains(r.noteId)) r,
      ]);
      final noteIds = {for (final n in await db.select(db.notes).get()) n.id};
      await ignore(db.bookmarks, [
        for (final b in bookmarks)
          if (noteIds.contains(b.noteId)) b,
      ]);
    });
  } on BackupException {
    rethrow;
  } catch (_) {
    throw const BackupException(BackupError.damaged);
  }
  return RestoreSummary(added: added, updated: updated, kept: kept);
}
