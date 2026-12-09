# Soon Deeper V1 — Plan 1 : fondations, versets et rangement

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Une app Flutter installable (iOS, Android, Windows, macOS) où l'on crée des notes en texte simple, qui détecte les versets, les range (catégories, thèmes, orateurs, versets, marque-pages) et les retrouve par recherche — avec l'identité Soon Deeper, thèmes clair/sombre, français/anglais.

**Architecture:** Flutter + Riverpod pour l'état, SQLite local via drift (FTS5 pour la recherche), aucun réseau. Le cœur testable est en Dart pur : le détecteur de références bibliques (`lib/verses/`) et les dépôts de données (`lib/data/`). L'éditeur de ce plan est un champ texte simple ; le Plan 2 le remplace par l'éditeur riche sans toucher au rangement (la colonne `plainText` reste la source de la recherche et des versets).

**Tech Stack:** Flutter stable (≥ 3.27), Dart ≥ 3.6, flutter_riverpod, drift + drift_flutter + sqlite3, go_router, shared_preferences, flutter_localizations + intl (gen-l10n, fichiers ARB), uuid.

**Spec:** `docs/superpowers/specs/2026-12-09-soon-deeper-design.md`

## Découpage de la V1 en plans

La V1 couvre plusieurs sous-systèmes indépendants ; chacun a son plan et livre une app qui marche :

1. **Ce plan** — fondations, détection des versets, rangement, recherche texte, thèmes, FR/EN.
2. Éditeur riche + palette Texte + styles rapides + 12 styles de versets + créateur de style (spec §4.1-1, §4.2).
3. Couche libre : stylet (outils, pression, lasso, formes) (spec §4.1-2).
4. Insérer & Page : images, autocollants, encadrés, séparateurs, 8 fonds de page (spec §4.1-3, §4.1-4 sauf musique).
5. Export PDF, sauvegarde/restauration en un fichier, écrans d'accueil, préparation des stores (spec §4.5 V1, §6.1).

## Prérequis (à faire par le porteur de projet, une fois)

- Installer Flutter stable (https://docs.flutter.dev/get-started/install/windows) et vérifier `flutter doctor` (Android Studio + Visual Studio « Desktop C++ » pour Windows). macOS/iOS se compilent sur un Mac.
- Confirmer l'identifiant d'app définitif avant la première publication (il ne peut plus changer ensuite). Ce plan utilise `com.soon.deeper`.

## Global Constraints

- Nom affiché : `Soon Deeper` ; package Dart : `soon_deeper` ; identifiant d'app : `com.soon.deeper` (à confirmer).
- Plateformes : iOS, iPadOS, Android, Windows, macOS. Pas de web, pas de Linux.
- Aucun compte, aucune connexion requise ; aucune donnée personnelle collectée ; aucune dépendance d'analytics.
- Couleurs : Abysse `#0B1530`, Profondeur `#0F3B4C`, Aqua `#5EE6D0` (accent sombre), Sarcelle `#0E7C70` (accent clair), Écume `#F7FAFC` (fond clair) ; surligneurs Corail `#FF8A6B`, Safran `#F6B93B`, Sauge `#8FBF9F`, Lilas `#A99BE6`, Bleu `#2F7CF6`.
- Polices embarquées dans `assets/fonts/` (jamais chargées depuis Internet) : Outfit (titres), Manrope (texte), Caveat (manuscrit). Licence OFL uniquement.
- Thème par défaut : suit l'appareil (`ThemeMode.system`), avec choix Clair / Sombre dans les réglages.
- Langues : français et anglais ; langue par défaut = celle de l'appareil, repli sur l'anglais.
- Ne jamais supprimer une note sans passer par la corbeille ; supprimer une catégorie, un thème ou un orateur ne supprime aucune note.
- Pas de texte biblique embarqué : on détecte des références, on ne fournit pas les versets.

## Review Focus

1. **Supprimer une catégorie/un thème/un orateur utilisé** → les notes restent, rattachées à la catégorie parente (ou sans catégorie) ; test dans Task 4.
2. **L'app est fermée ou mise en arrière-plan pendant la frappe** → le texte tapé est enregistré ; test dans Task 7.
3. **Faux positifs de versets** : « à 10:30 », « Jean 30:1 » (Jean n'a que 21 chapitres), « Jeanne 3:16 », « Marc a dit » → aucune référence ; « 1 Jean 4:8 » ne doit pas devenir « Jean 4:8 » ; tests dans Task 2.
4. **Recherche sans accents ni casse** : « esaie » trouve « Ésaïe », « PAIX » trouve « paix » ; « Rom 8 » trouve les notes citant Romains 8 ; test dans Task 3.
5. **Note sans titre** → sa première ligne sert de titre ; note entièrement vide → « Sans titre » / « Untitled » ; test dans Task 6.

---

### Task 1 : Projet, identité visuelle, langues, réglages

**Files:**
- Create: projet via `flutter create --org com.soon --project-name soon_deeper --platforms ios,android,windows,macos .` à la racine `Deeper/`
- Create: `lib/main.dart`, `lib/app/app.dart`, `lib/app/theme.dart`, `lib/app/settings.dart`, `lib/app/providers.dart`
- Create: `l10n.yaml`, `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb`
- Create: `assets/fonts/` (Outfit, Manrope, Caveat — fichiers variables TTF depuis `github.com/google/fonts/tree/main/ofl/`), déclarés dans `pubspec.yaml`
- Create: `docs/maquettes/` (copier `identite-v2-fusion.html` et `mise-en-forme-v1.html` depuis `.superpowers/brainstorm/3898-1796822119/content/`), `.gitignore` += `.superpowers/`
- Test: `test/app/app_test.dart`, `test/app/settings_test.dart`

**Interfaces:**
- Produces:
  - `class SdColors` (constantes `abyss`, `deep`, `aqua`, `teal`, `foam`, `coral`, `saffron`, `sage`, `lilac`, `blue`)
  - `ThemeData buildLightTheme()`, `ThemeData buildDarkTheme()` — primaire clair = `teal`, primaire sombre = `aqua`, fond clair = `foam`, fond sombre = `abyss` ; titres Outfit, texte Manrope.
  - `enum Paper { grid, blank }`
  - `class AppSettings { ThemeMode themeMode; Locale? locale; Paper defaultPaper; }`
  - `final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>` avec `setThemeMode`, `setLocale`, `setDefaultPaper`, persistés via shared_preferences (clés `theme_mode`, `locale`, `default_paper`).
  - `class SoonDeeperApp extends ConsumerWidget` (MaterialApp.router).

- [ ] **Step 1 : Initialiser** `git init`, créer le projet Flutter, ajouter les dépendances, les polices, `docs/maquettes/`, `.gitignore`. Run: `flutter analyze` → Expected: `No issues found!`

- [ ] **Step 2 : Écrire les tests qui échouent**

```dart
// test/app/settings_test.dart
test('par défaut : thème système, langue appareil, papier quadrillé', () async {
  SharedPreferences.setMockInitialValues({});
  final c = ProviderContainer();
  final s = c.read(settingsProvider);
  expect(s.themeMode, ThemeMode.system);
  expect(s.locale, isNull);
  expect(s.defaultPaper, Paper.grid);
});
test('le choix du thème sombre est persisté', () async {
  SharedPreferences.setMockInitialValues({});
  final c = ProviderContainer();
  await c.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
  final prefs = await SharedPreferences.getInstance();
  expect(prefs.getString('theme_mode'), 'dark');
});

// test/app/app_test.dart
testWidgets('l’app démarre en français avec le titre de la bibliothèque', (t) async {
  await t.pumpWidget(testApp(locale: const Locale('fr')));   // helper de test/helpers.dart
  await t.pumpAndSettle();
  expect(find.text('Mes notes'), findsOneWidget);
});
testWidgets('l’app démarre en anglais', (t) async {
  await t.pumpWidget(testApp(locale: const Locale('en')));
  await t.pumpAndSettle();
  expect(find.text('My notes'), findsOneWidget);
});
```

- [ ] **Step 3 : Run** `flutter test test/app` → Expected: FAIL (symboles absents)
- [ ] **Step 4 : Implémenter** thème, réglages, ARB (clé `libraryTitle` : fr « Mes notes », en « My notes ») et une page d'accueil provisoire affichant `libraryTitle`. Placer le helper `testApp({Locale? locale})` dans `test/helpers.dart` : il crée un `ProviderScope` (à partir de Task 3, avec `databaseProvider` remplacé par `AppDatabase.memory()`). Les tâches suivantes y ajoutent leurs helpers (`seedNote`, `trashIn`, `searchIn`, `openNote`, `goTo`, `FakeNoteRepository`), chacun appelant directement le dépôt ou le routeur correspondant.
- [ ] **Step 5 : Run** `flutter test test/app` → Expected: PASS
- [ ] **Step 6 : Commit** `git commit -m "feat: scaffold Soon Deeper with brand theme, l10n and settings"`

---

### Task 2 : Détection des références bibliques (Dart pur)

**Files:**
- Create: `lib/verses/bible_books.dart`, `lib/verses/book_names_fr.dart`, `lib/verses/book_names_en.dart`, `lib/verses/verse_ref.dart`, `lib/verses/verse_parser.dart`
- Test: `test/verses/verse_parser_test.dart`

**Interfaces:**
- Produces:
  - `class BibleBook { final String osis; final int order; final int chapters; }` ; `const List<BibleBook> bibleBooks` (66 livres, ordre protestant, identifiants OSIS : `GEN`…`REV` avec `1CO`, `JHN`, `PHP`, `PHM`, `PSA`, `ISA`…) ; `BibleBook? bookByOsis(String osis)`.
  - `const Map<String, List<String>> bookNamesFr`, `bookNamesEn` : OSIS → [nom affiché, puis alias/abréviations].
  - `class VerseRef { final String book; final int chapter; final int? verseStart; final int? verseEnd; }` avec `==`/`hashCode`.
  - `class VerseMatch { final VerseRef ref; final int start; final int end; }` (positions dans le texte).
  - `List<VerseMatch> findVerseRefs(String text)` — toutes les langues à la fois.
  - `String formatVerseRef(VerseRef ref, String languageCode)` → `"Jean 3:16-18"`, `"Psalms 23"`.

Alias minimum à couvrir (le reste suit les abréviations usuelles de la Segond et de la NIV) : FR `Jean/Jn`, `1 Jean/1 Jn`, `Philippiens/Ph/Phil`, `Philémon/Phm`, `Psaumes/Psaume/Ps`, `Ésaïe/Esaie/Es/Is`, `1 Corinthiens/1 Co/1 Cor`, `Romains/Rm/Rom`, `Matthieu/Mt/Mat`, `Marc/Mc`, `Juges/Jg` ; EN `John/Jn/Jhn`, `1 John/1 Jn`, `Philippians/Phil/Php`, `Philemon/Phm`, `Psalms/Psalm/Ps/Psa`, `Isaiah/Isa`, `1 Corinthians/1 Cor`, `Romans/Rom`, `Matthew/Matt/Mt`, `Mark/Mk`, `Judges/Judg`. Les chiffres romains `I/II/III` et `1er/1re` sont acceptés pour les livres numérotés.

- [ ] **Step 1 : Écrire les tests qui échouent**

```dart
VerseRef r(String b, int c, [int? s, int? e]) => VerseRef(b, c, s, e);
List<VerseRef> refs(String t) => findVerseRefs(t).map((m) => m.ref).toList();

test('formes de base FR', () {
  expect(refs('Lire Jean 3:16 ce soir'), [r('JHN', 3, 16)]);
  expect(refs('Jn 3.16-18'), [r('JHN', 3, 16, 18)]);
  expect(refs('1 Co 13'), [r('1CO', 13)]);
  expect(refs('Ps 23'), [r('PSA', 23)]);
  expect(refs('Romains 8:28-39'), [r('ROM', 8, 28, 39)]);
  expect(refs('Philippiens 4:7'), [r('PHP', 4, 7)]);
});
test('anglais et français donnent le même passage', () {
  expect(refs('John 3:16'), refs('Jean 3:16'));
});
test('accents et casse ignorés', () {
  expect(refs('Esaie 26:3'), [r('ISA', 26, 3)]);
  expect(refs('ésaïe 26:3'), [r('ISA', 26, 3)]);
  expect(refs('JEAN 3:16'), [r('JHN', 3, 16)]);
});
test('livres numérotés non confondus', () {
  expect(refs('1 Jean 4:8'), [r('1JN', 4, 8)]);
  expect(refs('I Jean 4:8'), [r('1JN', 4, 8)]);
});
test('Philippiens et Philémon distingués', () {
  expect(refs('Ph 4:7'), [r('PHP', 4, 7)]);
  expect(refs('Phm 1:6'), [r('PHM', 1, 6)]);
});
test('faux positifs rejetés', () {
  expect(refs('rendez-vous à 10:30'), isEmpty);
  expect(refs('Jean 30:1'), isEmpty);       // Jean a 21 chapitres
  expect(refs('Jeanne 3:16'), isEmpty);
  expect(refs('Marc a dit que'), isEmpty);
  expect(refs('Jean 0:1'), isEmpty);
});
test('plusieurs références et positions', () {
  final m = findVerseRefs('Voir Jean 3:16 et Rm 8:1.');
  expect(m.map((x) => x.ref), [r('JHN', 3, 16), r('ROM', 8, 1)]);
  expect('Voir Jean 3:16 et Rm 8:1.'.substring(m[0].start, m[0].end), 'Jean 3:16');
});
test('formatage', () {
  expect(formatVerseRef(r('JHN', 3, 16, 18), 'fr'), 'Jean 3:16-18');
  expect(formatVerseRef(r('PSA', 23), 'en'), 'Psalms 23');
});
```

- [ ] **Step 2 : Run** `flutter test test/verses` → Expected: FAIL
- [ ] **Step 3 : Implémenter.** Approche : normaliser le texte (minuscules + suppression des diacritiques) en conservant une table de correspondance des positions vers le texte d'origine ; construire une seule expression régulière à partir de tous les alias normalisés, triés du plus long au plus court, de la forme `(?<![\p{L}\d])(<alias>)\.?\s*(\d{1,3})(?:\s*[:.,]\s*(\d{1,3})(?:\s*[-–]\s*(\d{1,3}))?)?(?![\p{L}\d])` (avec `unicode: true`) ; rejeter un chapitre hors `1..chapters` ou un verset 0, ou une fin < début.
- [ ] **Step 4 : Run** `flutter test test/verses` → Expected: PASS
- [ ] **Step 5 : Commit** `git commit -m "feat: detect Bible references in FR and EN"`

---

### Task 3 : Base de données, notes, corbeille, recherche

**Files:**
- Create: `lib/data/database.dart` (tables drift + `AppDatabase`), `lib/data/models.dart`, `lib/data/note_repository.dart`
- Modify: `lib/app/providers.dart` (providers `databaseProvider`, `noteRepositoryProvider`)
- Test: `test/data/note_repository_test.dart`

**Interfaces:**
- Consumes: `findVerseRefs`, `VerseRef`, `Paper` (Tasks 1-2)
- Produces:
  - Tables : `notes(id TEXT PK uuid, title TEXT, plainText TEXT, documentJson TEXT NULL, paper TEXT, categoryId TEXT NULL, eventLabel TEXT NULL, createdAt, updatedAt, trashedAt NULL)`, `categories(id, name, parentId NULL, position)`, `themes(id, name, parentId NULL)`, `speakers(id, name)`, `noteThemes(noteId, themeId)`, `noteSpeakers(noteId, speakerId)`, `noteVerses(noteId, book, chapter, verseStart NULL, verseEnd NULL)`, `bookmarks(id, noteId, offset NULL, label NULL, createdAt)`, table virtuelle FTS5 `notesFts(title, plainText)` avec `tokenize='unicode61 remove_diacritics 2'`.
  - `AppDatabase.memory()` (tests), `AppDatabase.open()` (fichier `soon_deeper.sqlite` via drift_flutter).
  - `class NoteSummary { String id; String title; String excerpt; DateTime updatedAt; List<VerseRef> verses; String? categoryName; List<String> themeNames; bool bookmarked; }`
  - `class NoteDetail { String id; String title; String plainText; Paper paper; String? categoryId; String? eventLabel; List<String> themeIds; List<String> speakerIds; DateTime createdAt; DateTime updatedAt; }`
  - `class NoteFilter { String? categoryId; String? themeId; String? speakerId; String? verseBook; int? verseChapter; bool bookmarkedOnly; }` (sous-catégories et sous-thèmes inclus).
  - `NoteRepository(AppDatabase db)` :
    `Future<String> createNote({Paper paper = Paper.grid})`,
    `Future<NoteDetail?> getNote(String id)`,
    `Future<void> saveContent(String id, {required String title, required String plainText})` (met à jour `updatedAt`, FTS et `noteVerses` à partir de `findVerseRefs`),
    `Future<void> setCategory(String id, String? categoryId)`, `setThemes(String id, List<String> themeIds)`, `setSpeakers(String id, List<String> speakerIds)`, `setEventLabel(String id, String? label)`, `setPaper(String id, Paper paper)`,
    `Stream<List<NoteSummary>> watchNotes(NoteFilter filter)` (hors corbeille, tri `updatedAt` décroissant),
    `Future<List<NoteSummary>> search(String query)`,
    `Future<void> trashNote(String id)`, `restoreNote(String id)`, `Stream<List<NoteSummary>> watchTrash()`, `Future<int> purgeTrashedBefore(DateTime cutoff)`.
  - Extrait (`excerpt`) : 140 premiers caractères de `plainText` sans retours à la ligne ; titre vide → première ligne non vide de `plainText`, sinon chaîne vide (l'UI affiche « Sans titre »).

- [ ] **Step 1 : Écrire les tests qui échouent**

```dart
late AppDatabase db; late NoteRepository notes;
setUp(() { db = AppDatabase.memory(); notes = NoteRepository(db); });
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
```

- [ ] **Step 2 : Run** `dart run build_runner build -d` puis `flutter test test/data/note_repository_test.dart` → Expected: FAIL. Si `AppDatabase.memory()` ne trouve pas SQLite sous Windows, utiliser `sqlite3` ≥ 2.7 (bibliothèque native fournie automatiquement) avant de continuer.
- [ ] **Step 3 : Implémenter** tables, `AppDatabase`, `NoteRepository`. Pour `search` : si `findVerseRefs(query)` renvoie une référence, filtrer par `noteVerses` (livre + chapitre) ; sinon requête FTS5 sur chaque mot suffixé de `*`, unie aux notes dont un orateur, un thème ou la catégorie contient la requête (comparaison sans accents).
- [ ] **Step 4 : Run** `flutter test test/data` → Expected: PASS
- [ ] **Step 5 : Commit** `git commit -m "feat: local database, notes, trash and accent-insensitive search"`

---

### Task 4 : Catégories, thèmes, orateurs

**Files:**
- Create: `lib/data/taxonomy_repository.dart`
- Modify: `lib/app/providers.dart` (`taxonomyRepositoryProvider`)
- Test: `test/data/taxonomy_repository_test.dart`

**Interfaces:**
- Consumes: `AppDatabase`, `NoteRepository` (Task 3)
- Produces:
  - `class TreeNode { String id; String name; int noteCount; List<TreeNode> children; }` (`noteCount` inclut les descendants, hors corbeille)
  - `class SpeakerCount { String id; String name; int noteCount; }`
  - `TaxonomyRepository(AppDatabase db)` :
    `Future<String> addCategory(String name, {String? parentId})`, `renameCategory(String id, String name)`, `deleteCategory(String id)`, `Stream<List<TreeNode>> watchCategoryTree()` ;
    `Future<String> addTheme(String name, {String? parentId})`, `renameTheme`, `deleteTheme(String id)`, `Stream<List<TreeNode>> watchThemeTree()` ;
    `Future<String> addSpeaker(String name)` (renvoie l'id existant si le nom existe déjà, sans tenir compte de la casse ni des espaces en bord), `renameSpeaker`, `deleteSpeaker(String id)`, `Stream<List<SpeakerCount>> watchSpeakers()`.
  - Suppression d'une catégorie : ses sous-catégories et ses notes passent à la catégorie parente (ou `null`). Thème/orateur supprimé : seules les associations disparaissent.

- [ ] **Step 1 : Écrire les tests qui échouent**

```dart
test('arbre de catégories avec comptes incluant les sous-catégories', () async {
  final med = await tax.addCategory('Méditations');
  final paix = await tax.addCategory('Paix', parentId: med);
  final id = await notes.createNote(); await notes.setCategory(id, paix);
  final tree = await tax.watchCategoryTree().first;
  expect(tree.single.name, 'Méditations');
  expect(tree.single.noteCount, 1);
  expect(tree.single.children.single.noteCount, 1);
});
test('supprimer une catégorie ne supprime aucune note', () async {
  final med = await tax.addCategory('Méditations');
  final paix = await tax.addCategory('Paix', parentId: med);
  final id = await notes.createNote(); await notes.setCategory(id, paix);
  await tax.deleteCategory(paix);
  expect((await notes.getNote(id))!.categoryId, med);
  await tax.deleteCategory(med);
  expect((await notes.getNote(id))!.categoryId, isNull);
});
test('supprimer un thème ou un orateur garde la note', () async {
  final th = await tax.addTheme('Foi'); final sp = await tax.addSpeaker('Past. Jean K.');
  final id = await notes.createNote();
  await notes.setThemes(id, [th]); await notes.setSpeakers(id, [sp]);
  await tax.deleteTheme(th); await tax.deleteSpeaker(sp);
  final n = await notes.getNote(id);
  expect(n, isNotNull); expect(n!.themeIds, isEmpty); expect(n.speakerIds, isEmpty);
});
test('pas de doublon d’orateur', () async {
  final a = await tax.addSpeaker('Past. Jean K.');
  expect(await tax.addSpeaker('  past. jean k. '), a);
});
test('filtrer par catégorie inclut les sous-catégories', () async {
  final med = await tax.addCategory('Méditations');
  final paix = await tax.addCategory('Paix', parentId: med);
  final id = await notes.createNote(); await notes.setCategory(id, paix);
  expect((await notes.watchNotes(NoteFilter(categoryId: med)).first).single.id, id);
});
```

- [ ] **Step 2 : Run** `flutter test test/data/taxonomy_repository_test.dart` → Expected: FAIL
- [ ] **Step 3 : Implémenter** `TaxonomyRepository` (transactions pour les suppressions) et le filtrage par descendants dans `NoteRepository.watchNotes` (CTE récursive SQL).
- [ ] **Step 4 : Run** `flutter test test/data` → Expected: PASS
- [ ] **Step 5 : Commit** `git commit -m "feat: categories, themes and speakers with safe deletion"`

---

### Task 5 : Index des versets et marque-pages

**Files:**
- Create: `lib/data/verse_index_repository.dart`, `lib/data/bookmark_repository.dart`
- Modify: `lib/app/providers.dart`
- Test: `test/data/verse_index_test.dart`, `test/data/bookmark_test.dart`

**Interfaces:**
- Consumes: `AppDatabase`, `NoteRepository`, `bookByOsis` (Tasks 2-3)
- Produces:
  - `class VerseIndexEntry { String book; int chapter; int noteCount; }`
  - `VerseIndexRepository(AppDatabase db).watchVerseIndex() → Stream<List<VerseIndexEntry>>` (une entrée par livre+chapitre, notes distinctes hors corbeille, tri par `BibleBook.order` puis chapitre)
  - `class BookmarkEntry { String id; String noteId; String noteTitle; int? offset; String? label; DateTime createdAt; }`
  - `BookmarkRepository(AppDatabase db)` : `Future<String> addBookmark(String noteId, {int? offset, String? label})`, `Future<void> removeBookmark(String id)`, `Stream<List<BookmarkEntry>> watchBookmarks()` (plus récent d'abord, hors notes en corbeille). `NoteFilter(bookmarkedOnly: true)` et `NoteSummary.bookmarked` reflètent ces marque-pages.

- [ ] **Step 1 : Écrire les tests qui échouent**

```dart
test('index trié dans l’ordre biblique, notes distinctes', () async {
  final a = await notes.createNote(); await notes.saveContent(a, title: '', plainText: 'Rm 8:1 et Rm 8:28');
  final b = await notes.createNote(); await notes.saveContent(b, title: '', plainText: 'Jean 3:16, Romains 8:37');
  final idx = await verses.watchVerseIndex().first;
  expect(idx.map((e) => '${e.book} ${e.chapter}:${e.noteCount}'), ['JHN 3:1', 'ROM 8:2']);
});
test('une note en corbeille sort de l’index', () async {
  final a = await notes.createNote(); await notes.saveContent(a, title: '', plainText: 'Ps 23');
  await notes.trashNote(a);
  expect(await verses.watchVerseIndex().first, isEmpty);
});
test('marque-page sur une note et à une position', () async {
  final a = await notes.createNote(); await notes.saveContent(a, title: 'Repos', plainText: 'Mt 11:28');
  await marks.addBookmark(a, offset: 3, label: 'À relire');
  final list = await marks.watchBookmarks().first;
  expect(list.single.noteTitle, 'Repos'); expect(list.single.offset, 3);
  expect((await notes.watchNotes(const NoteFilter(bookmarkedOnly: true)).first).single.id, a);
});
```

- [ ] **Step 2 : Run** `flutter test test/data` → Expected: FAIL
- [ ] **Step 3 : Implémenter** les deux dépôts.
- [ ] **Step 4 : Run** `flutter test test/data` → Expected: PASS
- [ ] **Step 5 : Commit** `git commit -m "feat: verse index and bookmarks"`

---

### Task 6 : Bibliothèque (rangement) responsive

**Files:**
- Create: `lib/app/router.dart`, `lib/library/library_screen.dart`, `lib/library/library_sidebar.dart`, `lib/library/note_card.dart`, `lib/library/library_controller.dart`
- Modify: `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb`, `lib/app/app.dart`
- Test: `test/library/library_screen_test.dart`

**Interfaces:**
- Consumes: tous les dépôts (Tasks 3-5)
- Produces:
  - Route `/` → `LibraryScreen` ; route `/note/:id` (Task 7) ; `/search` (Task 8) ; `/settings` (Task 8).
  - `final libraryFilterProvider = StateProvider<NoteFilter>`.
  - Disposition : largeur ≥ 840 px → barre latérale fixe (sections Catégories, Thèmes, Orateurs, Versets, Marque-pages, chacune avec ses comptes, comme la maquette `docs/maquettes/identite-v2-fusion.html` §5) + grille de cartes ; < 840 px → la barre latérale devient un tiroir (`Drawer`) et la grille une liste.
  - `NoteCard` : titre (Outfit), extrait, étiquettes des versets (corail), thèmes (sauge), date. Titre vide → `untitled` (fr « Sans titre », en « Untitled »).
  - Bouton flottant « + » (`Key('newNote')`) : crée une note avec `settings.defaultPaper` et ouvre `/note/<id>`.
  - Clés ARB ajoutées : `untitled`, `categories`, `themes`, `speakers`, `verses`, `bookmarks`, `trash`, `emptyLibrary` (fr « Aucune note pour l’instant. Touchez + pour commencer. »).

- [ ] **Step 1 : Écrire les tests qui échouent**

```dart
testWidgets('note sans titre affichée « Sans titre » avec son extrait', (t) async {
  final app = testApp(locale: const Locale('fr'));
  final id = await seedNote(app, title: '', plainText: 'Venez à moi, vous tous');  // helper dans test/helpers.dart
  await t.pumpWidget(app); await t.pumpAndSettle();
  expect(find.text('Sans titre'), findsNothing);   // titre déduit de la première ligne
  expect(find.text('Venez à moi, vous tous'), findsWidgets);
});
testWidgets('note vide affichée « Sans titre »', (t) async {
  final app = testApp(locale: const Locale('fr'));
  await seedNote(app, title: '', plainText: '');
  await t.pumpWidget(app); await t.pumpAndSettle();
  expect(find.text('Sans titre'), findsOneWidget);
});
testWidgets('toucher un verset de l’index filtre les notes', (t) async {
  t.view.physicalSize = const Size(1280, 800); t.view.devicePixelRatio = 1;
  final app = testApp(locale: const Locale('fr'));
  await seedNote(app, title: 'Vainqueurs', plainText: 'Romains 8:37');
  await seedNote(app, title: 'Amour', plainText: 'Jean 3:16');
  await t.pumpWidget(app); await t.pumpAndSettle();
  await t.tap(find.text('Romains 8')); await t.pumpAndSettle();
  expect(find.text('Vainqueurs'), findsOneWidget);
  expect(find.text('Amour'), findsNothing);
});
testWidgets('bibliothèque vide : message d’accueil', (t) async {
  await t.pumpWidget(testApp(locale: const Locale('fr'))); await t.pumpAndSettle();
  expect(find.textContaining('Touchez + pour commencer'), findsOneWidget);
});
```

- [ ] **Step 2 : Run** `flutter test test/library` → Expected: FAIL
- [ ] **Step 3 : Implémenter** l'écran, la barre latérale/tiroir, les cartes et le routeur ; libellés de versets via `formatVerseRef(ref, locale)` sans verset (« Romains 8 »).
- [ ] **Step 4 : Run** `flutter test` → Expected: PASS
- [ ] **Step 5 : Commit** `git commit -m "feat: responsive library with categories, themes, speakers, verses, bookmarks"`

---

### Task 7 : Écran de note (texte simple) avec enregistrement automatique

**Files:**
- Create: `lib/note/note_screen.dart`, `lib/note/note_editor_controller.dart`, `lib/note/note_metadata_sheet.dart`, `lib/note/paper_background.dart`
- Modify: ARB
- Test: `test/note/note_editor_controller_test.dart`, `test/note/note_screen_test.dart`

**Interfaces:**
- Consumes: `NoteRepository`, `TaxonomyRepository`, `BookmarkRepository`, `findVerseRefs`, `formatVerseRef`, `Paper`
- Produces:
  - `class NoteEditorController { NoteEditorController(NoteRepository repo, String noteId, {Duration debounce = const Duration(milliseconds: 600)}); void onChanged({required String title, required String plainText}); Future<void> flush(); void dispose(); }` — `onChanged` relance un minuteur ; `flush()` enregistre immédiatement s'il reste des changements ; `dispose()` appelle `flush()`.
  - `NoteScreen` : champ titre (Outfit 28) + champ texte multiligne ; à l'ouverture d'une note neuve, le curseur est déjà dans le texte (écrire tout de suite) ; fond `PaperBackground(paper)` (quadrillage 18 px, couleur `#EEF3F7` en clair, `#16244A` en sombre ; ou blanc/uni) ; barre du bas : versets détectés en puces (toucher → bibliothèque filtrée sur ce chapitre), bouton marque-page, bouton « Infos » ouvrant `NoteMetadataSheet` (catégorie, thèmes, orateurs avec création à la volée, événement, papier), menu « Mettre à la corbeille ».
  - L'écran appelle `flush()` sur `AppLifecycleState.inactive`/`paused` et en quittant.

- [ ] **Step 1 : Écrire les tests qui échouent**

```dart
test('enregistre après la pause de frappe', () => fakeAsync((fa) {
  final repo = FakeNoteRepository(); final c = NoteEditorController(repo, 'n1');
  c.onChanged(title: 'T', plainText: 'a'); c.onChanged(title: 'T', plainText: 'ab');
  fa.elapse(const Duration(milliseconds: 599)); expect(repo.saves, isEmpty);
  fa.elapse(const Duration(milliseconds: 2)); expect(repo.saves.single.plainText, 'ab');
}));
test('rien n’est perdu à la fermeture', () => fakeAsync((fa) {
  final repo = FakeNoteRepository(); final c = NoteEditorController(repo, 'n1');
  c.onChanged(title: 'T', plainText: 'dernier mot'); c.dispose(); fa.flushMicrotasks();
  expect(repo.saves.single.plainText, 'dernier mot');
}));
testWidgets('« + » ouvre une note prête à écrire', (t) async {
  await t.pumpWidget(testApp(locale: const Locale('fr'))); await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('newNote'))); await t.pumpAndSettle();
  final body = t.widget<TextField>(find.byKey(const Key('noteBody')));
  expect(body.focusNode!.hasFocus, isTrue);
});
testWidgets('mise en arrière-plan enregistre le texte', (t) async {
  final app = testApp(locale: const Locale('fr'));
  await t.pumpWidget(app); await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('newNote'))); await t.pumpAndSettle();
  await t.enterText(find.byKey(const Key('noteBody')), 'Psaume 23');
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused); await t.pump();
  expect((await searchIn(app, 'Psaume')).length, 1);   // helper : NoteRepository.search
});
testWidgets('les versets détectés apparaissent en puces', (t) async {
  final app = testApp(locale: const Locale('fr'));
  final id = await seedNote(app, title: 'Paix', plainText: 'Philippiens 4:7');
  await t.pumpWidget(app); await openNote(t, id);
  expect(find.text('Philippiens 4:7'), findsWidgets);
});
```

- [ ] **Step 2 : Run** `flutter test test/note` → Expected: FAIL
- [ ] **Step 3 : Implémenter** contrôleur, écran, feuille d'infos et fond de papier. `FakeNoteRepository` (dans `test/helpers.dart`) enregistre les appels à `saveContent`.
- [ ] **Step 4 : Run** `flutter test` → Expected: PASS
- [ ] **Step 5 : Commit** `git commit -m "feat: note screen with autosave, metadata and detected verses"`

---

### Task 8 : Recherche, réglages, corbeille, vérification sur appareils

**Files:**
- Create: `lib/search/search_screen.dart`, `lib/settings/settings_screen.dart`, `lib/library/trash_screen.dart`
- Modify: ARB, `lib/app/router.dart`
- Test: `test/search/search_screen_test.dart`, `test/settings/settings_screen_test.dart`

**Interfaces:**
- Consumes: `NoteRepository.search`, `watchTrash`, `restoreNote`, `purgeTrashedBefore`, `settingsProvider`
- Produces:
  - `SearchScreen` : champ de recherche (indice fr « Rechercher dans les notes, les versets, les orateurs… »), résultats en `NoteCard`, requête relancée 250 ms après la dernière frappe.
  - `SettingsScreen` : Thème (Automatique / Clair / Sombre), Langue (Appareil / Français / English), Papier par défaut (Quadrillé / Blanc), lien Corbeille.
  - `TrashScreen` : restaurer ou supprimer définitivement (confirmation obligatoire) ; au démarrage de l'app, `purgeTrashedBefore(now - 30 jours)`.

- [ ] **Step 1 : Écrire les tests qui échouent**

```dart
testWidgets('la recherche trouve sans accent', (t) async {
  final app = testApp(locale: const Locale('fr'));
  await seedNote(app, title: 'Ésaïe 26', plainText: 'paix parfaite');
  await t.pumpWidget(app); await t.pumpAndSettle();
  await goTo(t, '/search');
  await t.enterText(find.byType(TextField), 'esaie');
  await t.pump(const Duration(milliseconds: 300)); await t.pumpAndSettle();
  expect(find.text('Ésaïe 26'), findsOneWidget);
});
testWidgets('passer en anglais change l’interface', (t) async {
  await t.pumpWidget(testApp(locale: const Locale('fr'))); await t.pumpAndSettle();
  await goTo(t, '/settings');
  await t.tap(find.text('English')); await t.pumpAndSettle();
  expect(find.text('Settings'), findsOneWidget);
});
testWidgets('suppression définitive demande confirmation', (t) async {
  final app = testApp(locale: const Locale('fr'));
  final id = await seedNote(app, title: 'À jeter', plainText: '');
  await trashIn(app, id);
  await t.pumpWidget(app); await goTo(t, '/trash');
  await t.tap(find.byTooltip('Supprimer définitivement')); await t.pumpAndSettle();
  expect(find.textContaining('irréversible'), findsOneWidget);
});
```

- [ ] **Step 2 : Run** `flutter test` → Expected: FAIL
- [ ] **Step 3 : Implémenter** les trois écrans et la purge au démarrage.
- [ ] **Step 4 : Run** `flutter test` → Expected: PASS ; `flutter analyze` → `No issues found!`
- [ ] **Step 5 : Vérifier sur appareils** `flutter run -d windows` puis sur un téléphone Android (`flutter run -d <id>`) : créer une note « Jean 3:16 », la ranger dans « Méditations › Paix » avec un orateur, la retrouver par la recherche « jean », par l'index des versets et par la catégorie ; basculer clair/sombre et FR/EN ; fermer l'app pendant la frappe puis rouvrir → le texte est là.
- [ ] **Step 6 : Commit** `git commit -m "feat: search, settings and trash"`
