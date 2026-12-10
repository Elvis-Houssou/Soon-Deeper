import 'dart:convert';

import 'dart:ui' show Color;

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../app/settings.dart';
import '../ink/ink_model.dart';
import '../verses/verse_parser.dart';
import '../verses/verse_ref.dart';
import 'database.dart';
import 'models.dart';

const _uuid = Uuid();

class NoteRepository {
  NoteRepository(this.db);

  final AppDatabase db;

  Future<String> createNote({Paper paper = Paper.grid}) async {
    final id = _uuid.v4();
    final now = DateTime.now();
    await db.transaction(() async {
      await db.into(db.notes).insert(NotesCompanion.insert(id: id, paper: paper.name, createdAt: now, updatedAt: now));
      await db.customInsert(
        "INSERT INTO notes_fts(note_id, title, plain_text) VALUES (?, '', '')",
        variables: [Variable(id)],
      );
    });
    return id;
  }

  Future<NoteDetail?> getNote(String id) async {
    final n = await (db.select(db.notes)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (n == null) return null;
    final themeIds = await (db.select(db.noteThemes)..where((t) => t.noteId.equals(id))).map((r) => r.themeId).get();
    final speakerIds = await (db.select(
      db.noteSpeakers,
    )..where((t) => t.noteId.equals(id))).map((r) => r.speakerId).get();
    return NoteDetail(
      id: n.id,
      title: n.title,
      plainText: n.plainText,
      documentJson: n.documentJson,
      inkJson: n.inkJson,
      paper: Paper.values.asNameMap()[n.paper] ?? Paper.grid,
      paperColor: n.paperColor == null ? null : Color(n.paperColor!),
      paperPhoto: n.paperPhoto,
      trashed: n.trashedAt != null,
      categoryId: n.categoryId,
      eventLabel: n.eventLabel,
      themeIds: themeIds,
      speakerIds: speakerIds,
      createdAt: n.createdAt,
      updatedAt: n.updatedAt,
    );
  }

  /// Saves text, then refreshes the full-text index and detected verses.
  Future<void> saveContent(
    String id, {
    required String title,
    required String plainText,
    String? documentJson,
    String? inkJson,
  }) => db.transaction(() async {
    await (db.update(db.notes)..where((t) => t.id.equals(id))).write(
      NotesCompanion(
        title: Value(title),
        plainText: Value(plainText),
        documentJson: documentJson == null ? const Value.absent() : Value(documentJson),
        inkJson: inkJson == null ? const Value.absent() : Value(inkJson),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await db.customUpdate(
      'UPDATE notes_fts SET title = ?, plain_text = ? WHERE note_id = ?',
      variables: [Variable(title), Variable(plainText), Variable(id)],
      updates: {db.notes},
    );
    await (db.delete(db.noteVerses)..where((t) => t.noteId.equals(id))).go();
    final found = findVerseRefs('$title\n$plainText');
    await db.batch(
      (b) => b.insertAll(db.noteVerses, [
        for (final (i, m) in found.indexed)
          NoteVersesCompanion.insert(
            noteId: id,
            position: i,
            book: m.ref.book,
            chapter: m.ref.chapter,
            verseStart: Value(m.ref.verseStart),
            verseEnd: Value(m.ref.verseEnd),
          ),
      ]),
    );
  });

  Future<void> _touch(String id, NotesCompanion c) =>
      (db.update(db.notes)..where((t) => t.id.equals(id))).write(c.copyWith(updatedAt: Value(DateTime.now())));

  Future<void> setCategory(String id, String? categoryId) => _touch(id, NotesCompanion(categoryId: Value(categoryId)));

  Future<void> setEventLabel(String id, String? label) => _touch(id, NotesCompanion(eventLabel: Value(label)));

  Future<void> setPaper(String id, Paper paper, {Color? color, String? photo}) => _touch(
    id,
    NotesCompanion(
      paper: Value(paper.name),
      paperColor: Value(paper == Paper.color ? color?.toARGB32() : null),
      paperPhoto: Value(paper == Paper.photo ? photo : null),
    ),
  );

  /// Every image file a note uses (page items and photo backgrounds), trash included.
  static int _itemCount(String? json) {
    try {
      return ((jsonDecode(json!) as Map<String, dynamic>)['items'] as List?)?.length ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<Set<String>> allImageRefs() async {
    final rows = await db.select(db.notes).get();
    final refs = <String>{};
    for (final n in rows) {
      final layer = inkFromJson(n.inkJson);
      refs.addAll([...imageRefs(layer), ?n.paperPhoto]);
      // Image blocks in the text.
      refs.addAll(RegExp(r'"img":"([^"\\]+)"').allMatches(n.documentJson ?? '').map((m) => m[1]!));
      // Ink this version cannot fully read keeps every name it mentions: never delete its photos.
      if (!inkReadable(n.inkJson) || _itemCount(n.inkJson) != layer.items.length) {
        refs.addAll(RegExp(r'"([^"\\]+)"').allMatches(n.inkJson!).map((m) => m[1]!));
      }
    }
    return refs;
  }

  Future<void> setThemes(String id, List<String> themeIds) => db.transaction(() async {
    await (db.delete(db.noteThemes)..where((t) => t.noteId.equals(id))).go();
    await db.batch(
      (b) => b.insertAll(db.noteThemes, [
        for (final t in themeIds.toSet()) NoteThemesCompanion.insert(noteId: id, themeId: t),
      ]),
    );
    await _touch(id, const NotesCompanion());
  });

  Future<void> setSpeakers(String id, List<String> speakerIds) => db.transaction(() async {
    await (db.delete(db.noteSpeakers)..where((t) => t.noteId.equals(id))).go();
    await db.batch(
      (b) => b.insertAll(db.noteSpeakers, [
        for (final s in speakerIds.toSet()) NoteSpeakersCompanion.insert(noteId: id, speakerId: s),
      ]),
    );
    await _touch(id, const NotesCompanion());
  });

  /// Notes outside the trash, newest first.
  Stream<List<NoteSummary>> watchNotes(NoteFilter filter) {
    final where = <String>['n.trashed_at IS NULL'];
    final vars = <Variable>[];
    var with_ = '';
    if (filter.categoryId != null) {
      with_ =
          'WITH RECURSIVE cat_tree(id) AS (SELECT ? UNION ALL '
          'SELECT c.id FROM categories c JOIN cat_tree t ON c.parent_id = t.id) ';
      vars.add(Variable(filter.categoryId));
      where.add('n.category_id IN (SELECT id FROM cat_tree)');
    }
    if (filter.themeId != null) {
      with_ +=
          '${with_.isEmpty ? 'WITH RECURSIVE ' : ', '}theme_tree(id) AS (SELECT ? UNION ALL '
          'SELECT th.id FROM themes th JOIN theme_tree t ON th.parent_id = t.id) ';
      vars.add(Variable(filter.themeId));
      where.add('n.id IN (SELECT note_id FROM note_themes WHERE theme_id IN (SELECT id FROM theme_tree))');
    }
    if (filter.speakerId != null) {
      where.add('n.id IN (SELECT note_id FROM note_speakers WHERE speaker_id = ?)');
      vars.add(Variable(filter.speakerId));
    }
    if (filter.verseBook != null) {
      where.add(
        'n.id IN (SELECT note_id FROM note_verses WHERE book = ?'
        '${filter.verseChapter != null ? ' AND chapter = ?' : ''})',
      );
      vars.add(Variable(filter.verseBook));
      if (filter.verseChapter != null) vars.add(Variable(filter.verseChapter));
    }
    if (filter.bookmarkedOnly) where.add('n.id IN (SELECT note_id FROM bookmarks)');
    return db
        .customSelect(
          '${with_}SELECT n.* FROM notes n WHERE ${where.join(' AND ')} ORDER BY n.updated_at DESC, n.rowid DESC',
          variables: vars,
          readsFrom: _readsFrom,
        )
        .watch()
        .asyncMap((rows) => _summaries(rows.map((r) => db.notes.map(r.data)).toList()));
  }

  Set<ResultSetImplementation> get _readsFrom => {
    db.notes,
    db.categories,
    db.themes,
    db.noteThemes,
    db.noteSpeakers,
    db.noteVerses,
    db.bookmarks,
  };

  /// A Bible reference searches by chapter; otherwise words (prefix match,
  /// accent-insensitive) plus category, theme and speaker names.
  Future<List<NoteSummary>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    final ids = <String>{};
    final refs = findVerseRefs(q);
    if (refs.isNotEmpty) {
      final r = refs.first.ref;
      ids.addAll(
        await (db.selectOnly(db.noteVerses)
              ..addColumns([db.noteVerses.noteId])
              ..where(db.noteVerses.book.equals(r.book) & db.noteVerses.chapter.equals(r.chapter)))
            .map((row) => row.read(db.noteVerses.noteId)!)
            .get(),
      );
    } else {
      final words = q.split(RegExp(r'[^\p{L}\p{N}]+', unicode: true)).where((w) => w.isNotEmpty);
      if (words.isNotEmpty) {
        final match = words.map((w) => '"$w"*').join(' ');
        final rows = await db
            .customSelect('SELECT note_id FROM notes_fts WHERE notes_fts MATCH ?', variables: [Variable(match)])
            .get();
        ids.addAll(rows.map((r) => r.read<String>('note_id')));
      }
      final needle = normalizeForMatch(q);
      bool hit(String name) => normalizeForMatch(name).contains(needle);
      final cats = (await db.select(db.categories).get()).where((c) => hit(c.name)).map((c) => c.id).toList();
      if (cats.isNotEmpty) {
        ids.addAll(await (db.select(db.notes)..where((t) => t.categoryId.isIn(cats))).map((n) => n.id).get());
      }
      final themes = (await db.select(db.themes).get()).where((t) => hit(t.name)).map((t) => t.id).toList();
      if (themes.isNotEmpty) {
        ids.addAll(await (db.select(db.noteThemes)..where((t) => t.themeId.isIn(themes))).map((r) => r.noteId).get());
      }
      final speakers = (await db.select(db.speakers).get()).where((s) => hit(s.name)).map((s) => s.id).toList();
      if (speakers.isNotEmpty) {
        ids.addAll(
          await (db.select(db.noteSpeakers)..where((t) => t.speakerId.isIn(speakers))).map((r) => r.noteId).get(),
        );
      }
    }
    if (ids.isEmpty) return [];
    final notes =
        await (db.select(db.notes)
              ..where((t) => t.id.isIn(ids) & t.trashedAt.isNull())
              ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
            .get();
    return _summaries(notes);
  }

  Future<void> trashNote(String id) =>
      (db.update(db.notes)..where((t) => t.id.equals(id))).write(NotesCompanion(trashedAt: Value(DateTime.now())));

  Future<void> restoreNote(String id) =>
      (db.update(db.notes)..where((t) => t.id.equals(id))).write(const NotesCompanion(trashedAt: Value(null)));

  Stream<List<NoteSummary>> watchTrash() =>
      (db.select(db.notes)
            ..where((t) => t.trashedAt.isNotNull())
            ..orderBy([(t) => OrderingTerm.desc(t.trashedAt)]))
          .watch()
          .asyncMap(_summaries);

  /// Permanently deletes notes trashed before [cutoff]; returns how many.
  Future<int> purgeTrashedBefore(DateTime cutoff) => db.transaction(() async {
    final ids = await (db.select(
      db.notes,
    )..where((t) => t.trashedAt.isSmallerThanValue(cutoff))).map((n) => n.id).get();
    return _deleteForever(ids);
  });

  /// Permanently deletes one note, only if it is in the trash.
  Future<void> deleteTrashedNote(String id) => db.transaction(() async {
    final ids = await (db.select(
      db.notes,
    )..where((t) => t.id.equals(id) & t.trashedAt.isNotNull())).map((n) => n.id).get();
    await _deleteForever(ids);
  });

  Future<int> _deleteForever(List<String> ids) async {
    if (ids.isEmpty) return 0;
    await db.customUpdate(
      'DELETE FROM notes_fts WHERE note_id IN (${List.filled(ids.length, '?').join(',')})',
      variables: [for (final i in ids) Variable(i)],
      updates: {db.notes},
    );
    return (db.delete(db.notes)..where((t) => t.id.isIn(ids))).go();
  }

  /// Read from the raw ink JSON: decoding every note's strokes for the library would be wasteful.
  static String? _firstSticker(String? inkJson) {
    final m = RegExp(r'"k":"(?:sticker|emoji)","r":"((?:[^"\\]|\\.)*)"').firstMatch(inkJson ?? '');
    if (m == null) return null;
    try {
      return jsonDecode('"${m[1]}"') as String;
    } catch (_) {
      return null;
    }
  }

  Future<List<NoteSummary>> _summaries(List<Note> notes) async {
    if (notes.isEmpty) return [];
    final ids = notes.map((n) => n.id).toList();
    final verses = <String, List<VerseRef>>{};
    for (final v
        in await (db.select(db.noteVerses)
              ..where((t) => t.noteId.isIn(ids))
              ..orderBy([(t) => OrderingTerm.asc(t.position)]))
            .get()) {
      verses.putIfAbsent(v.noteId, () => []).add(VerseRef(v.book, v.chapter, v.verseStart, v.verseEnd));
    }
    final catNames = {for (final c in await db.select(db.categories).get()) c.id: c.name};
    final themeNames = <String, List<String>>{};
    final themeRows = await (db.select(db.noteThemes).join([
      innerJoin(db.themes, db.themes.id.equalsExp(db.noteThemes.themeId)),
    ])..where(db.noteThemes.noteId.isIn(ids))).get();
    for (final r in themeRows) {
      themeNames.putIfAbsent(r.readTable(db.noteThemes).noteId, () => []).add(r.readTable(db.themes).name);
    }
    final marked =
        (await (db.selectOnly(db.bookmarks, distinct: true)
                  ..addColumns([db.bookmarks.noteId])
                  ..where(db.bookmarks.noteId.isIn(ids)))
                .map((r) => r.read(db.bookmarks.noteId)!)
                .get())
            .toSet();
    return [
      for (final n in notes)
        NoteSummary(
          id: n.id,
          title: displayTitle(n.title, n.plainText),
          excerpt: excerptOf(n.plainText),
          updatedAt: n.updatedAt,
          verses: verses[n.id] ?? const [],
          categoryName: catNames[n.categoryId],
          themeNames: themeNames[n.id] ?? const [],
          bookmarked: marked.contains(n.id),
          paper: Paper.values.asNameMap()[n.paper] ?? Paper.grid,
          paperColor: n.paperColor == null ? null : Color(n.paperColor!),
          sticker: _firstSticker(n.inkJson),
        ),
    ];
  }
}

String displayTitle(String title, String plainText) {
  if (title.trim().isNotEmpty) return title.trim();
  return plainText.split('\n').map((l) => l.trim()).firstWhere((l) => l.isNotEmpty, orElse: () => '');
}

String excerptOf(String plainText) {
  final flat = plainText.replaceAll(RegExp(r'\s*\n\s*'), ' ').trim();
  return flat.length <= 140 ? flat : flat.substring(0, 140);
}
