# Soon Deeper V1 — Plan 4 : palettes Insérer et Page

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Compléter la barre de modes de la note avec « ＋ Insérer » (photo ou image avec recadrage, filtres et annotation au stylet, autocollants et pictos chrétiens, encadré, séparateur décoratif, verset, orateur, lien vers une autre note) et « ▦ Page » (neuf fonds de page, par note).

**Architecture:**
- **Objets de page.** Photos et autocollants sont des objets de la couche libre (spec §4.1), comme l'encre. `InkLayer` gagne une liste `items` (`PageItem`) dans le même JSON, avec la même ancre de page, la même échelle téléphone / grand écran et le même annuler / rétablir.
- **Ordre d'affichage.** Les objets sont dessinés au-dessus du texte et sous l'encre : on annote une photo au stylet sans rien de plus.
- **Où ils se modifient.** On les sélectionne, déplace, redimensionne, fait pivoter, recadre et filtre en mode Insérer. En mode Stylet, ils ne captent rien.
- **Fichiers image.** Les images sont copiées dans le dossier de l'appli (`ImageStore`) et désignées par leur nom de fichier.
- **Blocs du texte.** Encadré, séparateur, verset, orateur et lien vont dans le flux du texte (`super_editor`). La sérialisation apprend les séparateurs (avec un style), les liens et les titres 4 à 6 : ce sont trois défauts reportés du Plan 2.
- **Fond de page.** Le fond est une propriété de la note : colonne `paper` élargie, plus `paperColor` et `paperPhoto` (schéma 4).

**Tech Stack:** Plans 1–3 + `image_picker` ^1.1 (galerie et appareil photo sur mobile, sélecteur de fichiers sur Windows et macOS, implémentations officielles) + `flutter_svg` ^2.0 (autocollants vectoriels embarqués). `path_provider` est déjà présent via drift.

**Spec:** `docs/superpowers/specs/2026-12-09-soon-deeper-design.md` (§4.1 modèle de page et palettes 3–4, §4.3 orateurs, §6 parcours 3, §7 performance et format ouvert). Maquette : `docs/maquettes/mise-en-forme-v1.html` §3.

## Global Constraints

- Tout ce qui figure dans les Global Constraints des Plans 1–3 reste valable (nom, plateformes, aucun compte, couleurs, polices OFL, thèmes, FR/EN, corbeille, Material via `package:material_ui/material_ui.dart`, `dart run build_runner build --force-jit`, formater seulement les fichiers touchés).
- **Barre de modes**, dans cet ordre (maquette §1) : `Aa Texte`, `✎ Stylet`, `＋ Insérer`, `▦ Page`. Clés : `mode-text`, `mode-stylus`, `mode-insert`, `mode-page`. La zone palette garde sa hauteur fixe de 56 px (Plan 3).
- **Palette Insérer**, dans cet ordre (maquette §3) : Photo, Autocollant, Encadré, Séparateur, Verset, Orateur, Lien. Clés : `insert-photo`, `insert-sticker`, `insert-box`, `insert-separator`, `insert-verse`, `insert-speaker`, `insert-link`.
- **Palette Page**, dans cet ordre (maquette §3) : Blanche, Petits carreaux, Lignée, Pointillés, Parchemin, Abysse, Aube, Ma photo, + Couleur unie. Clés : `paper-<name>` avec `Paper` = `blank, grid, lined, dotted, parchment, abyss, dawn, photo, color`.
- **L'ambiance musicale est en V1.1** (spec §9) : aucun bouton ni réglage dans ce plan.
- **Fond par défaut** (Réglages) : seuls les cinq papiers sans image ni couleur choisie (Blanche, Petits carreaux, Lignée, Pointillés, Parchemin). Le choix grille / blanche de la feuille Infos de la note est retiré, car la palette Page le remplace.
- **Lisibilité** : sur Abysse, sur une photo, ou sur une couleur unie foncée (luminance < 0,4), le texte de la note passe en clair (thème sombre local à la page). Une photo de fond est voilée à 75 % (Écume en clair, Abysse en sombre).
- **Filtres d'image** : `none, warm, cool, mono, sepia, fade`, appliqués à l'affichage par matrice de couleurs. Le fichier d'origine n'est jamais modifié. Le recadrage est un rectangle normalisé (0–1) enregistré dans l'objet.
- **Perdre une note est inacceptable** (spec §2) : un fichier image n'est supprimé que s'il n'est plus référencé par aucune note, corbeille comprise. Une image manquante s'affiche comme un cadre « Image introuvable », sans erreur.
- **Format ouvert** (spec §7) : `docs/formats/encre-v1.md` documente `items`. Le champ `v` reste 1 (aucune version publiée ne lit ce format).
- **Performance** (spec §7) : une image est décodée à sa taille d'affichage (`cacheWidth`), jamais en pleine résolution.

## Autocollants (assets `assets/stickers/<id>.svg`, 96×96, couleurs de marque figées)

`cross` (croix), `dove` (colombe), `flame` (flamme), `crown` (couronne), `heart` (cœur), `star` (étoile), `olive` (rameau d'olivier), `fish` (ichthys), `anchor` (ancre), `lamp` (lampe à huile), `wheat` (épis), `bible` (bible ouverte), `chalice` (coupe), `sunrise` (lever de soleil). Dessinés pour ce projet (formes simples, aplats), sans reprise d'un jeu existant.

## Séparateurs (`HorizontalRuleNode`, metadata `sepStyle`)

`line` (filet fin), `dots` (trois points centrés), `ornament` (filet ✦ filet), `wave` (vague douce). Couleur : Sarcelle en clair, Aqua en sombre.

## Review Focus

1. **Fichier image disparu** (supprimé à la main, sauvegarde restaurée sans ses images) → la note s'ouvre, l'objet affiche « Image introuvable », on peut le supprimer. Test dans Task 1 et Task 3.
2. **Photo très lourde** (48 Mpx) → la note s'ouvre et défile sans à-coup : décodage à la taille d'affichage. Test dans Task 3 (le widget image reçoit un `cacheWidth` ≤ 2 × largeur affichée).
3. **Ménage des fichiers** : une image encore utilisée par une note en corbeille n'est jamais supprimée. Une image retirée de partout l'est au démarrage suivant. Test dans Task 1.
4. **Fond foncé en thème clair** (Abysse, photo, couleur unie foncée) → texte de la note lisible (couleur claire), versets compris. Test dans Task 5.
5. **Lien vers une note mise à la corbeille ou supprimée** → la puce affiche « Note introuvable », pas d'erreur ni de navigation vers une page vide. Test dans Task 2.

---

### Task 1: Objets de page dans le calque, fichiers image, fond de note

**Files:**
- Modify: `lib/ink/ink_model.dart`, `lib/ink/ink_controller.dart`, `docs/formats/encre-v1.md`
- Create: `lib/data/image_store.dart`
- Modify: `lib/app/settings.dart` (enum `Paper`), `lib/data/database.dart` (+ `database.g.dart` régénéré), `lib/data/models.dart`, `lib/data/note_repository.dart`, `lib/app/providers.dart`, `lib/main.dart` (ménage au démarrage)
- Test: `test/ink/ink_model_test.dart`, `test/ink/ink_controller_test.dart`, `test/data/image_store_test.dart`, `test/data/note_repository_test.dart`

**Interfaces:**
- Produces:
  - `enum PageItemKind { image, sticker }`, `enum ImageFilterKind { none, warm, cool, mono, sepia, fade }`
  - `class PageItem { String id; PageItemKind kind; String ref; Rect rect; double rotation; Rect crop; ImageFilterKind filter; PageItem copyWith({Rect? rect, double? rotation, Rect? crop, ImageFilterKind? filter}); }`. `rect` est en coordonnées de page (comme les traits). `crop` est normalisé, `Rect.fromLTWH(0,0,1,1)` par défaut. `ref` est le nom de fichier (image) ou l'id d'autocollant.
  - `InkLayer({strokes, items = const [], frameWidth})`, `isEmpty` vrai seulement si traits ET objets vides, `bounds` inclut les objets, `withItems(List<PageItem>, {double? frameWidth})`.
  - JSON : `"items":[{"id","k":"image|sticker","r":ref,"x","y","w","h","rot"?,"crop"?:[l,t,r,b],"f"?}]`. Un objet abîmé est ignoré seul, comme un trait.
  - `InkController`: `addItem(PageItem, {required double viewWidth})`, `updateItem(PageItem)` (une étape, ou regroupée entre `beginTransform`/`endTransform`), `removeItem(String id)`, `String? selectedItemId` + `selectItem(String?)`.
  - `Iterable<String> imageRefs(InkLayer)`.
  - `class ImageStore { ImageStore(Directory root); Future<String> importFile(String path); File fileFor(String ref); Future<int> collectGarbage(Set<String> referenced); }`. Les fichiers vont dans `<root>/images/<uuid>.<ext d'origine>`. `collectGarbage` supprime les fichiers non référencés et rend leur nombre.
  - `imageStoreProvider` (`Provider<ImageStore>`, racine `getApplicationSupportDirectory()`, surchargé en test par un dossier temporaire).
  - `enum Paper { blank, grid, lined, dotted, parchment, abyss, dawn, photo, color }` (noms stockés, les valeurs existantes `grid`/`blank` restent lisibles).
  - `NoteDetail.paperColor` (`Color?`), `NoteDetail.paperPhoto` (`String?`). `NoteRepository.setPaper(id, Paper paper, {Color? color, String? photo})`. `Future<Set<String>> allImageRefs()` lit `inkJson` et `paperPhoto` de toutes les notes, corbeille comprise.
  - Schéma 4 : `notes.paperColor` (int, nullable), `notes.paperPhoto` (text, nullable). `onUpgrade` : `if (from < 4)` ajoute les deux colonnes.

- [ ] **Step 1: Write the failing tests**
  - `ink_model_test`, 'objets de page : aller-retour JSON' : image (crop 0.1,0.2,0.9,0.8, filtre sepia, rotation 0.3) + autocollant `dove`. Après relecture, champs égaux et `isEmpty` faux pour un calque avec un objet et aucun trait.
  - `ink_model_test`, 'un objet abîmé est ignoré' : `"items":[{"id":"a","k":"image","r":"x.jpg","x":0,"y":0,"w":10,"h":10},{"id":"b","k":"hologramme"}]` donne un objet `a`.
  - `ink_controller_test`, 'objets : ajouter, déplacer, supprimer, annuler' : `addItem`, puis `beginTransform` + 3 `updateItem` + `endTransform` (une seule étape), puis `removeItem`. Trois `undo` ramènent au calque vide.
  - `image_store_test`, 'importer puis ménage' : importer un fichier temporaire donne une ref qui finit par `.png`, et `fileFor(ref).existsSync()`. `collectGarbage({ref})` donne 0 et le fichier reste ; `collectGarbage({})` donne 1 et le fichier disparaît.
  - `note_repository_test`, 'fond de note et refs d'images, corbeille comprise' : `setPaper(id, Paper.photo, photo: 'p.jpg')` puis relecture. Une note avec un objet image `a.png` est mise à la corbeille. `allImageRefs()` contient `a.png` et `p.jpg`.
  - `note_repository_test`, 'migration 3 → 4 garde les notes' : même forme que le test de migration du Plan 3.

- [ ] **Step 2: Run them to verify they fail**
  Run: `timeout 300 flutter test test/ink test/data`
  Expected: FAIL, compilation (`PageItem`, `ImageStore`, `Paper.photo` inconnus).

- [ ] **Step 3: Implement** le modèle, le contrôleur, `ImageStore`, le schéma 4 (`build_runner`), le dépôt. Puis, au démarrage (`main.dart`), en tâche de fond après le premier écran : `imageStore.collectGarbage(await repo.allImageRefs())`. Documenter `items` et les nouveaux `paper` dans `encre-v1.md`.

- [ ] **Step 4: Run the tests**
  Run: `timeout 300 flutter test test/ink test/data`
  Expected: PASS

- [ ] **Step 5: Commit** — `feat: page items in the free layer, image store and per-note background`

---

### Task 2: Séparateurs, liens et titres 4–6 enregistrés ; puce « Ouvrir la note »

**Files:**
- Modify: `lib/editor/note_document.dart`, `lib/editor/editor_style.dart`
- Create: `lib/editor/separator_block.dart`
- Modify: `lib/note/note_screen.dart` (puce de lien, à côté des puces de versets)
- Test: `test/editor/note_document_test.dart`, `test/editor/separator_link_test.dart`

**Interfaces:**
- Produces:
  - JSON des nœuds : `{"type":"hr","sep":"line|dots|ornament|wave"}`. Attribution de lien `{"link":"<url>"}`. Les titres `header4..6` sont dans `_blockTypes`.
  - `const noteLinkScheme = 'soondeeper'`, `String noteLinkUrl(String noteId)` qui donne `soondeeper://note/<id>`, `String? noteIdFromLink(String url)`.
  - `SeparatorComponentBuilder` (rendu des quatre styles, 32 px de haut).
  - Puce `Key('openLink')` : visible quand le curseur est dans un lien de note. Elle affiche le titre de la note cible, ou « Note introuvable » (non cliquable) si la note est absente ou en corbeille. Un appui ouvre `/note/<id>`. Un lien web (`http(s)`) est enregistré et affiché, sans puce : aucune dépendance ajoutée pour l'ouvrir.

- [ ] **Step 1: Write the failing tests**
  - `note_document_test`, 'séparateur, lien, titre 5 : aller-retour' : un document avec un `HorizontalRuleNode` metadata `sepStyle: 'ornament'`, un paragraphe dont « voir ici » porte `LinkAttribution.fromUri(Uri.parse(noteLinkUrl('n1')))`, et un paragraphe `header5`. `documentFromNote(documentToJson(doc))` redonne les mêmes types, style, URL et blockType.
  - `separator_link_test`, 'lien vers une note : la puce l'ouvre' : deux notes, dont « Cible ». La note source contient un lien vers elle. Placer le curseur dans le lien fait apparaître `openLink` avec le texte « Cible ». Un appui ouvre la note (le champ titre affiche « Cible »).
  - `separator_link_test`, 'lien vers une note en corbeille : « Note introuvable »' : la puce montre le texte et un appui ne change pas de page.

- [ ] **Step 2: Run them to verify they fail**
  Run: `timeout 300 flutter test test/editor/note_document_test.dart test/editor/separator_link_test.dart`
  Expected: FAIL (le séparateur et le lien sont perdus à l'aller-retour ; `openLink` est introuvable).

- [ ] **Step 3: Implement** la sérialisation, le composant séparateur et la puce de lien (même mécanisme que les puces de versets : détection après la pause de 600 ms et au changement de sélection).

- [ ] **Step 4: Run the tests**
  Run: `timeout 300 flutter test test/editor`
  Expected: PASS

- [ ] **Step 5: Commit** — `feat: separators, note links and headings 4-6 survive saving; open-link chip`

---

### Task 3: Mode Insérer : palette et objets de page à l'écran

**Files:**
- Create: `lib/insert/insert_palette.dart`, `lib/insert/page_items_view.dart`, `lib/insert/sticker_picker.dart`, `lib/insert/note_link_picker.dart`, `lib/insert/image_filters.dart`, `assets/stickers/*.svg` (14 fichiers)
- Modify: `pubspec.yaml` (`image_picker`, `flutter_svg`, assets), `lib/note/note_screen.dart` (mode `insert`, `PageItemsView` sous l'`InkCanvas`), `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb`
- Test: `test/insert/insert_palette_test.dart`, `test/insert/page_items_test.dart`

**Interfaces:**
- Consumes: Task 1 (`PageItem`, `InkController.addItem/updateItem/removeItem/selectItem`, `ImageStore`), Task 2 (`noteLinkUrl`, `SeparatorComponentBuilder`), Plan 2 (cadre de `block_effects.dart`), Plan 1 (`findVerseRefs`, `TaxonomyRepository.addSpeaker`, `NoteRepository.setSpeakers`).
- Produces:
  - `enum NoteMode { text, stylus, insert, page }`.
  - `typedef PickImage = Future<String?> Function(BuildContext context)`, qui rend un chemin de fichier. `pickImageProvider` est implémenté avec `image_picker` : choix galerie / appareil photo sur iOS et Android, galerie seule ailleurs. Il est surchargé en test.
  - `PageItemsView({controller, scroll, scale, active, store})` : objets positionnés en coordonnées de page, décalés du défilement, sous l'encre. Chaque objet porte `Key('item-<id>')`. Image : `Image.file(cacheWidth: (largeur affichée × devicePixelRatio).ceil())`, `ClipRect` selon `crop`, `ColorFiltered(imageFilterMatrix(filter))`, `Transform.rotate`. Autocollant : `SvgPicture.asset`. Fichier absent : cadre `Key('missing-<id>')` avec « Image introuvable ».
  - `ColorFilter imageFilterMatrix(ImageFilterKind k)`.
  - Comportements de la palette :
    - Photo : `importFile`, puis l'objet est placé en haut au centre de la partie visible, largeur `min(60 % du corps, largeur naturelle)`, proportions gardées.
    - Autocollant : grille des 14, objet de 96×96.
    - Encadré : nouveau paragraphe encadré vide après le bloc courant, curseur dedans.
    - Séparateur : menu des quatre styles, inséré après le bloc courant.
    - Verset : boîte « Référence ». Validée par `findVerseRefs` (bouton OK grisé sinon). Insère un paragraphe avec la référence, la conversion automatique en fait un verset, et le curseur va sur la ligne suivante pour coller le texte.
    - Orateur : liste des orateurs avec création. L'orateur choisi est ajouté aux orateurs de la note et un paragraphe « 🎙 Nom » est inséré.
    - Lien : recherche de notes par titre (hors note courante et corbeille). Insère le titre de la note choisie avec le lien.

- [ ] **Step 1: Write the failing tests**
  - `insert_palette_test`, 'palette dans l'ordre de la maquette' : les abscisses des sept clés sont croissantes, et la barre de modes a quatre segments dans l'ordre.
  - `insert_palette_test`, 'photo insérée, enregistrée, rouverte' : `pickImageProvider` est surchargé pour rendre un PNG 400×300 de test. Après `insert-photo`, `item-<id>` est visible et, 700 ms plus tard, `inkJson` relu contient un objet image dont `fileFor(ref)` existe. Après réouverture, l'objet est toujours là.
  - `insert_palette_test`, 'autocollant colombe' : `insert-sticker` puis `sticker-dove` donne un objet `sticker`/`dove` de 96×96.
  - `insert_palette_test`, 'verset inséré devient un bloc verset' : `insert-verse`, taper « Jean 3:16 », OK. Un nœud porte `blockType` verset avec la référence, et le curseur est sur la ligne suivante.
  - `insert_palette_test`, 'orateur ajouté à la note' : créer « Past. Jean K. » donne `speakerIds` qui le contient, et le texte contient « 🎙 Past. Jean K. ».
  - `insert_palette_test`, 'lien vers une note' : choisir « Cible » insère « Cible » avec `noteLinkUrl` de sa note.
  - `insert_palette_test`, 'encadré et séparateur insérés' : on obtient un paragraphe encadré et un `HorizontalRuleNode` `wave`.
  - `page_items_test`, 'image lourde décodée à la taille d'affichage' : l'objet affiché fait 300 px de large, le widget `Image` a `cacheWidth` ≤ 600 (DPR 1 en test, marge × 2).
  - `page_items_test`, 'fichier disparu : cadre « Image introuvable »' : objet seedé avec une ref inexistante. `missing-<id>` est visible, sans exception.

- [ ] **Step 2: Run them to verify they fail**
  Run: `timeout 300 flutter test test/insert`
  Expected: FAIL, compilation.

- [ ] **Step 3: Implement** la palette, la vue des objets, les autocollants SVG et les textes FR/EN.

- [ ] **Step 4: Run the tests**
  Run: `timeout 300 flutter test test/insert`
  Expected: PASS

- [ ] **Step 5: Commit** — `feat: insert palette - photo, stickers, box, separator, verse, speaker, note link`

---

### Task 4: Modifier un objet : déplacer, redimensionner, pivoter, recadrer, filtrer

**Files:**
- Modify: `lib/insert/page_items_view.dart`, `lib/insert/insert_palette.dart`
- Create: `lib/insert/crop_dialog.dart`
- Test: `test/insert/item_edit_test.dart`

**Interfaces:**
- Consumes: Task 1, Task 3.
- Produces :
  - En mode Insérer, un appui sur un objet le sélectionne : cadre et poignées `Key('itemResize')` (coin bas droit, proportions gardées, taille min 24 px) et `Key('itemRotate')` (au-dessus du cadre). Un glisser dans le cadre déplace l'objet. Chaque geste fait une étape d'annulation (`beginTransform`/`endTransform`). Un appui ailleurs désélectionne.
  - Avec un objet sélectionné, la palette Insérer affiche d'abord : `itemDelete`, et pour une image `itemCrop` et `filter-<kind>` (six vignettes de l'image filtrée).
  - `CropDialog(image, initial)` : un rectangle à poignées sur l'image entière. Il rend un `Rect` normalisé, ou null si annulé.
  - ↶ ↷ de la palette Stylet agissent sur le même calque. En mode Insérer, Ctrl+Z / Ctrl+Y agissent sur le calque (comme en Stylet).

- [ ] **Step 1: Write the failing tests** (`item_edit_test`, image 200×100 insérée par le même faux sélecteur)
  - 'déplacer puis annuler' : un glisser de (50, 40) décale `rect.topLeft` de (50, 40) / échelle, et un Ctrl+Z le ramène.
  - 'redimensionner garde les proportions' : un glisser de `itemResize` de +100 en x donne une largeur 300 et une hauteur 150.
  - 'pivoter' : un glisser de `itemRotate` d'un quart de tour autour du centre donne `rotation` ≈ π/2 (± 0,05).
  - 'recadrer et filtrer, enregistré' : `itemCrop`, puis tirer le coin haut gauche de la moitié, OK, donne `crop.left` ≈ 0,5. `filter-mono` donne le filtre `mono`. Les deux se retrouvent dans `inkJson` relu.
  - 'supprimer' : `itemDelete` retire l'objet, et Ctrl+Z le rend.
  - 'en mode Stylet, un objet ne capte rien et reçoit l'encre' : un trait tracé sur l'image crée un trait, et l'objet ne bouge pas.

- [ ] **Step 2: Run them to verify they fail**
  Run: `timeout 300 flutter test test/insert/item_edit_test.dart`
  Expected: FAIL (`itemResize` introuvable).

- [ ] **Step 3: Implement** la sélection, les poignées, la barre d'actions d'objet, la boîte de recadrage et les vignettes de filtres.

- [ ] **Step 4: Run the tests**
  Run: `timeout 300 flutter test test/insert`
  Expected: PASS

- [ ] **Step 5: Commit** — `feat: move, resize, rotate, crop and filter page items`

---

### Task 5: Mode Page : neuf fonds, lisibilité, vérification sur appareil

**Files:**
- Create: `lib/note/page_palette.dart`
- Modify: `lib/note/paper_background.dart` (les neuf fonds), `lib/note/note_screen.dart` (mode `page`, thème local), `lib/note/note_metadata_sheet.dart` (choix grille/blanche retiré), `lib/settings/settings_screen.dart` (défaut parmi les cinq papiers), `lib/l10n/*.arb`
- Test: `test/note/page_palette_test.dart`, tests existants de la feuille Infos et des Réglages ajustés

**Interfaces:**
- Consumes: Task 1 (`Paper`, `setPaper`, `ImageStore`), Task 3 (`pickImageProvider`).
- Produces :
  - `PaperBackground({paper, color, photo, store, child})`. Dessins : `grid` 24 px, `lined` lignes tous les 32 px avec marge rouge pâle à 56 px, `dotted` points tous les 24 px, `parchment` dégradé crème `#F5ECD7` → `#EAD9B5` avec grain léger, `abyss` `#0B1530` → `#0F3B4C`, `dawn` Écume → Aqua 25 % → Corail 20 %, `photo` image en `BoxFit.cover` voilée, `color` couleur unie.
  - `bool paperIsDark(Paper, Color?)` (abyss, photo en thème sombre, couleur de luminance < 0,4) et `Theme` sombre local autour du corps de la note quand c'est vrai. En thème clair, une photo garde le voile Écume et le texte foncé.
  - Palette Page : neuf vignettes `paper-<name>`, sélection marquée. `paper-photo` ouvre `pickImageProvider`, `paper-color` ouvre `flex_color_picker` (couleurs de marque proposées en premier).

- [ ] **Step 1: Write the failing tests**
  - 'palette Page dans l'ordre de la maquette' : abscisses croissantes des neuf clés.
  - 'choisir Lignée : enregistré et rouvert' : `paper-lined` donne `NoteDetail.paper == Paper.lined` après relecture, et `PaperBackground.paper` est `lined` à la réouverture.
  - 'Abysse en thème clair : texte de la note clair' : `paper-abyss` donne un style du champ titre de luminance > 0,7, et un verset de la note est rendu avec la couleur de texte du thème sombre.
  - 'couleur unie foncée / claire' : `#202020` donne un texte clair, `#FFF3C4` un texte foncé.
  - 'Ma photo : fond enregistré, fichier gardé au ménage' : faux sélecteur, puis `paperPhoto` est défini et `collectGarbage(await allImageRefs())` ne supprime rien.
  - 'Réglages : fond par défaut parmi cinq papiers' : le sélecteur de Réglages a cinq choix.

- [ ] **Step 2: Run them to verify they fail**
  Run: `timeout 300 flutter test test/note/page_palette_test.dart`
  Expected: FAIL (`mode-page` introuvable).

- [ ] **Step 3: Implement** la palette, les fonds, le thème local, le retrait du choix de la feuille Infos et le réglage par défaut.

- [ ] **Step 4: Run the whole suite and analyze**
  Run: `flutter analyze` puis `timeout 580 flutter test`
  Expected: `No issues found!` et `All tests passed!`

- [ ] **Step 5: Vérification sur Pixel 8**
  Construire, installer, puis capturer `docs/captures/plan4-*.png` :
  - insertion d'une photo de la galerie de l'émulateur, recadrée, filtre sépia, annotée au stylet ;
  - un autocollant colombe ;
  - un séparateur ornement ;
  - un verset inséré ;
  - le fond Abysse ;
  - la note rouverte avec tout en place.

- [ ] **Step 6: Commit** — `feat: page palette with nine backgrounds and readable text on dark pages`
