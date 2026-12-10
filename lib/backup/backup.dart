import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show compute;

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

enum BackupError { notABackup, newerVersion, damaged, writeFailed }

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
  final json = utf8.encode(
    jsonEncode({
      'format': backupFormat,
      'v': backupVersion,
      'createdAt': (now ?? DateTime.now()).millisecondsSinceEpoch,
      'tables': tables,
    }),
  );
  final images = [for (final ref in await store.listRefs()) (ref, store.fileFor(ref).path)];
  // Images are read and zipped on a background isolate: the screen stays responsive, memory is freed there.
  return compute(_zip, (json, images));
}

Uint8List _zip((Uint8List, List<(String, String)>) args) {
  final (json, images) = args;
  final archive = Archive()..addFile(ArchiveFile('backup.json', json.length, json));
  for (final (ref, path) in images) {
    final bytes = File(path).readAsBytesSync();
    archive.addFile(ArchiveFile('images/$ref', bytes.length, bytes));
  }
  final out = ZipEncoder().encode(archive);
  return out is Uint8List ? out : Uint8List.fromList(out);
}

/// `backup.json` and the `images/` entries of a zip, unzipped on a background isolate; null when not a zip.
(List<int>?, List<(String, Uint8List)>)? _unzip(Uint8List bytes) {
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes);
  } catch (_) {
    return null;
  }
  return (
    archive.findFile('backup.json')?.content,
    [
      for (final f in archive.files)
        if (f.isFile && f.name.startsWith('images/')) (f.name.substring('images/'.length), f.content),
    ],
  );
}

/// Merges [bytes] into the device: adds what is missing, replaces a note only
/// when the backup copy is more recent, never deletes anything.
Future<RestoreSummary> restoreBackup(AppDatabase db, ImageStore store, Uint8List bytes) async {
  // 1. Read and validate everything before writing anything.
  final unzipped = await compute(_unzip, bytes);
  if (unzipped == null) throw const BackupException(BackupError.notABackup);
  final (manifestBytes, imageFiles) = unzipped;
  if (manifestBytes == null) throw const BackupException(BackupError.notABackup);
  final Map<String, dynamic> manifest;
  try {
    manifest = jsonDecode(utf8.decode(manifestBytes)) as Map<String, dynamic>;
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
  // A failed write (disk full) stops before any note is touched.
  try {
    for (final (ref, data) in imageFiles) {
      if (!isValidImageRef(ref)) continue;
      final existing = store.fileFor(ref);
      if (await existing.exists() && await existing.length() == data.length) continue;
      await store.writeFile(ref, data);
    }
  } catch (_) {
    throw const BackupException(BackupError.writeFailed);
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

      await ignore(db.verseStyles, verseStyles);
      // On a device already in use, a category, theme or speaker missing here may have been deleted on
      // purpose: only those a restored note uses come back. A new device gets everything.
      final inUse = (await db.select(db.notes).get()).isNotEmpty;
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
      final wonNotes = notes.where((n) => written.contains(n.id));
      Set<String> withParents(Set<String> ids, Map<String, String?> parentOf) {
        final all = <String>{};
        for (String? id in ids) {
          while (id != null && all.add(id)) {
            id = parentOf[id];
          }
        }
        return all;
      }

      final catIds = withParents({
        for (final n in wonNotes)
          ?n.categoryId,
      }, {for (final c in categories) c.id: c.parentId});
      final themeIds = withParents({
        for (final r in noteThemes)
          if (written.contains(r.noteId)) r.themeId,
      }, {for (final t in themes) t.id: t.parentId});
      final speakerIds = {
        for (final r in noteSpeakers)
          if (written.contains(r.noteId)) r.speakerId,
      };
      await ignore(db.categories, [
        for (final c in categories)
          if (!inUse || catIds.contains(c.id)) c,
      ]);
      await ignore(db.themes, [
        for (final t in themes)
          if (!inUse || themeIds.contains(t.id)) t,
      ]);
      await ignore(db.speakers, [
        for (final sp in speakers)
          if (!inUse || speakerIds.contains(sp.id)) sp,
      ]);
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
      // Bookmarks point into a note's text: only those of the copy that won.
      await ignore(db.bookmarks, [
        for (final b in bookmarks)
          if (written.contains(b.noteId)) b,
      ]);
    });
  } on BackupException {
    rethrow;
  } catch (_) {
    throw const BackupException(BackupError.damaged);
  }
  return RestoreSummary(added: added, updated: updated, kept: kept);
}
