# Plan 7 : versets malléables, intro animée, images, autocollants et émojis

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Verses easy to tap, resizable and placeable anywhere; an animated launch intro; images laid out around
the text; stickers and emojis; typing any verse reference with recents.

**Architecture:** Inline verses stay super_editor paragraph blocks (new metadata for size and placement); free verses
become a new `PageItemKind.verse` in the ink layer's items. Inline/side images become a custom image block in the
document; behind/front images stay page items with a `behind` flag. The intro is a route shown before the library.

**Tech Stack:** Flutter 3.50, super_editor 0.3.0-dev.52, Riverpod 3, flutter_animate, new: `flutter_native_splash`
(dev), `emoji_picker_flutter`.

**Spec:** `docs/superpowers/specs/2026-12-10-refonte-design.md` (sections « Décisions … (2) » and plan 7 items).

## Global Constraints

- French UI strings with English ARB twins; Lucide icons only (`test/app/icons_test.dart`).
- Every animation goes through `sdDur`; with animations disabled everything ends at once.
- No downloaded assets without the user's approval (Fluent stickers wait for it).
- Existing notes open unchanged: new metadata and JSON keys are optional with defaults.

## Review Focus

1. A free verse survives save/reopen, PDF export and search (its reference shows in the verse index).
2. Tap on a verse's reference label or frame padding (not its text) puts the caret in that verse.
3. Undo after « Placer librement » / « Remettre dans le texte » leaves no duplicate or lost verse.
4. Intro: tap to skip, reduced motion, and a cold start straight into a note link never show the intro twice.
5. Image block on the left/right with an empty side text, on a narrow phone (360 px): no overflow.

---

### Task 1: Animated launch intro
**Files:** Create `lib/welcome/intro_screen.dart`; modify `lib/app/router.dart`, `lib/app/providers.dart`,
`lib/main.dart`, `lib/app/logo.dart` (ripples), `pubspec.yaml` (`flutter_native_splash` config); test
`test/welcome/intro_test.dart`.
**Interfaces:** `final showIntroProvider = Provider<bool>((_) => false);` (main overrides `true` when onboarded);
`class IntroScreen extends StatefulWidget`; route `/intro`, `initialLocation: '/intro'` when the provider is true.
- Tests: `'l’intro mène à la bibliothèque'` (pump with override true → `IntroScreen` shown, after 3 s
  `LibraryScreen`); `'toucher passe l’intro'`; `'animations réduites : pas d’intro'` (MediaQuery disableAnimations).
- Scene (abyss background): `AnimatedDrop(size 96)` 0–1.5 s; three rings from the drop's base, 700–1700 ms, radius
  0→140, opacity .5→0; wordmark 1100–1700 ms; hold to 2100 ms; then `context.go('/')`. `/` uses a fade page.
- Native splash: `#0B1530`, adaptive foreground as image, android_12 same.
- Commit `feat: animated launch intro`.

### Task 2: Verses easy to tap, with size and placement
**Files:** `lib/editor/verse_block.dart`, `lib/editor/element_panel.dart`, `lib/editor/formatting.dart` (setter),
`lib/note/note_screen.dart` (verse pill above the dock); test `test/note/verse_block_test.dart`.
- Tap anywhere in the verse component → caret in the verse (fallback position when the hit misses the text).
- Metadata `verseScale` (double, default 1), `verseWidth` (1, .75, .5), `verseAlign` ('start'|'center'|'end').
  `setVerseLayout(Editor, nodeId, {double? scale, double? width, String? align})`.
- Panel section « Taille et place »: keys `verseScale` slider, `verseWidth-50|75|100`, `verseAlign-start|center|end`.
- Phone: while the caret is in a verse, a pill « Style du verset » (key `verseStyleButton`) floats above the dock.
- Tests: tap on the reference label selects the verse; width ½ halves the component width; scale persists.
- Commit `feat: verses easy to tap, resizable and placeable`.

### Task 3: Free verses on the page
**Files:** `lib/ink/ink_model.dart` (`PageItemKind.verse`, fields `text`, `styleId`), `lib/insert/page_items_view.dart`,
`lib/insert/insert_palette.dart`, `lib/editor/element_panel.dart`, `lib/note/note_screen.dart`; test
`test/insert/free_verse_test.dart`.
- `ElementPanel(onFloat:)` action key `verseFloat`: removes the block, adds a verse item at the block's page position
  and size. Insert palette selection actions for a verse item: `verseItemEdit` (dialog: reference + text),
  `verseInline` (back into the text at the caret).
- Long-press a verse item outside Stylet mode → Insérer mode with it selected; double-tap → edit dialog.
- Saved `plainText` appends each free verse as `ref\ntext`.
- Tests: float → item exists, block gone, reopen keeps it; inline → block back, item gone; search finds its text.
- Commit `feat: free verses on the page`.

### Task 4: Typing any verse, with completion and recents
**Files:** `lib/insert/verse_ref_dialog.dart` (new, replaces the dialog in `insert_palette.dart`),
`lib/data/verse_index_repository.dart` (`Future<List<VerseRef>> recentRefs({int limit = 8})`); test
`test/insert/verse_ref_dialog_test.dart`.
- Book-name completion chips under the field (localized names, accent-insensitive prefix); live preview of the parsed
  reference or « Référence non reconnue »; « Récents » chips (most recently edited notes first, distinct refs).
- Tests: typing « jea » offers « Jean »; a recent chip inserts that verse; invalid text disables OK.
- Commit `feat: verse field with completion and recents`.

### Task 5: Image layout around the text
**Files:** `lib/editor/image_block.dart` (new node component), `lib/ink/ink_model.dart` (`behind`),
`lib/insert/insert_palette.dart`, `lib/note/note_screen.dart` (behind layer under the editor),
`lib/editor/note_document.dart` (JSON for image blocks); test `test/insert/image_layout_test.dart`.
- Selected image item: section « Mise en page », keys `imgLayout-inline|left|right|behind|front`.
- Image block: inline = full width (max 100 % of its pixels); left/right = 40 % width, side text beside (tap image →
  dialog to edit side text and layout, key `imageBlockMenu`).
- Tests: behind item paints under the text; inline converts item → block and back; left block lays text to its right.
- Commit `feat: image layout around the text`.

### Task 6: Stickers and emojis
**Files:** `lib/insert/sticker_picker.dart` (tabs Autocollants / Émojis), `lib/ink/ink_model.dart`
(`PageItemKind.emoji`), `lib/insert/page_items_view.dart`, `lib/library/note_card.dart` (first sticker/emoji on the
card), `lib/data/note_repository.dart`; test `test/insert/emoji_test.dart`.
- Emojis via `emoji_picker_flutter` (search, recents); placed like stickers, rendered as text in a `FittedBox`.
- Fluent 3D sticker set only after the user approves the download.
- Tests: picking an emoji adds an emoji item; the card shows it.
- Commit `feat: emojis next to stickers`.

### Task 7: Device check and captures
- Walk on the Pixel 8 emulator: intro, verse tap/size/free/back, verse field, image layouts, emoji. Captures
  `docs/captures/plan7-*.png`. `flutter test`, `flutter analyze`. Commit `docs: plan 7 device captures`.
