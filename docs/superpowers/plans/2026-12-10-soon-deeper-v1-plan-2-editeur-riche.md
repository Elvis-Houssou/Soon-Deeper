# Soon Deeper V1 — Plan 2 : éditeur riche, palette Texte, styles de versets

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Remplacer le champ texte simple par un éditeur riche où l'on met en forme librement (palette Texte, styles rapides), où chaque verset détecté devient un bloc stylé parmi 12 styles intégrés, et où l'utilisateur crée ses propres styles de versets.

**Architecture:** L'éditeur est `appflowy_editor` (document en blocs, JSON, annuler/rétablir intégré). Le document est stocké dans `notes.documentJson` ; `notes.plainText` en est dérivé à chaque enregistrement et reste l'unique source de la recherche et de l'index des versets (le rangement du Plan 1 ne change pas). Un verset est un bloc personnalisé `verse` (référence + texte + identifiant de style). Les styles sont des données (`VerseStyle`) : 12 intégrés en constantes, les styles de l'utilisateur en base. Chaque bloc a deux rendus : **affichage** (décor complet : lettrine, néon, affiche…) quand le curseur est ailleurs, **édition** (cadre du style + texte éditable) quand le curseur est dedans.

**Tech Stack:** Plan 1 + `appflowy_editor` ^6.2, `flex_color_picker` (couleur libre). Polices OFL ajoutées : Playfair Display, Cormorant Garamond, Kalam, Space Mono, Abril Fatface.

**Spec:** `docs/superpowers/specs/2026-12-09-soon-deeper-design.md` (§4.1-1 palette Texte, §4.2 versets). Maquette : `docs/maquettes/mise-en-forme-v1.html` §1, §4, §5.

## Global Constraints

- Tout ce qui figure dans les Global Constraints du Plan 1 reste valable (nom, plateformes, aucun compte, couleurs, polices embarquées OFL, thèmes, FR/EN, corbeille obligatoire, pas de texte biblique).
- Material vient de `package:material_ui/material_ui.dart` (Flutter 3.50) ; génération de code : `dart run build_runner build --force-jit` (le chemin contient « ô »).
- Performance (anti-objectif spec §2) : la frappe ne doit jamais attendre la détection des versets ni l'enregistrement — détection et sérialisation hors du chemin de frappe (après la pause de 600 ms du Plan 1).
- Annuler / rétablir illimité dans la session (spec §4.1).
- Styles rapides, dans cet ordre : Titre, Sous-titre, Verset, Révélation, Citation, Prière, Mes styles (spec §4.1-1).
- Palette Texte : police, taille, gras/italique/souligné/barré, couleur du texte, surligneur, alignement, listes à puces et numérotées, cases à cocher, cadre, effets (ombre, lueur) (spec §4.1-1).
- Panneau de l'élément sélectionné : à droite si largeur ≥ 840 px, feuille du bas sinon (spec §4.1-1, même seuil que la bibliothèque du Plan 1).
- 12 styles intégrés, identifiants et noms fixés : `surligne` Surligné, `halo` Halo, `carte` Carte dégradée, `parchemin` Parchemin à lettrine, `citation` Grande citation, `postit` Post-it manuscrit, `ruban` Ruban, `bulle` Bulle, `neon` Néon, `cadre` Double cadre doré, `machine` Machine à écrire, `affiche` Affiche mot-clé. Rendu de référence : maquette §4. Style par défaut à l'installation : `surligne` (Corail `#FF8A6B`).
- Créateur de style (maquette §5) : point de départ (Surligné, Carte, Bulle, Cadre, Simple), police (Manrope, Playfair Display, Cormorant Garamond, Caveat, Kalam, Outfit, Space Mono), taille 12–30, couleur (Corail, Safran, Sauge, Lilas, Bleu, Sarcelle, Abysse + couleur libre), référence (au-dessus / en dessous / badge), alignement (gauche / centré), icône (aucune, 📖, 🕊, ✝, 🔥, 👑), effets cumulables (italique, ombre, incliné, lueur).

## Review Focus

1. **Notes du Plan 1 sans `documentJson`** → elles s'ouvrent intactes (un paragraphe par ligne), restent cherchables, et ne perdent rien au premier enregistrement ; test dans Task 1.
2. **Une référence au milieu d'une phrase** (« → Relire Ésaïe 26:3 ») ne transforme pas le paragraphe en bloc verset (seule une ligne qui commence par une référence le devient) ; annuler juste après la conversion rend le paragraphe d'origine ; tests dans Task 4.
3. **Supprimer un style personnel utilisé** par des versets → ces versets s'affichent avec le style par défaut, jamais vides ni en erreur ; si le style supprimé était le style par défaut, le défaut redevient `surligne` ; test dans Task 2.
4. **Recherche et index après mise en forme** : texte dans un verset, une liste, une case à cocher, un titre → trouvé par la recherche ; la référence d'un bloc verset alimente l'index des versets ; test dans Task 1.
5. **Thème sombre** : chaque style intégré reste lisible (les styles à fond clair gardent leur propre fond, le texte n'est jamais clair sur clair) ; test dans Task 3.

---

### Task 1 : Éditeur riche branché sur la note (document ⇄ texte)

**Files:**
- Modify: `pubspec.yaml` (`appflowy_editor`, `flex_color_picker`, 5 polices OFL dans `assets/fonts/` + licences), `lib/data/models.dart`, `lib/data/note_repository.dart`, `lib/note/note_editor_controller.dart`, `lib/note/note_screen.dart`, `test/helpers.dart`, tests du Plan 1 qui utilisent `enterText` sur `Key('noteBody')`
- Create: `lib/editor/note_document.dart`
- Test: `test/editor/note_document_test.dart`, `test/data/note_repository_test.dart` (ajouts), `test/note/note_screen_test.dart` (adaptés)

**Interfaces:**
- Consumes: `NoteRepository`, `NoteEditorController`, `findVerseRefs` (Plan 1).
- Produces:
  - `Document documentFromNote({String? documentJson, required String plainText})` — JSON valide → document ; sinon un paragraphe par ligne de `plainText` (ligne vide incluse) ; tout vide → un paragraphe vide.
  - `String plainTextOf(Document doc)` — texte de chaque bloc dans l'ordre, séparé par `\n` ; un bloc `verse` donne `refText`, puis `\n`, puis son texte ; enfants (listes imbriquées) inclus.
  - `NoteRepository.saveContent(String id, {required String title, required String plainText, String? documentJson})` — paramètre ajouté, ancien appel inchangé ; `NoteDetail.documentJson` (`String?`).
  - `NoteEditorController.onChanged({required String title, required String plainText, String? documentJson})`.
  - `NoteScreen` : corps = `AppFlowyEditor` sous `Key('noteBody')` ; un nouvel enregistrement est planifié à chaque transaction du document ; le titre reste un `TextField`.
  - Helper de test `typeInBody(WidgetTester t, String text)` (place le curseur à la fin du dernier bloc et insère `text` par une transaction) remplace `enterText(find.byKey(Key('noteBody')), …)`.

- [ ] **Step 1 : Dépendances et polices.** `flutter pub add appflowy_editor flex_color_picker` ; télécharger depuis `github.com/google/fonts/tree/main/ofl/` : `PlayfairDisplay[wght].ttf` + `PlayfairDisplay-Italic[wght].ttf`, `CormorantGaramond[wght].ttf` + italique, `Kalam-Regular.ttf` + `Kalam-Bold.ttf`, `SpaceMono-Regular.ttf` + `SpaceMono-Bold.ttf`, `AbrilFatface-Regular.ttf`, avec leurs `OFL.txt` ; les déclarer (familles `Playfair Display`, `Cormorant Garamond`, `Kalam`, `Space Mono`, `Abril Fatface`). Run: `flutter analyze` → Expected: `No issues found!`. Si `appflowy_editor` ne compile pas avec `material_ui` (Flutter 3.50), arrêter et consigner une décision : basculer sur `super_editor` en gardant toutes les interfaces de ce plan.

- [ ] **Step 2 : Tests qui échouent**

```dart
// test/editor/note_document_test.dart
test('ancienne note sans JSON : un paragraphe par ligne', () {
  final d = documentFromNote(documentJson: null, plainText: 'Ligne 1\n\nLigne 3');
  expect(d.root.children.map((n) => n.delta?.toPlainText()), ['Ligne 1', '', 'Ligne 3']);
});
test('JSON illisible : repli sur le texte, rien n’est perdu', () {
  final d = documentFromNote(documentJson: '{oups', plainText: 'Gardé');
  expect(plainTextOf(d), 'Gardé');
});
test('aller-retour JSON', () {
  final d = documentFromNote(documentJson: null, plainText: 'A\nB');
  final again = documentFromNote(documentJson: jsonEncode(d.toJson()), plainText: '');
  expect(plainTextOf(again), 'A\nB');
});
test('texte d’une liste, d’une case et d’un titre inclus', () {
  final d = Document.blank()..insert([0], [
    headingNode(level: 1, text: 'Paix'),
    bulletedListNode(text: 'premier'),
    todoListNode(checked: false, text: 'prier'),
  ]);
  expect(plainTextOf(d), 'Paix\npremier\nprier');
});

// test/data/note_repository_test.dart (ajout)
test('le JSON du document est conservé et le texte reste cherchable', () async {
  final id = await notes.createNote();
  await notes.saveContent(id, title: '', plainText: 'Romains 8:28 tout concourt', documentJson: '{"document":{}}');
  expect((await notes.getNote(id))!.documentJson, '{"document":{}}');
  expect((await notes.search('concourt')).single.id, id);
  expect((await notes.search('Rom 8')).single.id, id);
});
```

- [ ] **Step 3 : Run** `flutter test test/editor test/data` → Expected: FAIL (symboles absents)
- [ ] **Step 4 : Implémenter** `note_document.dart`, le paramètre `documentJson` (dépôt, contrôleur), puis remplacer le corps de `NoteScreen` par `AppFlowyEditor` (thème : Manrope 16, interligne 1,6, curseur Sarcelle/Aqua, fond transparent pour laisser voir `PaperBackground`). À chaque transaction : `controller.onChanged(title, plainTextOf(doc), jsonEncode(doc.toJson()))`. Les puces de versets du Plan 1 se calculent sur `plainTextOf`. Nouvelle note : curseur placé dans le premier paragraphe (`autoFocus`). Adapter les tests du Plan 1 avec `typeInBody`.
- [ ] **Step 5 : Run** `flutter test` → Expected: PASS (tous, y compris Plan 1 adaptés)
- [ ] **Step 6 : Commit** `git commit -m "feat: rich block editor stored as JSON, plain text kept for search"`

---

### Task 2 : Modèle des styles de versets et styles personnels

**Files:**
- Create: `lib/verses/verse_style.dart`, `lib/data/verse_style_repository.dart`
- Modify: `lib/data/database.dart` (table `verseStyles`, `schemaVersion` 2 avec migration), `lib/app/settings.dart` (`defaultVerseStyleId`), `lib/app/providers.dart`
- Test: `test/verses/verse_style_test.dart`, `test/data/verse_style_repository_test.dart`

**Interfaces:**
- Produces:
  - `enum VerseBase { highlight, card, bubble, frame, plain }`, `enum RefPosition { top, bottom, badge }`, `enum VerseEffect { italic, shadow, tilt, glow }`.
  - `class VerseStyle { String id; String name; String? builtin; VerseBase base; String font; double size; Color color; RefPosition refPosition; TextAlign align; String icon; Set<VerseEffect> effects; Map<String,dynamic> toJson(); factory VerseStyle.fromJson(Map); VerseStyle copyWith(...); }` — `builtin` = identifiant d'un style intégré (rendu dédié), `null` = style personnel (rendu paramétrique).
  - `const List<VerseStyle> builtinVerseStyles` (12 styles, identifiants et noms des Global Constraints ; leurs paramètres servent de point de départ quand on « modifie » un intégré dans le créateur).
  - Table `verse_styles(id TEXT PK, name TEXT, json TEXT, created_at)` ; migration 1 → 2 : `createTable(verseStyles)`.
  - `VerseStyleRepository(AppDatabase db)` : `Stream<List<VerseStyle>> watchCustomStyles()`, `Future<String> saveStyle(VerseStyle style)` (insère ou met à jour, renvoie l'id), `Future<void> deleteStyle(String id)`.
  - `VerseStyle resolveVerseStyle(String? id, List<VerseStyle> custom, String defaultId)` — id intégré ou personnel trouvé → ce style ; sinon le style `defaultId` ; sinon `surligne`.
  - `deleteVerseStyleProvider` : `Provider<Future<void> Function(String id)>` — supprime et remet le défaut à `surligne` si besoin.
  - `AppSettings.defaultVerseStyleId` (clé `default_verse_style`, défaut `surligne`) + `SettingsNotifier.setDefaultVerseStyle(String id)`.

- [ ] **Step 1 : Tests qui échouent**

```dart
test('12 styles intégrés, identifiants uniques et attendus', () {
  expect(builtinVerseStyles.map((s) => s.id), ['surligne','halo','carte','parchemin','citation','postit','ruban','bulle','neon','cadre','machine','affiche']);
});
test('aller-retour JSON d’un style personnel', () {
  final s = builtinVerseStyles.first.copyWith(id: 'x', name: 'Mon style', builtin: null,
      base: VerseBase.bubble, effects: {VerseEffect.tilt, VerseEffect.glow}, color: const Color(0xFFA99BE6));
  final back = VerseStyle.fromJson(s.toJson());
  expect(back.base, VerseBase.bubble);
  expect(back.effects, {VerseEffect.tilt, VerseEffect.glow});
  expect(back.color, const Color(0xFFA99BE6));
  expect(back.builtin, isNull);
});
test('style introuvable : repli sur le défaut puis sur surligne', () {
  expect(resolveVerseStyle('disparu', const [], 'neon').id, 'neon');
  expect(resolveVerseStyle('disparu', const [], 'disparu-aussi').id, 'surligne');
});
test('enregistrer, lister, supprimer un style personnel', () async {
  final id = await repo.saveStyle(builtinVerseStyles[1].copyWith(id: '', name: 'Lilas', builtin: null));
  expect((await repo.watchCustomStyles().first).single.name, 'Lilas');
  await repo.deleteStyle(id);
  expect(await repo.watchCustomStyles().first, isEmpty);
});
test('supprimer le style par défaut remet surligne', () async {
  final id = await repo.saveStyle(builtinVerseStyles[0].copyWith(id: '', name: 'Défaut', builtin: null));
  container.read(settingsProvider.notifier).setDefaultVerseStyle(id);
  await container.read(deleteVerseStyleProvider)(id);
  expect(container.read(settingsProvider).defaultVerseStyleId, 'surligne');
});
```

- [ ] **Step 2 : Run** `dart run build_runner build --force-jit` puis `flutter test test/verses test/data` → Expected: FAIL
- [ ] **Step 3 : Implémenter.** Un `id` vide à l'enregistrement → nouvel uuid. `deleteVerseStyleProvider` (`Provider<Future<void> Function(String id)>` dans `providers.dart`) supprime le style puis, si c'était le défaut, appelle `setDefaultVerseStyle('surligne')` ; l'interface (Task 7) passe toujours par lui.
- [ ] **Step 4 : Run** `flutter test` → Expected: PASS
- [ ] **Step 5 : Commit** `git commit -m "feat: verse style model, 12 built-ins and custom styles"`

---

### Task 3 : Rendu des styles de versets (affichage et édition)

**Files:**
- Create: `lib/verses/verse_view.dart`
- Test: `test/verses/verse_view_test.dart`

**Interfaces:**
- Consumes: `VerseStyle`, `builtinVerseStyles`, `SdColors`.
- Produces:
  - `class VerseView extends StatelessWidget { VerseView({required VerseStyle style, required String refLabel, required String text, Widget? editableText}); }` — `editableText == null` → rendu **affichage** (décor complet, à partir de `text`) ; sinon rendu **édition** : même conteneur, même position de référence, mais `editableText` à la place du texte décoré.
  - `TextStyle verseTextStyle(VerseStyle style, Brightness b)` — style du texte (police, taille, couleur, italique, lueur) réutilisé par le texte éditable du bloc.
  - Rendus intégrés (maquette §4) : `parchemin` lettrine = première lettre en Playfair 34 Rouge `#B83A2E`, fond `#F5EEDF` ; `neon` texte en capitales, Outfit 600, Aqua avec lueur, fond `#070D1F` ; `affiche` premier mot en Abril Fatface 30, reste en Caveat 21 Corail foncé `#C2502F` ; `postit` Kalam sur `#FFF1B8` incliné −2,5° ; `machine` Space Mono, référence en badge inversé ; `citation` guillemet Playfair Aqua + italique centré ; `ruban` étiquette Lilas foncé `#6B5BC4` à gauche ; `carte` dégradé `#0F3B4C → #2F7CF6`, référence Aqua ; `halo` fond `#0E1A36`, bordure Corail translucide ; `bulle` fond `#E6F5F2`, coin bas-gauche serré, 🕊 avant la référence ; `cadre` double bordure Safran, `✦ réf ✦` brun `#7D5306` ; `surligne` surlignage Corail 45 % sur la moitié basse des lignes, référence en capitales `#C2502F`.
  - Rendu paramétrique (styles personnels) = script du créateur de la maquette §5 (`render()`), traduit en widgets.

- [ ] **Step 1 : Tests qui échouent**

```dart
Future<void> pumpVerse(WidgetTester t, String id, {Brightness b = Brightness.light, String text = 'Et la paix de Dieu gardera vos cœurs'}) =>
    t.pumpWidget(MaterialApp(theme: b == Brightness.light ? buildLightTheme() : buildDarkTheme(),
        home: Scaffold(body: VerseView(style: builtinVerseStyles.firstWhere((s) => s.id == id), refLabel: 'Philippiens 4:7', text: text))));

testWidgets('les 12 styles affichent référence et texte', (t) async {
  for (final s in builtinVerseStyles) {
    await pumpVerse(t, s.id);
    expect(find.textContaining('4:7'), findsWidgets, reason: s.id);
    expect(find.textContaining('ardera'), findsWidgets, reason: s.id);   // « gardera », quelle que soit la casse ou la lettrine
  }
});
testWidgets('parchemin : lettrine séparée', (t) async {
  await pumpVerse(t, 'parchemin');
  expect(find.text('E'), findsOneWidget);
});
testWidgets('néon en capitales, affiche en mot-clé géant', (t) async {
  await pumpVerse(t, 'neon');
  expect(find.textContaining('LA PAIX'), findsOneWidget);
  await pumpVerse(t, 'affiche', text: 'Paix qui surpasse toute intelligence');
  expect(find.text('Paix'), findsOneWidget);
});
testWidgets('mode édition : le widget éditable remplace le texte décoré', (t) async {
  await t.pumpWidget(MaterialApp(home: Scaffold(body: VerseView(style: builtinVerseStyles.first,
      refLabel: 'Jean 3:16', text: 'x', editableText: const Text('ÉDITABLE')))));
  expect(find.text('ÉDITABLE'), findsOneWidget);
});
testWidgets('thème sombre : texte jamais clair sur clair', (t) async {
  for (final s in builtinVerseStyles) {
    await pumpVerse(t, s.id, b: Brightness.dark);
    // contraste ≥ 3:1 entre la couleur du texte principal et le fond effectif du style
    expect(verseContrast(t), greaterThanOrEqualTo(3.0), reason: s.id);
  }
});
```

`verseContrast(t)` (helper du test) lit la `TextStyle.color` du texte principal (`Key('verseText')`) et la couleur du premier `DecoratedBox`/`ColoredBox` ancêtre (`Key('verseSurface')`), sinon le `scaffoldBackgroundColor`, et calcule le rapport WCAG.

- [ ] **Step 2 : Run** `flutter test test/verses/verse_view_test.dart` → Expected: FAIL
- [ ] **Step 3 : Implémenter** `VerseView` : un rendu par style intégré, un rendu paramétrique ; poser `Key('verseText')` sur le texte principal et `Key('verseSurface')` sur la surface colorée. En sombre, `surligne` passe son texte en `onSurface` et garde le surlignage ; les styles à fond propre (parchemin, post-it, machine, bulle, cadre…) gardent leur fond et leur texte foncé.
- [ ] **Step 4 : Run** `flutter test` → Expected: PASS
- [ ] **Step 5 : Commit** `git commit -m "feat: render 12 built-in verse styles and custom styles"`

---

### Task 4 : Bloc verset dans l'éditeur et conversion automatique

**Files:**
- Create: `lib/editor/verse_block.dart`, `lib/editor/verse_auto_format.dart`
- Modify: `lib/note/note_screen.dart` (enregistrer le bloc, brancher la conversion), `lib/editor/note_document.dart` (bloc `verse` dans `plainTextOf` — déjà prévu)
- Test: `test/editor/verse_auto_format_test.dart`, `test/note/verse_block_test.dart`

**Interfaces:**
- Consumes: `findVerseRefs`, `VerseRef`, `formatVerseRef`, `VerseView`, `resolveVerseStyle`, `AppSettings.defaultVerseStyleId`.
- Produces:
  - Bloc `verse` : type `'verse'`, attributs `refText` (tel que tapé), `book`, `chapter`, `verseStart?`, `verseEnd?`, `styleId?` ; `delta` = texte du verset. `Node verseNode({required VerseMatch match, required String refText, required String text, String? styleId})`.
  - `class VerseConversion { VerseMatch match; String refText; String verseText; bool consumesNext; }`
  - `VerseConversion? verseConversionFor(String paragraph, {String? nextParagraph})` — règle : le paragraphe (espaces de tête ignorés) **commence** par une référence ; `verseText` = reste du paragraphe sans séparateurs de tête (`:`, `-`, `–`, `—`, guillemets « » " et espaces) ; reste vide et `nextParagraph` non vide qui ne commence pas lui-même par une référence → `verseText = nextParagraph`, `consumesNext = true`. Sinon `null`.
  - Déclenchement : quand le curseur **quitte** un paragraphe (sélection passée dans un autre bloc, ou Entrée en fin de paragraphe), ce paragraphe passe par `verseConversionFor` ; une conversion = **une seule transaction** (annuler la défait entièrement). Le style posé est `null` = « style par défaut du moment » (changer le défaut restyle tous les versets qui n'ont pas de style choisi).
  - Références au milieu d'un texte : non converties, mais affichées en Corail gras via le décorateur de texte de l'éditeur (rien n'est stocké).
  - Rendu du bloc : `VerseView` en mode affichage si la sélection est hors du bloc, mode édition sinon ; libellé = `formatVerseRef(ref, langue)` (« Philippiens 4:7 » / « Philippians 4:7 »).

- [ ] **Step 1 : Tests qui échouent**

```dart
// verse_auto_format_test.dart
test('ligne qui commence par une référence', () {
  final c = verseConversionFor('Philippiens 4:7 : « Et la paix de Dieu… »')!;
  expect(c.match.ref, const VerseRef('PHP', 4, 7));
  expect(c.verseText, 'Et la paix de Dieu… »');   // seuls les séparateurs de tête sont retirés
  expect(c.consumesNext, isFalse);
});
test('référence seule : le paragraphe suivant devient le texte', () {
  final c = verseConversionFor('Jean 3:16', nextParagraph: 'Car Dieu a tant aimé le monde')!;
  expect(c.verseText, 'Car Dieu a tant aimé le monde');
  expect(c.consumesNext, isTrue);
});
test('référence seule suivie d’une autre référence : rien n’est absorbé', () {
  final c = verseConversionFor('Jean 3:16', nextParagraph: 'Romains 8:28 …')!;
  expect(c.verseText, '');
  expect(c.consumesNext, isFalse);
});
test('référence au milieu d’une phrase : pas de conversion', () {
  expect(verseConversionFor('→ Relire Ésaïe 26:3 demain'), isNull);
  expect(verseConversionFor('Comme dit Jean 3:16, Dieu aime'), isNull);
});

// verse_block_test.dart (testWidgets, testApp FR)
// 1. typeInBody('Jean 3:16 Car Dieu a tant aimé le monde') puis Entrée →
//    un bloc de type 'verse' existe, attributs book 'JHN', chapter 3, verseStart 16, delta 'Car Dieu a tant aimé le monde'
//    et l'écran affiche 'Jean 3:16'.
// 2. même saisie, puis Ctrl+Z (ou editorState.undoManager.undo()) → plus aucun bloc 'verse',
//    le paragraphe 'Jean 3:16 Car Dieu a tant aimé le monde' est revenu.
// 3. typeInBody('→ Relire Ésaïe 26:3') puis Entrée → aucun bloc 'verse'.
// 4. après conversion et enregistrement, searchIn(app, 'tant aimé') et l'index des versets (JHN 3) trouvent la note.
```

- [ ] **Step 2 : Run** `flutter test test/editor test/note` → Expected: FAIL
- [ ] **Step 3 : Implémenter** le bloc (constructeur de composant appflowy, `VerseView` + texte éditable du bloc stylé par `verseTextStyle`), la règle pure, le déclenchement (écoute des changements de sélection de l'`EditorState`), le décorateur des références en ligne.
- [ ] **Step 4 : Run** `flutter test` → Expected: PASS
- [ ] **Step 5 : Commit** `git commit -m "feat: verse blocks with automatic conversion and inline reference styling"`

---

### Task 5 : Palette Texte et styles rapides

**Files:**
- Create: `lib/editor/text_palette.dart`, `lib/editor/quick_styles.dart`, `lib/editor/block_effects.dart`
- Modify: `lib/note/note_screen.dart`, ARB
- Test: `test/editor/quick_styles_test.dart`, `test/editor/text_palette_test.dart`

**Interfaces:**
- Consumes: `EditorState`, bloc `verse`, `builtinVerseStyles`, `VerseStyleRepository.watchCustomStyles`.
- Produces:
  - `enum QuickStyle { title, subtitle, verse, revelation, quote, prayer }` ; `Future<void> applyQuickStyle(EditorState s, QuickStyle q, {String? verseStyleId})` sur le(s) bloc(s) de la sélection : `title` → titre niveau 1 (Outfit 600, 30) ; `subtitle` → titre niveau 2 (Outfit 17, Sarcelle/Aqua) ; `verse` → bloc `verse` (référence détectée en tête si présente, sinon `refText` vide à compléter) ; `revelation` → paragraphe avec attribut `sdStyle: 'revelation'` (Caveat 22, Sarcelle/Aqua) ; `quote` → bloc citation (italique) ; `prayer` → paragraphe `sdStyle: 'prayer'` (🙏 en tête, fond Sauge 15 %, coins 12). Réappliquer le même style rapide rend un paragraphe normal.
  - « Mes styles » = liste des styles de versets personnels ; en choisir un = `applyQuickStyle(s, QuickStyle.verse, verseStyleId: id)`.
  - Attributs de bloc `sdFrame: true` (bordure 1,5 px couleur du texte, coins 10, marge 10) et `sdEffect: 'shadow' | 'glow'` rendus par `block_effects.dart` autour de tout bloc texte.
  - `TextPalette` : barre au-dessus de la page, défilable horizontalement sur téléphone : styles rapides · police (Manrope, Outfit, Caveat, Playfair Display, Cormorant Garamond, Kalam, Space Mono, Abril Fatface) · taille (− valeur +, 10–72) · B I U S · couleur du texte · surligneur · alignement · puces · numéros · cases · Cadre · Effet · annuler/rétablir. Couleurs : les 5 surligneurs de marque + Sarcelle + Abysse + « couleur libre » (`flex_color_picker`).
  - Raccourcis clavier bureau : ceux d'appflowy (Ctrl/Cmd+B/I/U, Ctrl/Cmd+Z / Maj+Z).

- [ ] **Step 1 : Tests qui échouent**

```dart
test('Titre puis Titre à nouveau : retour au paragraphe', () async {
  final s = editorWith(['La paix']);      // helper : EditorState, sélection dans le bloc 0
  await applyQuickStyle(s, QuickStyle.title);
  expect(s.document.root.children.first.type, 'heading');
  await applyQuickStyle(s, QuickStyle.title);
  expect(s.document.root.children.first.type, 'paragraph');
});
test('Verset sur une ligne qui commence par une référence', () async {
  final s = editorWith(['Ps 23:1 L’Éternel est mon berger']);
  await applyQuickStyle(s, QuickStyle.verse);
  final n = s.document.root.children.first;
  expect(n.type, 'verse');
  expect(n.attributes['book'], 'PSA');
  expect(n.delta!.toPlainText(), 'L’Éternel est mon berger');
});
test('Révélation et Prière posent sdStyle', () async {
  final s = editorWith(['Vu en priant']);
  await applyQuickStyle(s, QuickStyle.revelation);
  expect(s.document.root.children.first.attributes['sdStyle'], 'revelation');
});
testWidgets('la palette applique le gras et la couleur du surligneur', (t) async {
  // testApp → nouvelle note → typeInBody('paix') → sélectionner le mot
  // → tap Key('bold') → l'attribut 'bold' est true sur 'paix'
  // → tap Key('highlighter') puis Key('color-FF8A6B') → attribut de surlignage #FF8A6B
});
testWidgets('téléphone : la palette défile, aucun débordement', (t) async {
  // largeur 375 → aucune exception de dépassement, Key('textPalette') présente
});
```

- [ ] **Step 2 : Run** `flutter test test/editor` → Expected: FAIL
- [ ] **Step 3 : Implémenter** styles rapides, effets de bloc, palette (boutons avec `Key` : `bold`, `italic`, `underline`, `strikethrough`, `textColor`, `highlighter`, `color-<HEX>`, `align`, `bullets`, `numbers`, `todo`, `frame`, `effect`, `undo`, `redo`, `font`, `size`) ; libellés ARB FR/EN.
- [ ] **Step 4 : Run** `flutter test` → Expected: PASS
- [ ] **Step 5 : Commit** `git commit -m "feat: text palette and quick styles"`

---

### Task 6 : Panneau de l'élément sélectionné (verset)

**Files:**
- Create: `lib/editor/element_panel.dart`
- Modify: `lib/note/note_screen.dart`, ARB
- Test: `test/editor/element_panel_test.dart`

**Interfaces:**
- Consumes: bloc `verse`, `builtinVerseStyles`, `watchCustomStyles`, `resolveVerseStyle`, `libraryFilterProvider` (Plan 1).
- Produces:
  - `ElementPanel` : affiché quand la sélection est dans un bloc `verse` ; largeur ≥ 840 → colonne de 280 px à droite de la page ; sinon bouton « Style du verset » dans la barre qui ouvre une feuille du bas.
  - Contenu (maquette §1, panneau de droite) : « Détecté automatiquement · <référence> » ; galerie des 12 styles + « Mes styles » en miniatures (`VerseView` réduit) ; actions :
    - **Changer de style** : pose `styleId` sur le bloc (une transaction).
    - **Appliquer à tous les versets** : pose ce `styleId` sur tous les blocs `verse` de la note (une transaction).
    - **Utiliser par défaut** : `setDefaultVerseStyle(id)`.
    - **Enregistrer comme style** : ouvre le créateur (Task 7) pré-rempli avec le style du bloc.
    - **Voir les notes avec <Livre chapitre>** : `libraryFilterProvider.select(NoteFilter(verseBook, verseChapter), title: …)` puis retour à `/`.
    - **Retirer le style verset** : le bloc redevient un paragraphe « <refText> <texte> ».
  - La couleur et la police se règlent dans le créateur, pas dans le panneau (le panneau reste court).

- [ ] **Step 1 : Tests qui échouent**

```dart
// testWidgets, largeur 1280 : note avec deux blocs verset (seed via documentJson)
// 1. curseur dans le 1er verset → Key('elementPanel') visible ; tap sur la miniature 'Néon' → styleId == 'neon' sur ce bloc seulement
// 2. tap Key('applyToAll') → les deux blocs ont styleId 'neon'
// 3. tap Key('seeNotesWithPassage') → on est sur la bibliothèque, filtrée sur ce chapitre (titre « Philippiens 4 »)
// 4. tap Key('unverse') → plus de bloc 'verse' à cet endroit, paragraphe 'Philippiens 4:7 Et la paix…'
// largeur 375 : curseur dans un verset → Key('verseStyleButton') ; tap → feuille du bas avec la galerie
```

- [ ] **Step 2 : Run** `flutter test test/editor/element_panel_test.dart` → Expected: FAIL
- [ ] **Step 3 : Implémenter** le panneau et la feuille du bas, helper de test `seedRichNote(app, documentJson)`.
- [ ] **Step 4 : Run** `flutter test` → Expected: PASS
- [ ] **Step 5 : Commit** `git commit -m "feat: verse panel with style gallery and actions"`

---

### Task 7 : Créateur de style

**Files:**
- Create: `lib/verses/style_creator_screen.dart`
- Modify: `lib/app/router.dart` (`/styles/new`, `/styles/:id`), `lib/settings/settings_screen.dart` (entrée « Mes styles de versets » : liste, modifier, supprimer avec confirmation, choisir le défaut), ARB
- Test: `test/verses/style_creator_test.dart`

**Interfaces:**
- Consumes: `VerseStyle`, `VerseView`, `VerseStyleRepository`, `setDefaultVerseStyle`, suppression qui corrige le défaut (Task 2).
- Produces:
  - `StyleCreatorScreen({VerseStyle? initial})` : réglages de la Global Constraint « Créateur de style » à gauche (≥ 840 px) ou au-dessus (téléphone) ; aperçu `VerseView` en direct sur papier quadrillé avec le texte d'exemple « Et la paix de Dieu, qui surpasse toute intelligence, gardera vos cœurs et vos pensées en Jésus-Christ. » / référence « Philippiens 4:7 » ; champ nom (défaut « Mon style ») ; case « Utiliser par défaut » ; bouton « Enregistrer ».
  - Ouvert depuis un style intégré → enregistre un **nouveau** style personnel (les intégrés ne changent jamais) ; ouvert depuis un style personnel → le met à jour.
  - Le style enregistré apparaît dans « Mes styles » (palette et panneau) sans redémarrage.

- [ ] **Step 1 : Tests qui échouent**

```dart
// 1. goTo('/styles/new') → tap 'Bulle', 'Lilas', 'Badge', '🕊', 'Incliné' → l'aperçu (VerseView) a base bubble, couleur #A99BE6,
//    refPosition badge, icône '🕊', effet tilt
// 2. nom 'Ma colombe' + cocher défaut + Enregistrer → watchCustomStyles contient 'Ma colombe' ; defaultVerseStyleId == son id
// 3. Réglages → Mes styles de versets → supprimer 'Ma colombe' → confirmation demandée (texte contenant 'supprimer')
//    → après confirmation, defaultVerseStyleId == 'surligne'
// 4. ouvrir le créateur depuis 'parchemin' et enregistrer → watchCustomStyles a 1 style (builtin == null) ; builtinVerseStyles en a toujours 12, 'parchemin' inchangé
```

- [ ] **Step 2 : Run** `flutter test test/verses/style_creator_test.dart` → Expected: FAIL
- [ ] **Step 3 : Implémenter** l'écran, les routes, l'entrée des réglages.
- [ ] **Step 4 : Run** `flutter test` → Expected: PASS ; `flutter analyze` → `No issues found!`
- [ ] **Step 5 : Vérifier sur appareil** (Pixel 8, `flutter build apk --debug` puis `adb install -r`) : écrire « Philippiens 4:7 Et la paix de Dieu… » puis Entrée → bloc Surligné ; changer en Néon, Parchemin, Affiche ; appliquer à tous ; créer « Ma colombe » et la mettre par défaut → un nouveau verset la prend ; Titre, Révélation, Prière, gras, surligneur Safran, liste à cases ; annuler/rétablir ; passer en sombre → versets lisibles ; tuer l'app pendant la frappe → rien de perdu ; rechercher un mot tapé dans un verset. Captures dans `docs/captures/`.
- [ ] **Step 6 : Commit** `git commit -m "feat: verse style creator and style management"`
