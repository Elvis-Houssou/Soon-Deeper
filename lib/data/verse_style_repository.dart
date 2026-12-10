import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../verses/verse_style.dart';
import 'database.dart';

class VerseStyleRepository {
  VerseStyleRepository(this.db);

  final AppDatabase db;

  Stream<List<VerseStyle>> watchCustomStyles() =>
      (db.select(db.verseStyles)..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
          .map((r) => VerseStyle.fromJson(jsonDecode(r.json) as Map<String, dynamic>))
          .watch();

  /// Inserts (empty id → new id) or updates a custom style; returns its id.
  Future<String> saveStyle(VerseStyle style) async {
    final s = style.id.isEmpty ? style.copyWith(id: const Uuid().v4()) : style;
    final existing = await (db.select(db.verseStyles)..where((t) => t.id.equals(s.id))).getSingleOrNull();
    await db
        .into(db.verseStyles)
        .insertOnConflictUpdate(
          VerseStylesCompanion.insert(
            id: s.id,
            name: s.name,
            json: jsonEncode(s.toJson()),
            createdAt: existing?.createdAt ?? DateTime.now(),
          ),
        );
    return s.id;
  }

  Future<void> deleteStyle(String id) => (db.delete(db.verseStyles)..where((t) => t.id.equals(id))).go();
}
