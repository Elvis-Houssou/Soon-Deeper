import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'database.dart';

const _uuid = Uuid();

class TreeNode {
  TreeNode(this.id, this.name, {this.noteCount = 0, List<TreeNode>? children}) : children = children ?? [];
  final String id;
  final String name;

  /// Notes outside the trash, descendants included.
  int noteCount;
  final List<TreeNode> children;
}

class SpeakerCount {
  const SpeakerCount(this.id, this.name, this.noteCount);
  final String id;
  final String name;
  final int noteCount;
}

/// Categories, themes and speakers. Deleting one never deletes a note.
class TaxonomyRepository {
  TaxonomyRepository(this.db);

  final AppDatabase db;

  // Categories ---------------------------------------------------------------

  Future<String> addCategory(String name, {String? parentId}) async {
    final id = _uuid.v4();
    await db.into(db.categories).insert(CategoriesCompanion.insert(id: id, name: name.trim(), parentId: Value(parentId)));
    return id;
  }

  Future<void> renameCategory(String id, String name) =>
      (db.update(db.categories)..where((t) => t.id.equals(id))).write(CategoriesCompanion(name: Value(name.trim())));

  /// Children and notes move up to the parent (or to no category).
  Future<void> deleteCategory(String id) => db.transaction(() async {
        final cat = await (db.select(db.categories)..where((t) => t.id.equals(id))).getSingleOrNull();
        if (cat == null) return;
        await (db.update(db.categories)..where((t) => t.parentId.equals(id)))
            .write(CategoriesCompanion(parentId: Value(cat.parentId)));
        await (db.update(db.notes)..where((t) => t.categoryId.equals(id)))
            .write(NotesCompanion(categoryId: Value(cat.parentId)));
        await (db.delete(db.categories)..where((t) => t.id.equals(id))).go();
      });

  Stream<List<TreeNode>> watchCategoryTree() {
    final counts = db.customSelect(
      'SELECT category_id AS k, id AS n FROM notes WHERE trashed_at IS NULL AND category_id IS NOT NULL',
      readsFrom: {db.notes, db.categories},
    );
    return counts.watch().asyncMap((rows) async {
      final cats = await (db.select(db.categories)
            ..orderBy([(t) => OrderingTerm.asc(t.position), (t) => OrderingTerm.asc(t.name)]))
          .get();
      return _tree([for (final c in cats) (c.id, c.name, c.parentId)], _countMap(rows));
    });
  }

  // Themes -------------------------------------------------------------------

  Future<String> addTheme(String name, {String? parentId}) async {
    final id = _uuid.v4();
    await db.into(db.themes).insert(ThemesCompanion.insert(id: id, name: name.trim(), parentId: Value(parentId)));
    return id;
  }

  Future<void> renameTheme(String id, String name) =>
      (db.update(db.themes)..where((t) => t.id.equals(id))).write(ThemesCompanion(name: Value(name.trim())));

  /// Only the note links disappear; sub-themes move up to the parent.
  Future<void> deleteTheme(String id) => db.transaction(() async {
        final th = await (db.select(db.themes)..where((t) => t.id.equals(id))).getSingleOrNull();
        if (th == null) return;
        await (db.update(db.themes)..where((t) => t.parentId.equals(id))).write(ThemesCompanion(parentId: Value(th.parentId)));
        await (db.delete(db.themes)..where((t) => t.id.equals(id))).go(); // links cascade
      });

  Stream<List<TreeNode>> watchThemeTree() {
    final counts = db.customSelect(
      'SELECT nt.theme_id AS k, nt.note_id AS n FROM note_themes nt JOIN notes n ON n.id = nt.note_id '
      'WHERE n.trashed_at IS NULL',
      readsFrom: {db.notes, db.noteThemes, db.themes},
    );
    return counts.watch().asyncMap((rows) async {
      final themes = await (db.select(db.themes)..orderBy([(t) => OrderingTerm.asc(t.name)])).get();
      return _tree([for (final t in themes) (t.id, t.name, t.parentId)], _countMap(rows));
    });
  }

  // Speakers -----------------------------------------------------------------

  /// Returns the existing id when the name already exists (case and outer
  /// spaces ignored).
  Future<String> addSpeaker(String name) async {
    final clean = name.trim();
    final existing = (await db.select(db.speakers).get())
        .where((s) => s.name.trim().toLowerCase() == clean.toLowerCase())
        .firstOrNull;
    if (existing != null) return existing.id;
    final id = _uuid.v4();
    await db.into(db.speakers).insert(SpeakersCompanion.insert(id: id, name: clean));
    return id;
  }

  Future<void> renameSpeaker(String id, String name) =>
      (db.update(db.speakers)..where((t) => t.id.equals(id))).write(SpeakersCompanion(name: Value(name.trim())));

  Future<void> deleteSpeaker(String id) => (db.delete(db.speakers)..where((t) => t.id.equals(id))).go();

  Stream<List<SpeakerCount>> watchSpeakers() => db
      .customSelect(
        'SELECT s.id, s.name, (SELECT COUNT(*) FROM note_speakers ns JOIN notes n ON n.id = ns.note_id '
        'WHERE ns.speaker_id = s.id AND n.trashed_at IS NULL) AS c FROM speakers s ORDER BY s.name COLLATE NOCASE',
        readsFrom: {db.speakers, db.noteSpeakers, db.notes},
      )
      .watch()
      .map((rows) => [for (final r in rows) SpeakerCount(r.read('id'), r.read('name'), r.read('c'))]);

  // Helpers ------------------------------------------------------------------

  Map<String, Set<String>> _countMap(List<QueryRow> rows) {
    final m = <String, Set<String>>{};
    for (final r in rows) {
      m.putIfAbsent(r.read<String>('k'), () => {}).add(r.read<String>('n'));
    }
    return m;
  }

  /// [direct] = note ids per node; a note tagged on a parent and a child counts once.
  List<TreeNode> _tree(List<(String, String, String?)> items, Map<String, Set<String>> direct) {
    final nodes = {for (final (id, name, _) in items) id: TreeNode(id, name)};
    final roots = <TreeNode>[];
    for (final (id, _, parent) in items) {
      final p = parent == null ? null : nodes[parent];
      p == null ? roots.add(nodes[id]!) : p.children.add(nodes[id]!);
    }
    Set<String> collect(TreeNode n) {
      final ids = {...?direct[n.id], for (final c in n.children) ...collect(c)};
      n.noteCount = ids.length;
      return ids;
    }

    roots.forEach(collect);
    return roots;
  }
}
