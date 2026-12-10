# Plan 6 : refonte du design (système, logo, icônes, mouvement, bibliothèque, barre d'outils) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give the app the approved v3 look and feel: brand tokens, logo, Lucide icons, motion, a redesigned library with category navigation, and a floating tool dock with bottom sheets in the note.

**Architecture:** Tokens live in `lib/app/theme.dart` (colors, radii, motion) and feed `ThemeData`. A `SdLogo` widget and an animated drop draw the brand. The library gets a category-chip row with drill-down and a "Parcourir" sheet reusing the sidebar. The note screen drops its top palette row for a floating `NoteDock` and an animated `ToolSheet` that hosts the existing palettes, re-laid out vertically.

**Tech Stack:** Flutter 3.50 (`material_ui`), Riverpod 3, go_router, super_editor, `lucide_icons_flutter ^4.0.5`, `flutter_animate ^4.5.2`, `animations ^3.0.0`, `flutter_launcher_icons ^0.14.4` (dev).

**Spec:** `docs/superpowers/specs/2026-12-10-refonte-design.md` (visual reference: `docs/maquettes/refonte-v3.html`, tokens: `docs/brand/tokens.json`).

## Global Constraints

- Colors: abyss #0B1530, deep #0F3B4C, aqua #5EE6D0, teal #0E7C70, blue #2F7CF6, foam #F7FAFC, white #FFFFFF, coral #FF8A6B, saffron #F6B93B, sage #8FBF9F, lilac #A99BE6.
- Ink order (text color, stylus): #0B1530, #FFFFFF, #0E7C70, #2F7CF6, #FF8A6B, #F6B93B, #8FBF9F, #A99BE6, #E5484D, #6B7A90.
- Radii: chip 999, control 14, card 20, sheet 28. Motion (ms): tap 120, quick 180, base 260, sheet 380, page 420; enter `Curves.easeOutExpo`, exit `Curves.easeInExpo`, move `Curves.easeInOutCubic`.
- Fonts: Outfit (titles, logo), Manrope (body), Caveat (handwritten).
- No `Icons.` (Material icons) left in `lib/`; icons come from `LucideIcons`.
- `MediaQuery.disableAnimations` true ⇒ every custom animation jumps to its end state.
- Existing widget keys used by tests stay (`mode-text`, `mode-stylus`, `mode-insert`, `mode-page`, `textPalette`, `stylusPalette`, `insertPalette`, `pagePalette`, `newNote`, `exportNotebook`, palette control keys).
- pub.dev dependencies only; tests in French like the existing ones; `flutter analyze` clean; full `flutter test` green at the end of each task.

## Review Focus

1. Sheet open + soft keyboard: the text sheet must not hide the caret line; the page scrolls so the caret stays visible above sheet + dock.
2. Stylus mode with the sheet closed: drawing still works; with the sheet open, the area above the sheet still takes ink.
3. Category drill-down on a category deleted while selected (sheet open elsewhere): chips fall back to the root level, no crash.
4. Reduce-motion: welcome drop, dock indicator, sheet and card entrance end instantly; `pumpAndSettle` never times out.
5. Dark paper (Abysse) in light theme: dock, sheet and chips stay readable.

---

### Task 1: Design tokens and theme

**Files:**
- Modify: `lib/app/theme.dart`, `pubspec.yaml` (already has the four packages)
- Test: `test/app/theme_test.dart`

**Interfaces:**
- Produces: `SdColors.white`, `SdColors.red` (#E5484D), `SdColors.slate` (#6B7A90), `SdColors.inks` (List<Color>, the ink order), `SdRadius.{chip,control,card,sheet}` (double), `SdMotion.{tap,quick,base,sheet,page}` (Duration), `SdMotion.{enter,exit,move}` (Curve), `Duration sdDur(BuildContext, Duration)` (zero when animations are disabled).

- [ ] **Step 1: Write the failing tests** in `test/app/theme_test.dart`:
  - `'les encres proposent le blanc en deuxième'`: `expect(SdColors.inks.length, 10); expect(SdColors.inks[1], const Color(0xFFFFFFFF));`
  - `'transitions de page en axe partagé'`: `expect(buildLightTheme().pageTransitionsTheme.builders[TargetPlatform.android], isA<SharedAxisPageTransitionsBuilder>());` same for iOS, windows, macOS.
  - `'panneaux arrondis à 28'`: `expect((buildLightTheme().bottomSheetTheme.shape as RoundedRectangleBorder).borderRadius, const BorderRadius.vertical(top: Radius.circular(28)));`
  - `'sdDur coupe les animations quand le système le demande'`: widget test with `MediaQuery(data: MediaQueryData(disableAnimations: true))` → `sdDur(ctx, SdMotion.sheet) == Duration.zero`.
- [ ] **Step 2: Run** `flutter test test/app/theme_test.dart` — Expected: FAIL (undefined names).
- [ ] **Step 3: Implement** the tokens and `_build` additions: `pageTransitionsTheme` (SharedAxisPageTransitionsBuilder, `SharedAxisTransitionType.horizontal`, all four platforms); `bottomSheetTheme` (sheet radius, `showDragHandle: true`, surface color); `cardTheme` (radius card, elevation 0); `chipTheme` (stadium, no border); `filledButtonTheme`/`textButtonTheme` (radius control); `snackBarTheme` (floating, radius control, abyss background, white text); `iconTheme` size 22.
- [ ] **Step 4: Run** the theme tests — Expected: PASS. Then `flutter test` — Expected: all green.
- [ ] **Step 5: Commit** `feat: brand tokens, motion and shared-axis page transitions`.

### Task 2: Lucide icons everywhere

**Files:**
- Modify: every file of `lib/` that uses `Icons.` (19 files)
- Test: `test/app/icons_test.dart`

**Interfaces:** none new. Mapping (Material → `LucideIcons.`): delete_outline→trash2, delete_forever_outlined→trash, add→plus, link→link, undo→undo2, redo→redo2, search→search, travel_explore→scanSearch, save_outlined→save, picture_as_pdf_outlined→fileDown, palette_outlined→palette, open_in_full→maximize2, mic_none→mic, menu_book_outlined→bookOpenText, crop_square→square, colorize→pipette, chevron_right→chevronRight, bookmark_outline→bookmark, bookmark→bookmark (filled look: draw it in the accent color), add_photo_alternate_outlined→imagePlus, wallpaper→wallpaper, unarchive_outlined/restore→archiveRestore, archive_outlined→archive, text_increase→aArrowUp, text_decrease→aArrowDown, text_fields→type, straighten→ruler, star_outline→star, settings_outlined→settings2, rotate_right→rotateCw, repeat→repeat, push_pin_outlined→pin, photo_library_outlined→images, photo_camera_outlined→camera, notes→notebookText, mode_edit_outline→pencil, edit/edit_outlined→penLine, edit_note→notebookPen, create→pen, info_outline→info, horizontal_rule→minus, highlight/border_color_outlined→highlighter, gesture→lassoSelect, format_bold→bold, format_italic→italic, format_underline→underline, format_strikethrough→strikethrough, format_quote_outlined→quote, format_list_numbered→listOrdered, format_list_bulleted→list, format_color_text→baseline, format_clear→removeFormatting, format_align_left→alignLeft, font_download_outlined→type, emoji_symbols_outlined→sticker, draw_outlined→penLine, description_outlined→fileText, crop→crop, create_new_folder_outlined→folderPlus, cleaning_services→eraser, check_box_outlined→squareCheck, category→shapes, brush→brush, broken_image_outlined→imageOff, auto_awesome_outlined→sparkles, add_box_outlined→squarePlus.

- [ ] **Step 1: Write the failing test** `'aucune icône Material dans lib/'`: walk `Directory('lib')` recursively, for each `.dart` file assert no match of `RegExp(r'(?<!Lucide)\bIcons\.')`; the failure message lists `file:line`.
- [ ] **Step 2: Run** it — Expected: FAIL listing the 19 files.
- [ ] **Step 3: Replace** per the mapping, adding `import 'package:lucide_icons_flutter/lucide_icons.dart';`. Where a test finds a widget by `Icons.x` (grep `test/` for `Icons.`), switch the finder to the Lucide icon or to the existing key.
- [ ] **Step 4: Run** `flutter test` and `flutter analyze` — Expected: all green, no issues.
- [ ] **Step 5: Commit** `feat: Lucide icons across the app`.

### Task 3: Logo, animated drop, app icons

**Files:**
- Create: `assets/brand/logo-symbole-clair.svg`, `assets/brand/logo-symbole-sombre.svg` (copies of `docs/brand/`), `lib/app/logo.dart`, `assets/brand/icone-app-1024.png`, `assets/brand/icone-app-premier-plan-1024.png` (adaptive foreground rendered from `docs/brand/icone-app-android-premier-plan.svg`)
- Modify: `pubspec.yaml` (asset folder, `flutter_launcher_icons` config), `lib/welcome/welcome_screen.dart`, `lib/library/library_sidebar.dart` (`_Wordmark` → `SdLogo`)
- Test: `test/app/logo_test.dart`, `test/welcome/welcome_test.dart`

**Interfaces:**
- Produces: `class SdLogo extends StatelessWidget { const SdLogo({double size = 28, bool wordmark = false, Brightness? on}); }` — picks the clear or dark symbol from `on ?? Theme.brightness`; wordmark = "soon" (Outfit 300, letter-spacing .42em, 0.4×size) over "deeper" (Outfit 300, 1.1×size).
- Produces: `class AnimatedDrop extends StatefulWidget { const AnimatedDrop({double size = 120, Duration delay = Duration.zero}); }` — CustomPainter drawing the drop outline progressively (`PathMetric.extractPath`, 1.5 s, `Curves.easeInOut`), then the three waves widening from the center (0.9 s, stagger 130 ms); aqua→blue gradient stroke as in the SVG; complete at once when animations are disabled.

- [ ] **Step 1: Write the failing tests**: `'le logo prend la version sombre sur fond sombre'` (pump `SdLogo()` under `buildDarkTheme()`, expect an `SvgPicture` whose `bytesLoader` is `SvgAssetLoader('assets/brand/logo-symbole-sombre.svg')`); `'la goutte est complète tout de suite sans animations'` (pump `AnimatedDrop` with `disableAnimations: true`, read the painter's `progress` via `tester.widget<CustomPaint>(...)` → 1.0); welcome test: `'l’accueil montre la goutte et le nom'` expects `find.byType(AnimatedDrop)` and `find.text('deeper')`, and `pumpAndSettle` completes.
- [ ] **Step 2: Run** — Expected: FAIL (missing types/assets).
- [ ] **Step 3: Implement** `SdLogo`, `AnimatedDrop`; welcome screen uses `AnimatedDrop` above the wordmark, wordmark and text enter with `flutter_animate` (`fadeIn` + `slideY(begin: .15)`, `SdMotion.enter`, delays after the drop); sidebar uses `SdLogo(wordmark: true)`.
- [ ] **Step 4: Render** the adaptive foreground PNG (headless Edge, as for `icone-app-1024.png`), add the `flutter_launcher_icons` config (android adaptive foreground + background `#0B1530`, monochrome from `icone-app-monochrome.svg` rendered, iOS `remove_alpha_ios: true`, windows, macOS) and run `dart run flutter_launcher_icons`. Expected: launcher files regenerated under `android/`, `ios/`, `windows/`, `macos/`.
- [ ] **Step 5: Run** `flutter test` — Expected: green. **Commit** `feat: brand logo, animated drop on welcome, app icons`.

### Task 4: Library redesign with category navigation

**Files:**
- Create: `lib/library/category_chips.dart`, `lib/library/browse_sheet.dart`
- Modify: `lib/data/models.dart` (`NoteSummary.paper`, `paperColor`), `lib/data/note_repository.dart` (fill them), `lib/library/library_screen.dart`, `lib/library/note_card.dart`, `lib/library/library_sidebar.dart`
- Test: `test/library/category_chips_test.dart`, `test/library/library_screen_test.dart` (extend), `test/data/note_repository_test.dart` (extend)

**Interfaces:**
- Consumes: `categoryTreeProvider` (List<TreeNode> with `id, name, noteCount, children`), `libraryFilterProvider` + `.notifier.select(NoteFilter, {title})`, `LibrarySidebar`.
- Produces: `NoteSummary.paper` (Paper), `NoteSummary.paperColor` (Color?); `Color cardTone(NoteSummary n)` (blank/grid/lined/dotted/photo → white; parchment #FFF6E5; dawn #FFE8DC; abyss #0B1530; color → paperColor) — text on a tone with luminance < .4 is #E8EEF2; `class CategoryChips extends ConsumerWidget`; `Future<void> showBrowseSheet(BuildContext)`.

Behavior of `CategoryChips` (one horizontal row, 12 px side padding, chips 36 high):
- No category selected: "Toutes" (selected when the filter is empty) then root categories.
- Selected category with children: chip "‹ <parent or Toutes>" (goes up one level), chip "Tout <name>" (selected), then its children.
- Selected category without children: same row as its parent level, this chip selected.
- Filter on theme / speaker / verse / bookmarks: first chip is that filter's title with an `x` icon; tapping it clears the filter.
- Last chip "Parcourir" (`LucideIcons.listTree`, key `browse`) opens the browse sheet.
- The selected chip's pill (accent color) slides to the tapped chip: a `Stack` with an `AnimatedPositioned` measured from the chips' `GlobalKey`s, `SdMotion.base`, `SdMotion.enter`.
- A selected id no longer in the tree ⇒ root level, filter cleared.

`showBrowseSheet`: `showModalBottomSheet(isScrollControlled: true)` with a `DraggableScrollableSheet(initialChildSize: .85)` hosting `LibrarySidebar(inDrawer: true)` (it already pops on pick). The sidebar's category and theme trees become collapsible: a node with children shows a chevron that expands/collapses (`AnimatedSize`, `SdMotion.base`); ancestors of the selection start expanded.

Library screen (all widths): header row = `SdLogo(wordmark: true)` + search + export + settings icon buttons; title "Mes notes" (filter title when filtered) in Outfit 32 with the note count beside; `CategoryChips` under it on narrow layouts (the sidebar stays on wide ones); notes in a grid (`maxCrossAxisExtent: 280, mainAxisExtent: 168`, spacing 12) on every width; cards enter once with `flutter_animate` (`fadeIn` + `slideY(begin: .08)`, 40 ms stagger, capped at 8); filter changes cross-fade the grid (`AnimatedSwitcher`, key = filter); FAB becomes `FloatingActionButton.extended` (key `newNote`, `LucideIcons.penLine`, label "Nouvelle note"), abyss in light theme and aqua in dark.

Note card: background `cardTone`, radius 22, 1 px border rgba(11,21,48,.07) on light tones only, title Outfit 17/500, excerpt 3 lines, tags as before, date in the tags row; press scales to .96 and springs back (`AnimatedScale`, `SdMotion.tap`).

- [ ] **Step 1: Write the failing tests**:
  - repository: `'le résumé porte le fond de la note'` — `setPaper(id, Paper.abyss)`, `watchNotes` first summary has `paper == Paper.abyss`.
  - chips: seed categories Méditations > {Paix, Foi} and Enseignements; `'les pastilles montrent les catégories principales'` (finds Toutes, Méditations, Enseignements, not Paix); `'toucher une catégorie à sous-catégories descend d’un niveau'` (tap Méditations → finds "‹ Toutes", "Tout Méditations", Paix, Foi; filter categoryId = Méditations); `'la pastille retour remonte'`; `'un filtre de thème s’affiche avec une croix qui l’enlève'`; `'Parcourir ouvre tout le rangement'` (tap `browse` → finds the theme and speaker names from the sidebar).
  - card: `'une note Abysse a une carte sombre au texte clair'` — the card's `DecoratedBox`/`Material` color is #0B1530 and the title `Text` color is #E8EEF2.
- [ ] **Step 2: Run** them — Expected: FAIL.
- [ ] **Step 3: Implement** per the interfaces above; adapt existing library tests that relied on the `ListView` on phones (finders by text/key keep working; replace any `find.byType(ListView)` with `find.byType(GridView)`).
- [ ] **Step 4: Run** `flutter test` — Expected: green.
- [ ] **Step 5: Commit** `feat: redesigned library with category drill-down and browse sheet`.

### Task 5: Floating tool dock and tool sheet in the note

**Files:**
- Create: `lib/note/note_dock.dart`, `lib/note/tool_sheet.dart`
- Modify: `lib/note/note_screen.dart`, `lib/editor/text_palette.dart`, `lib/ink/stylus_palette.dart`, `lib/insert/insert_palette.dart`, `lib/note/page_palette.dart`
- Test: `test/note/note_dock_test.dart`; update the existing tests that expect a palette without tapping its mode button

**Interfaces:**
- Consumes: `NoteMode`, the four palettes (unchanged constructors), `SdMotion`, `sdDur`.
- Produces: `class NoteDock extends StatelessWidget { const NoteDock({required NoteMode mode, required bool sheetOpen, required void Function(NoteMode) onTap, Set<NoteMode> disabled = const {}}); }` and `class ToolSheet extends StatefulWidget { const ToolSheet({required bool open, required Widget child, required VoidCallback onClose}); }`.

Behavior:
- The top `Row` (SegmentedButton + palette) is removed. The page fills the body; `NoteDock` floats 24 px above the bottom safe area, centered: a pill (radius 26, abyss in light theme, #1B2B52 in dark, 1 px white 10 % inner ring) with four 54×50 buttons keyed `mode-text` (type), `mode-stylus` (penLine), `mode-insert` (plus), `mode-page` (layers); a separator before `mode-page`. The current mode's button sits on an aqua pill that slides (`AnimatedPositioned`, `SdMotion.base`, `SdMotion.enter`); the icon pops on tap (`flutter_animate` scale .86→1, `Curves.elasticOut`, 450 ms). Disabled modes (`_inkLocked`) are dimmed with their tooltip.
- Tapping another mode: switches mode (as `_setMode` did) and opens the sheet. Tapping the current mode toggles the sheet. Mode persists when the sheet closes (stylus keeps drawing).
- `ToolSheet`: anchored at the bottom, full width, radius 28 top, max 55 % of the height, drag handle; slides in from below (`SdMotion.sheet`, `SdMotion.enter`) and out (`SdMotion.quick`, `SdMotion.exit`); a vertical drag down beyond 64 px or with velocity > 700 closes it; switching panels animates the height (`AnimatedSize`) and cross-fades content (`AnimatedSwitcher`). Its bottom padding leaves room for the dock, which stays on top.
- The editor's bottom padding (`_bottomPad` base) becomes dock height + 48 when the sheet is closed, sheet height + dock when open, so the last lines and the caret can scroll above both; in text mode with the keyboard up the sheet closes.
- Palettes re-laid out for a sheet: each becomes a `Column` of labelled sections built with `Wrap(spacing: 8, runSpacing: 8)` instead of the horizontal `SingleChildScrollView` row (TextPalette: Styles / Mise en forme / Couleur / Surligner / Alignement; StylusPalette: Outils / Épaisseur et opacité / Couleur / Règle et favoris; InsertPalette: its buttons as a 4-column grid of icon + label tiles; PagePalette: Fond (swatches 3:4) / Motif). Same keys, same callbacks.
- Text color and stylus colors offer `SdColors.inks` first (white second); highlighter keeps the brand highlighters.
- Verse chips bar and the wide-layout `ElementPanel` stay; the verse chips bar hides while the sheet is open.
- Note app bar: transparent, `chevronLeft` back, category breadcrumb as title (muted, 13 px), bookmark (filled coral when set, pops with `flutter_animate` on change), info, `ellipsis` menu.

- [ ] **Step 1: Write the failing tests** in `test/note/note_dock_test.dart`:
  - `'la barre d’outils flotte en bas avec quatre outils'`: open a note; the four `mode-*` keys exist and `tester.getTopLeft(find.byKey(Key('mode-text'))).dy > screen height / 2`.
  - `'toucher Stylet ouvre le panneau du stylet'`: tap `mode-stylus` → `stylusPalette` visible.
  - `'toucher à nouveau ferme le panneau mais garde le stylet'`: tap again → `stylusPalette` gone; drawing a drag on the page adds a stroke (`InkController.layer.strokes.length == 1`).
  - `'tirer le panneau vers le bas le ferme'`: drag the handle down 200 → palette gone.
  - `'le blanc est proposé pour le texte'`: open text sheet, open the text color control → finds the swatch keyed `color-FFFFFF`.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement** dock, sheet, note-screen wiring, palette layouts, app bar.
- [ ] **Step 4: Update** existing tests that find `textPalette`/palette controls right after opening a note: add `await t.tap(find.byKey(const Key('mode-text'))); await t.pumpAndSettle();` (grep `test/` for `textPalette`, `Key('bold')`, `Key('quick-`, `insertPalette`, `pagePalette`). Run `flutter test` — Expected: green; `flutter analyze` — no issues.
- [ ] **Step 5: Commit** `feat: floating tool dock and bottom tool sheet in the note`.

### Task 6: Device check and captures

**Files:**
- Create: `docs/captures/plan6-1-accueil.png`, `plan6-2-bibliotheque.png`, `plan6-3-parcourir.png`, `plan6-4-note-dock.png`, `plan6-5-panneau-texte.png`, `plan6-6-sombre.png`

- [ ] **Step 1:** Install a debug build on the Pixel 8 emulator; walk: welcome (drop draws) → library (chips, drill into a category, Parcourir) → new note → each dock tool (sheet opens, drag to close) → dark theme. Expected: no overflow stripes, no frozen animation, readable dark paper.
- [ ] **Step 2:** Save the six captures; `flutter test` and `flutter analyze` one last time.
- [ ] **Step 3: Commit** `docs: plan 6 device captures`.

---

## Next: plan 7 (written after plan 6 lands)

Image placement (inline block, image + side text block left/right, behind text, in front), Fluent 3D stickers in five themes plus system emojis (`emoji_picker_flutter`) as page items, verse insertion field with book-name completion and recent references, sticker preview on library cards.
