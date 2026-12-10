# Soon Deeper V1 — Plan 5 : sauvegarde, export PDF, premier lancement — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Close V1 with a complete, restorable backup in one open file, PDF export of a note or a notebook in A4/Letter pages, and the three-screen first launch.

**Architecture:**
- **Backup:** a plain zip (`backup.json` holding every table through drift's generated `toJson`, plus `images/<ref>`), built and read by one pure service. Restoring *merges* by id and never deletes anything.
- **PDF:**
  - Each note is rendered with the real widgets (read-only document, free layer, background) at a fixed width in an export screen.
  - The page is captured one A4/Letter slice at a time from the repaint layer, cut between blocks.
  - The slices are placed as images in a `pdf` document.
- **Onboarding:** settings are now loaded before `runApp`, so the router can redirect to `/welcome` until the person has finished it.

**Tech Stack:** Flutter 3.50, Riverpod 3, drift 2.35, super_editor 0.3.0-dev.52 (`SuperReader`), new pub.dev packages `pdf`, `archive`, `file_picker`.

**Spec:** `docs/superpowers/specs/2026-12-09-soon-deeper-design.md` (§4.1 export A4/Lettre, §4.5 export et sauvegarde, §6.1 premier lancement, §7 données).

## Global Constraints

- **pub.dev packages only.** No dependency from git (the auto-mode classifier refuses them). Add with `flutter pub add pdf archive file_picker`.
- **All text through the ARB files**, FR and EN. No hard-coded user-facing text.
- **Spec §7, Données:** « format de sauvegarde ouvert et documenté, pour que l'utilisateur ne perde jamais ses notes ».
  - The format is described in `docs/formats/sauvegarde-v1.md`.
  - A restore **never deletes or overwrites** a more recent local note.
- **Spec §4.5, Export:** « PDF (une note ou un carnet) … sauvegarde complète en un fichier (restaurable) ».
  - A « carnet » (notebook) is the list the library is showing (current filter: all, a category, a theme, a speaker, a verse or bookmarks), in the order shown.
- **Spec §4.1:** « export en pages A4/Lettre ». A4 is the default; Lettre is offered in the export screen.
- **Spec §6.1, Premier lancement:**
  - « 3 écrans d'accueil (écrire librement · versets reconnus · tout retrouver), choix de la langue et du thème, choix du papier par défaut. Pas de compte. »
  - The welcome screens have no sign-in and no network.
- **Brand:** Outfit Light for the « soon / deeper » word mark, colours `SdColors`. The final SVG symbol does not exist yet, so the word mark stands alone.
- **The image file name is a trust boundary.** A `ref` read from a note or a backup must match `^[A-Za-z0-9-]{1,64}(\.[a-z0-9]{1,5})?$`. Any other value never reaches the file system.
- **Code style:** keys for the tests as listed in each task. Format with `dart format -l 120` on touched files only.

## Review Focus

1. **Backup from a newer version, or not a backup** (another zip, a truncated file) → clear message, nothing changed in the database or the image folder. Test in Task 1.
2. **Hostile names in a backup** (`../../x`, `a/b.png`, absolute paths in the zip or in `ref`) → those entries are ignored, and no file is written outside `images/`. Test in Task 1.
3. **Restoring onto a device that already has notes** → local notes not in the backup stay; a local note edited more recently than its backup copy keeps the local version. Test in Task 1.
4. **Long note in the PDF** (several A4 pages, a verse block at a page edge) → no text line cut in half: the breaks fall between blocks unless a single block is taller than a page. Test in Task 3.
5. **Existing users and tests skip onboarding**, and the language or theme chosen on the welcome screen applies immediately. The first frame never flashes the library before the welcome screen. Test in Task 5.

---

### Task 1: Backup service and documented format

**Files:**
- Create: `lib/backup/backup.dart`, `docs/formats/sauvegarde-v1.md`
- Modify: `lib/data/image_store.dart` (validation, `writeFile`, `listRefs`), `pubspec.yaml`
- Test: `test/backup/backup_test.dart`, `test/data/image_store_test.dart`

**Interfaces:**
- Consumes:
  - `AppDatabase` and its tables (`notes`, `categories`, `themes`, `speakers`, `noteThemes`, `noteSpeakers`, `noteVerses`, `bookmarks`, `verseStyles`);
  - the generated `toJson()` / `fromJson()` of each row class;
  - `ImageStore`.
- Produces:
  - `bool isValidImageRef(String ref)`, in `image_store.dart`, using the Global Constraints pattern.
  - `ImageStore.fileFor(ref)` maps an invalid ref to `<images>/_invalid_`, a file that never exists.
  - `Future<void> ImageStore.writeFile(String ref, List<int> bytes)` throws `ArgumentError` on an invalid ref.
  - `Future<List<String>> ImageStore.listRefs()`.
  - `const backupFormat = 'soon-deeper-backup'`, `const backupVersion = 1`.
  - `Future<Uint8List> createBackup(AppDatabase db, ImageStore store, {DateTime? now})`.
  - `class RestoreSummary { final int added, updated, kept; }`
    - `added`: notes that were not on the device;
    - `updated`: the backup copy was more recent;
    - `kept`: the local copy was more recent or the same.
  - `enum BackupError { notABackup, newerVersion, damaged }` and `class BackupException implements Exception { final BackupError error; }`.
  - `Future<RestoreSummary> restoreBackup(AppDatabase db, ImageStore store, Uint8List bytes)`.

**Format (written in full in `sauvegarde-v1.md`):**
- A zip with `backup.json` = `{"format":"soon-deeper-backup","v":1,"createdAt":<ms>,"tables":{"notes":[…],"categories":[…], …}}`.
- Each row is what drift's `toJson()` gives.
- One entry `images/<ref>` per image file of the store.
- Ink inside `notes[].inkJson` is the format of `docs/formats/encre-v1.md`. Notes are in the super_editor document JSON already documented there.
- Settings (theme, language, default paper) are not in the backup: they belong to the device.

**Restore rules:**
- Read and validate everything before writing anything.
- Write the images first, skipping refs that already exist with the same size.
- Then one drift transaction:
  - taxonomy rows, verse styles and bookmarks: insert-or-ignore by primary key;
  - notes: insert when absent; replace only when `backup.updatedAt > local.updatedAt`;
  - link tables (`noteThemes`, `noteSpeakers`, `noteVerses`) of a note: replaced only when that note was added or replaced.
- A failure inside the transaction leaves the database as it was. Images already written are orphans that the startup clean-up removes.

- [ ] **Step 1: Write the failing tests** (`test/backup/backup_test.dart`, in-memory `AppDatabase` plus a temp-dir `ImageStore`)
  - 'aller-retour complet' : a note with a category, two themes, a speaker, a verse, a bookmark, a custom verse style, ink with one image item and a photo background. `createBackup`, then `restoreBackup` into an empty database and store. The note detail is equal field by field, both image files exist with the same bytes, and `RestoreSummary(added: 1, updated: 0, kept: 0)`.
  - 'fusion : rien de local ne disparaît' : the device has notes A and B. The backup has A' (newer than A) and C. After restore: A has A's title from the backup, B is unchanged, C exists. Summary `added 1, updated 1, kept 0`.
  - 'fusion : la note locale plus récente est gardée' : the backup copy is older. The local title stays and the summary says `kept 1`.
  - 'version plus récente refusée' : `backup.json` with `"v":2` throws `BackupException(newerVersion)`. Row counts and the image listing are unchanged.
  - 'pas une sauvegarde' : random bytes, then a zip without `backup.json`. Both throw `notABackup`.
  - 'sauvegarde abîmée' : a valid zip whose `notes[0]` lacks `id`. It throws `damaged`, and the database is unchanged even though rows before it were valid.
  - 'noms hostiles ignorés' : zip entries `images/../evil.png`, `images/a/b.png` and `/abs.png`. Nothing is written outside the store's `images/` folder (check the temp root), and those names do not appear in `listRefs()`.
  - In `image_store_test.dart` — 'ref invalide jamais sur le disque' : `fileFor('../x').path` ends with `_invalid_`; `writeFile('..\\x', …)` throws `ArgumentError`.

- [ ] **Step 2: Run them to verify they fail**
  Run: `timeout 300 flutter test test/backup test/data/image_store_test.dart`
  Expected: compilation FAIL (`createBackup` not defined).

- [ ] **Step 3: Implement** `lib/backup/backup.dart`, the `ImageStore` additions and `docs/formats/sauvegarde-v1.md`, following the Interfaces and the Restore rules above.
  - Use `ZipEncoder` / `ZipDecoder` from `archive`.
  - Decode JSON and build every row (`Note.fromJson` …) before opening the transaction, so a damaged row fails before any write.

- [ ] **Step 4: Run the tests to verify they pass**
  Run: `timeout 300 flutter test test/backup test/data`
  Expected: `All tests passed!`

- [ ] **Step 5: Commit** — `feat: open backup format with non-destructive restore`

---

### Task 2: Backup in Settings

**Files:**
- Create: `lib/backup/file_io.dart`
- Modify: `lib/settings/settings_screen.dart`, `lib/main.dart` (startup clean-up hardening), `lib/l10n/*.arb`
- Test: `test/settings/backup_settings_test.dart`

**Interfaces:**
- Consumes: Task 1 (`createBackup`, `restoreBackup`, `RestoreSummary`, `BackupException`).
- Produces:
  - `typedef SaveBytes = Future<bool> Function(BuildContext, Uint8List bytes, String fileName, String extension);` returns true when written.
  - `typedef PickBytes = Future<Uint8List?> Function(BuildContext, String extension);`
  - `final saveBytesProvider = Provider<SaveBytes>(…)` and `final pickBytesProvider = Provider<PickBytes>(…)`.
    - Default behaviour: `FilePicker.platform.saveFile(fileName:, bytes:, type: FileType.custom, allowedExtensions: [extension])`.
    - On desktop, if the returned path does not exist after the call, write the bytes to it.
    - `pickFiles(withData: true, …)`, falling back to reading `files.single.path`.
  - Task 4 reuses `saveBytesProvider` for PDFs.

- [ ] **Step 1: Write the failing tests** (fake `saveBytesProvider` / `pickBytesProvider` passed through `testApp(overrides:)`)
  - 'créer une sauvegarde' :
    - tap `backupCreate`;
    - the fake receives a file name matching `soon-deeper-sauvegarde-\d{4}-\d{2}-\d{2}\.zip` (FR), or `soon-deeper-backup-….zip` (EN);
    - the bytes restore cleanly into a fresh database;
    - snackbar « Sauvegarde enregistrée ».
  - 'restaurer : résumé affiché' :
    - the fake picker returns a backup holding one new note;
    - tap `backupRestore`;
    - the confirmation dialog reads « Les notes de la sauvegarde seront ajoutées. Aucune note de cet appareil ne sera supprimée. » and is confirmed with `backupRestoreOk`;
    - snackbar « Restauration terminée : 1 ajoutée, 0 mise à jour » (EN: « Restore complete: 1 added, 0 updated »);
    - the library shows the note.
  - 'restaurer : fichier refusé' : the picker returns `"v":2` content. Message « Cette sauvegarde vient d'une version plus récente de Soon Deeper. Mettez l'application à jour. » and nothing changes. Also check the `notABackup` message « Ce fichier n'est pas une sauvegarde Soon Deeper. » and the `damaged` message « Cette sauvegarde est abîmée. Rien n'a été modifié. »
  - 'annuler le choix du fichier ne fait rien' : the picker returns null, so no dialog and no snackbar.

- [ ] **Step 2: Run them to verify they fail**
  Run: `timeout 300 flutter test test/settings/backup_settings_test.dart`
  Expected: FAIL (`backupCreate` not found).

- [ ] **Step 3: Implement**
  - A « Sauvegarde » section in Settings with two `ListTile`s, keys `backupCreate` and `backupRestore`. Restore asks for confirmation first, then shows a progress indicator while it runs.
  - Startup clean-up hardening (review minors from plan 4):
    - `main.dart` takes the store listing **before** `allImageRefs()` and only deletes listed files older than 10 minutes;
    - each delete and the whole job are wrapped in `try/catch` (errors to `debugPrint`).
    - Add `ImageStore.collectGarbage(Set<String> referenced, {Duration minAge = Duration.zero})` for this.

- [ ] **Step 4: Run the tests to verify they pass**
  Run: `timeout 300 flutter test test/settings test/data`
  Expected: `All tests passed!`

- [ ] **Step 5: Commit** — `feat: create and restore a backup from Settings`

---

### Task 3: PDF engine — render, break between blocks, capture

**Files:**
- Create: `lib/export/page_breaks.dart`, `lib/export/note_export_view.dart`, `lib/export/pdf_builder.dart`
- Modify: `pubspec.yaml`
- Test: `test/export/page_breaks_test.dart`, `test/export/pdf_builder_test.dart`

**Interfaces:**
- Consumes:
  - `noteStylesheet`, the component builders `note_screen.dart` uses (verse, boxed paragraph, separator, defaults) and `resolveVerseStyle`;
  - `PaperBackground` and `paperIsDark` with `Brightness.light`;
  - `InkPainter`, `PageItemContent`, `inkScale`, `inkFromJson`, `documentFromJson` (or the existing note-document reader).
- Produces:
  - `enum PdfPaper { a4, letter }` with `PdfPageFormat get format` (`PdfPageFormat.a4` / `PdfPageFormat.letter`).
  - `const exportWidth = 720.0`: logical width of the rendered note.
  - `List<double> pageBreaks({required List<double> blockBottoms, required double pageHeight, required double total})`. It returns the y of each page start (first is 0). Each page ends at the largest block bottom ≤ start + pageHeight that is > start + pageHeight / 3. When no such bottom exists, it cuts at start + pageHeight.
  - `class NoteExportView extends StatefulWidget { final NoteDetail note; final GlobalKey boundaryKey; }`:
    - title, then `SuperReader` with the note's document, stylesheet and builders, then the free layer (items and ink) in a `Stack`, all over `PaperBackground`;
    - wrapped in a `RepaintBoundary(key: boundaryKey)` of width `exportWidth`, light app theme (local dark theme when `paperIsDark`);
    - `List<double> blockBottoms()` reads each node's rect from the reader's `DocumentLayout`, in boundary coordinates, plus the bottom of the title.
    - If `SuperReader` cannot take the stylesheet or builders in 0.3.0-dev.52, use a `SuperEditor` with no focus node, no IME and `IgnorePointer`. Ledger it as a ruling.
  - `Future<List<Uint8List>> capturePages(RenderRepaintBoundary boundary, List<double> breaks, {double pixelRatio = 2})`: one PNG per page from `(boundary.debugLayer! as OffsetLayer).toImage(Rect.fromLTWH(0, top, exportWidth, bottom - top), pixelRatio:)`, never the whole note in one image.
  - `Future<Uint8List> buildPdf(List<List<Uint8List>> notesPages, PdfPaper paper)`:
    - each image on its own page with 36 pt margins, scaled to the content width;
    - each note starts on a new page.

- [ ] **Step 1: Write the failing tests**
  - `page_breaks_test.dart`:
    - 'coupe entre les blocs' : `blockBottoms [100, 250, 420, 600, 790]`, `pageHeight 500`, `total 790` gives `[0, 420]`.
    - 'bloc plus haut qu'une page' : `blockBottoms [1400]`, `pageHeight 500`, `total 1400` gives `[0, 500, 1000]`.
    - 'note courte' : `total 300` gives `[0]`.
    - 'aucun bloc trop tôt' : `blockBottoms [50, 900]`, `pageHeight 500` cuts at 500, not 50, because 50 < 500 / 3.
  - `pdf_builder_test.dart` (`testWidgets`; the captures and PDF build run inside `t.runAsync`):
    - 'note de trois écrans : trois pages A4' :
      - seed a note with 60 paragraphs, one verse block and one sticker;
      - pump `NoteExportView`;
      - `buildPdf` of `capturePages(…)`, with breaks from `pageBreaks` using page height = A4 content height × `exportWidth` / A4 content width;
      - the PDF starts with `%PDF`, and the count of `/Type /Page` objects (regex `/Type\s*/Page[^s]`) equals `breaks.length` and is ≥ 2;
      - every break is one of `blockBottoms`, or follows the « bloc plus haut » rule.
    - 'Lettre plutôt que A4' : the same note with `PdfPaper.letter` has a different page count or page size: check the `/MediaBox [0 0 612.0 792.0]` text.
    - 'fond Abysse et image manquante' : the export does not throw (`t.takeException()` is null) and produces ≥ 1 page.

- [ ] **Step 2: Run them to verify they fail**
  Run: `timeout 300 flutter test test/export`
  Expected: compilation FAIL.

- [ ] **Step 3: Implement** the three files, following the Interfaces.

- [ ] **Step 4: Run the tests to verify they pass**
  Run: `timeout 300 flutter test test/export`
  Expected: `All tests passed!`

- [ ] **Step 5: Commit** — `feat: PDF engine - notes rendered as on screen, pages cut between blocks`

---

### Task 4: Export screen, note and notebook entry points

**Files:**
- Create: `lib/export/export_screen.dart`
- Modify:
  - `lib/app/router.dart`: route `/export`, with `state.extra` = `List<String>` note ids plus a title;
  - `lib/note/note_screen.dart`: menu item `exportPdf`, flushing the editor first;
  - `lib/library/library_screen.dart`: app bar `IconButton` `exportNotebook`, disabled when the list is empty;
  - `lib/l10n/*.arb`.
- Test: `test/export/export_screen_test.dart`

**Interfaces:**
- Consumes: Task 3 (`NoteExportView`, `pageBreaks`, `capturePages`, `buildPdf`, `PdfPaper`), Task 2 (`saveBytesProvider`), `libraryNotesProvider` (the current list, in its order), `libraryFilterProvider` (the title).
- Produces: `class ExportRequest { final List<String> noteIds; final String title; }`. The `/export` route reads it from `extra`.

**Behaviour:**
- **Screen layout:**
  - choice `pdfPaper-a4` / `pdfPaper-letter` (`SegmentedButton`, A4 selected);
  - button `exportStart`;
  - during the export, one `NoteExportView` rendered at a time inside a `SingleChildScrollView` that the user cannot scroll, scaled to fit with `FittedBox`;
  - progress text « Note 2 sur 5 ».
- **File:** `saveBytesProvider` receives the bytes with the name `<title, slug ASCII, max 40>-AAAA-MM-JJ.pdf`. The title is the note title, or the library title for a notebook. When the slug is empty, the name is `soon-deeper-…`.
- **Messages:** snackbar « PDF enregistré » when the bytes are written; nothing when the save is cancelled.
- **Notes in the trash** are never exported. A notebook is what the library shows.

- [ ] **Step 1: Write the failing tests**
  - 'exporter une note depuis son menu' : open a note, menu, then `exportPdf`, then `exportStart`. The fake save receives one PDF whose file name starts with the slug of the title and ends with `.pdf`.
  - 'exporter le carnet affiché' : three notes, two of them in category « Cultes ». Select « Cultes » in the sidebar, then `exportNotebook`, then `exportStart`. The PDF has ≥ 2 pages, and the progress text showed « Note 2 sur 2 » (EN « Note 2 of 2 »).
  - 'carnet vide : bouton désactivé' : with an empty filter, `exportNotebook.onPressed` is null.
  - 'Lettre choisie' : `pdfPaper-letter` then export. The PDF contains `612.0 792.0`.

- [ ] **Step 2: Run them to verify they fail**
  Run: `timeout 300 flutter test test/export/export_screen_test.dart`
  Expected: FAIL (`exportPdf` not found).

- [ ] **Step 3: Implement** the screen, the route and both entry points.

- [ ] **Step 4: Run the tests to verify they pass**
  Run: `timeout 300 flutter test test/export`
  Expected: `All tests passed!`

- [ ] **Step 5: Commit** — `feat: export a note or the shown notebook to PDF, A4 or Letter`

---

### Task 5: First launch, then device check

**Files:**
- Create: `lib/welcome/welcome_screen.dart`
- Modify:
  - `lib/app/settings.dart`:
    - `onboarded` field, default `false`, key `onboarded`;
    - `static AppSettings fromPrefs(SharedPreferences)`;
    - `setOnboarded()`.
  - `lib/main.dart`: load prefs before `runApp`, then override `settingsProvider` with `SettingsNotifier(initial: AppSettings.fromPrefs(prefs))`.
  - `lib/app/router.dart` / `lib/app/app.dart`: `routerProvider` passes `ref` into `buildRouter(ref)`. A `redirect` sends to `/welcome` while `!onboarded`, and `/welcome` back to `/` once onboarded.
  - `lib/settings/settings_screen.dart`: extract the language, theme and paper pickers as public widgets `LanguagePicker`, `ThemePicker` and `DefaultPaperPicker`, reused by the welcome screen.
  - `test/helpers.dart`: `testApp` passes `onboarded: true` unless the new `onboarded` parameter says otherwise.
  - `lib/l10n/*.arb`.
- Test: `test/welcome/welcome_test.dart`, `test/app/settings_test.dart`

**Interfaces:**
- Consumes: `SettingsNotifier` setters, `Paper`, the brand fonts and colours.
- Produces: route `/welcome`, keys `welcomeNext`, `welcomeSkip`, `welcomeStart`, `welcomePage-0` … `welcomePage-3`.

**Content:**
- The word mark « soon » small and spaced, above « deeper », in Outfit Light, on an Abysse → Profondeur gradient.
- Three pages, then a fourth page « Vos préférences » with `LanguagePicker`, `ThemePicker` and `DefaultPaperPicker`, and the button `welcomeStart` « Commencer ». `welcomeSkip` « Passer » jumps to page 4.
- Exact copy:

| | FR | EN |
|---|---|---|
| 1 | **Écrivez librement** — Texte, stylet, photos et autocollants sur la même page. | **Write freely** — Text, pen, photos and stickers on the same page. |
| 2 | **Vos versets reconnus** — Tapez « Jean 3:16 » : le verset prend son style tout seul. | **Verses recognized** — Type “John 3:16” and the verse styles itself. |
| 3 | **Tout retrouver** — Catégories, thèmes, orateurs, versets et marque-pages. | **Find everything** — Categories, themes, speakers, verses and bookmarks. |
| 4 | **Vos préférences** | **Your preferences** |

- [ ] **Step 1: Write the failing tests**
  - 'premier lancement : accueil puis bibliothèque' :
    - `testApp(onboarded: false)` shows `welcomePage-0`; the first pumped frame has no `LibraryScreen` in the tree;
    - `welcomeNext` three times reaches page 4;
    - `welcomeStart` shows `LibraryScreen` and `onboarded` is true in the settings;
    - after `unmountApp` and remount with the same prefs, there is no welcome screen.
  - 'Passer mène aux préférences' : `welcomeSkip` on page 0 shows `welcomePage-3`.
  - 'la langue choisie s'applique tout de suite' : on page 4, choose English, and « Your preferences » is visible; choose the dark theme, and `Theme.of` is dark.
  - 'papier par défaut choisi à l'accueil' : choose `defaultPaper-lined`, start, tap `newNote`, and the new note's paper is `Paper.lined`.
  - In `settings_test.dart` — 'onboarded lu au démarrage' : `fromPrefs` with `{'onboarded': true}` gives true, and with empty prefs gives false.

- [ ] **Step 2: Run them to verify they fail**
  Run: `timeout 300 flutter test test/welcome test/app`
  Expected: FAIL.

- [ ] **Step 3: Implement** the settings preload, the redirect, the extracted pickers and the welcome screen.

- [ ] **Step 4: Run the whole suite and analyze**
  Run: `flutter analyze`, then `timeout 580 flutter test`
  Expected: `No issues found!` and `All tests passed!`

- [ ] **Step 5: Device check on the Pixel 8**
  - Uninstall the app (fresh first launch), install the new APK, and go through the welcome screens.
  - Export the « ac de Galilee »-type note (photo, ink, verse, Abysse background) to PDF; open it in the emulator's file viewer.
  - Create a backup, delete one note **from the trash**, then restore: the note comes back.
  - Captures in `docs/captures/plan5-*.png`: one welcome page, preferences, the export screen, the open PDF, the restore message.

- [ ] **Step 6: Commit** — `feat: first launch - three welcome screens and preferences`

---

## Out of scope (V1.1 in the spec roadmap)

- Google Drive / iCloud sync.
- Sharing a styled verse as an image.
- Ambient music.
- Handwriting search.
- App lock.
- Selectable text in the PDF: pages are images in V1. That is a known limit, said in the export screen's help line « Les pages sont enregistrées comme des images. ».
