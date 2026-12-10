import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

class Notes extends Table {
  TextColumn get id => text()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get plainText => text().withDefault(const Constant(''))();
  TextColumn get documentJson => text().nullable()();

  /// Free layer (stylus strokes), JSON v1 — docs/formats/encre-v1.md.
  TextColumn get inkJson => text().nullable()();
  TextColumn get paper => text()();
  IntColumn get paperColor => integer().nullable()();
  TextColumn get paperPhoto => text().nullable()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get eventLabel => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get trashedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get parentId => text().nullable()();
  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class Themes extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get parentId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class Speakers extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class NoteThemes extends Table {
  TextColumn get noteId => text().references(Notes, #id, onDelete: KeyAction.cascade)();
  TextColumn get themeId => text().references(Themes, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {noteId, themeId};
}

class NoteSpeakers extends Table {
  TextColumn get noteId => text().references(Notes, #id, onDelete: KeyAction.cascade)();
  TextColumn get speakerId => text().references(Speakers, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {noteId, speakerId};
}

class NoteVerses extends Table {
  TextColumn get noteId => text().references(Notes, #id, onDelete: KeyAction.cascade)();

  /// Order of appearance in the note.
  IntColumn get position => integer()();
  TextColumn get book => text()();
  IntColumn get chapter => integer()();
  IntColumn get verseStart => integer().nullable()();
  IntColumn get verseEnd => integer().nullable()();
}

class Bookmarks extends Table {
  TextColumn get id => text()();
  TextColumn get noteId => text().references(Notes, #id, onDelete: KeyAction.cascade)();
  IntColumn get offset => integer().nullable()();
  TextColumn get label => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Custom verse styles; `json` is [VerseStyle.toJson].
@DataClassName('VerseStyleRow')
class VerseStyles extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get json => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [Notes, Categories, Themes, Speakers, NoteThemes, NoteSpeakers, NoteVerses, Bookmarks, VerseStyles],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase._(super.e);

  /// In-memory database for tests; runs on the calling isolate.
  factory AppDatabase.memory() =>
      AppDatabase._(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));

  /// The app's database file `soon_deeper.sqlite` in the app documents folder.
  @visibleForTesting
  factory AppDatabase.forExecutor(QueryExecutor e) => AppDatabase._(e);

  factory AppDatabase.open() => AppDatabase._(driftDatabase(name: 'soon_deeper'));

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      // Full-text index, kept in sync by NoteRepository.saveContent.
      await customStatement(
        "CREATE VIRTUAL TABLE notes_fts USING fts5(note_id UNINDEXED, title, plain_text, "
        "tokenize='unicode61 remove_diacritics 2')",
      );
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(verseStyles);
      if (from < 3) await m.addColumn(notes, notes.inkJson);
      if (from < 4) {
        await m.addColumn(notes, notes.paperColor);
        await m.addColumn(notes, notes.paperPhoto);
      }
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
