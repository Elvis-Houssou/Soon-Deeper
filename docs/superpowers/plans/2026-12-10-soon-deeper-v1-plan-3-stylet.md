# Soon Deeper V1 — Plan 3 : couche libre au stylet

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Écrire et dessiner au stylet (ou au doigt) par-dessus le texte d'une note — plume, stylo, crayon, pinceau, surligneur, gomme, lasso, formes redressées, règle — avec pression, réglages mémorisés par outil, outils favoris, annuler/rétablir, et enregistrement automatique comme le texte.

**Architecture:** La couche libre est un calque d'encre (`InkLayer`, liste de traits) superposé à l'éditeur et ancré à la page : ses coordonnées suivent le défilement du corps de la note. Le modèle et ses opérations (ajout, gomme, lasso, annuler) sont en Dart pur (`lib/ink/`), le rendu passe par `perfect_freehand` (contour d'un trait selon la pression) dans un `CustomPainter` qui met en cache les traits terminés. Le calque est stocké en JSON dans une nouvelle colonne `notes.inkJson` (schéma 3) et enregistré par le même contrôleur différé que le texte. La note a une barre de modes « Aa Texte | ✎ Stylet » (Insérer et Page viendront au Plan 4) : en mode Texte l'encre est visible mais ne capte rien ; en mode Stylet elle capte le stylet, la souris et le doigt, et le texte n'est plus éditable. La recherche dans l'écriture manuscrite est en V1.1 (spec §9) : en V1, une note dessinée se retrouve par son titre, sa catégorie, ses thèmes, orateurs, versets et marque-pages.

**Tech Stack:** Plans 1–2 + `perfect_freehand` ^2.5 (contour des traits, pur Dart). `flex_color_picker` (déjà présent) pour la couleur libre.

**Spec:** `docs/superpowers/specs/2026-12-09-soon-deeper-design.md` (§4.1 modèle de page, §4.1-2 palette Stylet, §2 anti-objectifs, §7 performance et format ouvert). Maquette : `docs/maquettes/mise-en-forme-v1.html` §2.

## Global Constraints

- Tout ce qui figure dans les Global Constraints des Plans 1 et 2 reste valable (nom, plateformes, aucun compte, couleurs, polices OFL, thèmes, FR/EN, corbeille, Material via `package:material_ui/material_ui.dart`, `dart run build_runner build --force-jit`).
- Outils, dans cet ordre (maquette §2) : Plume, Stylo, Crayon, Pinceau, Surligneur, Gomme, Lasso, Formes, Règle. « Écrit→Texte » (conversion de l'écriture) est en **V1.1** (spec §9) : ni bouton ni action de lasso dans ce plan.
- Épaisseur 1–40 px, opacité 10–100 %, couleurs : Abysse `#0B1530`, Corail `#FF8A6B`, Safran `#F6B93B`, Sauge `#8FBF9F`, Lilas `#A99BE6`, Bleu `#2F7CF6`, Sarcelle `#0E7C70` + couleur libre (spec §4.1-2, §5).
- Chaque outil mémorise couleur, épaisseur, opacité ; outils favoris épinglables (spec §4.1-2). Mémorisés sur l'appareil (shared_preferences), pas dans la note.
- Pression du stylet prise en compte quand l'appareil la fournit ; sinon pression simulée par la vitesse (spec §4.1-2). Sur téléphone sans stylet : dessin au doigt.
- Anti-objectif spec §2 : le tracé ne doit jamais attendre l'enregistrement ni le rendu des autres traits (tracé en cours dans son propre calque, traits terminés en cache, sérialisation après la pause de 600 ms).
- Perdre une note est inacceptable (spec §2) : un trait en cours au moment où l'on quitte la note est conservé et enregistré.
- Annuler / rétablir illimité dans la session, séparé par mode : en mode Stylet ↶ ↷ agissent sur l'encre, en mode Texte sur le texte (spec §4.1).
- Format ouvert et documenté (spec §7) : le JSON d'encre est décrit dans `docs/formats/encre-v1.md`.

## Valeurs par défaut des outils

| Outil (`InkTool`) | Couleur | Épaisseur | Opacité | Rendu (`perfect_freehand`) |
|---|---|---|---|---|
| Plume `fountain` | Abysse | 3 | 100 % | thinning 0.6, smoothing 0.5, streamline 0.5 |
| Stylo `pen` | Abysse | 2 | 100 % | thinning 0.1 |
| Crayon `pencil` | `#4A5568` | 2 | 75 % | thinning 0.3, streamline 0.3 |
| Pinceau `brush` | Sarcelle | 10 | 90 % | thinning 0.8, smoothing 0.8, taper début/fin |
| Surligneur `highlighter` | Safran | 18 | 35 % | thinning 0, sans arrondi de bout |
| Formes `shape` | Abysse | 2.5 | 100 % | thinning 0 |
| Gomme `eraser` | — | 16 | — | — |
| Lasso `lasso` | — | — | — | — |

La Règle n'est pas un outil : c'est un interrupteur qui affiche la règle par-dessus la page ; l'outil courant reste actif.

## Review Focus

1. **Quitter la note pendant un trait** (retour, appli mise en pause, stylet encore posé) → le trait tracé jusque-là est gardé et enregistré ; test dans Task 4.
2. **Note très dessinée** (2 000 traits et plus) → ouvrir et tracer restent fluides : un nouveau point ne recalcule pas le contour des traits terminés ; test dans Task 4 (compteur de contours).
3. **Note dessinée sur grand écran puis ouverte sur téléphone** → le dessin est réduit pour tenir dans la largeur, rien n'est coupé, et un nouveau trait sur le téléphone tombe sous le doigt ; tests dans Task 1 (conversion) et Task 4.
4. **Annuler selon le mode, note seulement dessinée** → ↶ en mode Stylet annule l'encre et pas le texte (et inversement) ; une nouvelle note où l'on a seulement dessiné n'est pas jetée comme vide ; tests dans Task 4.
5. **`inkJson` abîmé ou d'une version future** → la note s'ouvre avec son texte intact et sans encre, jamais d'erreur ; un champ inconnu est ignoré ; test dans Task 1.

---

### Task 1: Modèle d'encre, format JSON et enregistrement

**Files:**
- Create: `lib/ink/ink_model.dart`, `docs/formats/encre-v1.md`
- Modify: `pubspec.yaml` (perfect_freehand), `lib/data/database.dart` (+ `database.g.dart` régénéré), `lib/data/models.dart`, `lib/data/note_repository.dart`, `lib/note/note_editor_controller.dart`, `test/helpers.dart` (FakeNoteRepository)
- Test: `test/ink/ink_model_test.dart`, `test/data/note_repository_test.dart`, `test/note/note_editor_controller_test.dart`

**Interfaces:**
- Produces:
  - `enum InkTool { fountain, pen, pencil, brush, highlighter, shape, eraser, lasso }`
  - `enum ShapeKind { line, rectangle, ellipse, triangle }`
  - `class InkPoint { const InkPoint(this.x, this.y, [this.p = 0.5]); final double x, y, p; }` (p = pression 0–1)
  - `class InkStroke` immuable : `id` (uuid), `tool`, `color` (`Color`), `width`, `opacity`, `points` (`List<InkPoint>`), `realPressure` (bool), `shape` (`ShapeKind?`) ; `copyWith(...)`, `Rect get bounds` (inclut la demi-épaisseur).
  - `class InkLayer` immuable : `const InkLayer({this.strokes = const [], this.frameWidth})` ; `frameWidth` = largeur du corps de note (px logiques) quand le premier trait a été tracé ; `Rect get bounds` ; `bool get isEmpty`.
  - `String? inkToJson(InkLayer layer)` (null si vide) et `InkLayer inkFromJson(String? json)` (null, vide, invalide ou `v` ≠ 1 → `const InkLayer()`).
  - `double inkScale(InkLayer layer, double viewWidth)` = `min(1, viewWidth / frameWidth)` (1 si `frameWidth` null) ; `Offset toFrame(Offset view, double scale)` et `Offset fromFrame(Offset frame, double scale)`.
  - `NoteDetail.inkJson` (`String?`) ; `NoteRepository.saveContent(id, {title, plainText, String? documentJson, String? inkJson})` (null = colonne inchangée) ; `typedef NoteContent = ({String title, String plainText, String? documentJson, String? inkJson})`.

- [ ] **Step 1: Write the failing tests**

`test/ink/ink_model_test.dart` :
- `'aller-retour JSON'` : un calque `frameWidth: 900` avec un trait plume (3 points, pression réelle, couleur `0xFF0B1530`, épaisseur 3, opacité 1) et un trait forme `rectangle` → `inkFromJson(inkToJson(l))` redonne les mêmes outils, couleurs, épaisseurs, opacités, `shape`, `realPressure`, `frameWidth`, et des points égaux à 0,1 près (pression à 0,01 près).
- `'calque vide → null'` : `inkToJson(const InkLayer())` vaut `null`.
- `'JSON abîmé ou futur → calque vide, sans erreur'` : `inkFromJson('{pas du json')`, `inkFromJson('{"v":2,"strokes":[]}')`, `inkFromJson(null)` → `isEmpty` ; un trait avec un champ inconnu `"zz":1` est lu normalement.
- `'échelle : grand écran vers téléphone'` : `frameWidth: 1000`, vue 400 → `inkScale` = 0.4 ; vue 1200 → 1.0 ; `fromFrame(toFrame(Offset(100, 50), 0.4), 0.4)` == `Offset(100, 50)`.

`note_repository_test.dart` : `'saveContent enregistre et relit inkJson ; null laisse la valeur'`.
`note_editor_controller_test.dart` : `'l’encre seule compte comme une modification et est enregistrée'` — `onChangedDeferred(() => (title: '', plainText: '', documentJson: null, inkJson: '{"v":1}'))` → `hasEdits` vrai, la sauvegarde porte `inkJson`.

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/ink/ink_model_test.dart test/data/note_repository_test.dart test/note/note_editor_controller_test.dart`
Expected: FAIL (compilation : `ink_model.dart` absent, paramètre `inkJson` inconnu).

- [ ] **Step 3: Implement**

- `flutter pub add perfect_freehand`.
- Format JSON v1 (à recopier dans `docs/formats/encre-v1.md` avec un exemple) : `{"v":1,"fw":900,"strokes":[{"id":"…","t":"fountain","c":"FF0B1530","w":3,"o":1,"rp":true,"s":"rectangle","pts":[x,y,p,x,y,p,…]}]}` ; `pts` à plat, x/y arrondis à 0,1, p à 0,01 ; `rp` et `s` absents quand faux/null ; coordonnées en px logiques du repère de la note (origine en haut à gauche du corps, sous le titre), à l'échelle `fw`.
- `Notes.inkJson` : `TextColumn get inkJson => text().nullable()();` ; `schemaVersion` 3 ; `onUpgrade` : `if (from < 3) await m.addColumn(notes, notes.inkJson);` (garder la branche `from < 2`). Régénérer `database.g.dart`.
- `NoteDetail`, `saveContent`, `NoteEditorController.flush` et `FakeNoteRepository` portent `inkJson` comme `documentJson`.

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test`
Expected: tous verts.

- [ ] **Step 5: Commit**

```bash
git add pubspec.yaml pubspec.lock lib test docs/formats
git commit -m "feat: ink layer model, open JSON format and storage"
```

---

### Task 2: Opérations sur l'encre (ajout, gomme, lasso, annuler)

**Files:**
- Create: `lib/ink/ink_controller.dart`
- Test: `test/ink/ink_controller_test.dart`

**Interfaces:**
- Consumes: `InkLayer`, `InkStroke`, `InkPoint` (Task 1).
- Produces: `class InkController extends ChangeNotifier` :
  - `InkController([InkLayer initial = const InkLayer()])`, `InkLayer get layer`, `String? toJson()`.
  - `void addStroke(InkStroke s, {required double viewWidth})` (fixe `frameWidth = viewWidth` si encore null).
  - `void erase(List<Offset> path, double radius)` — retire, en **une** étape d'annulation, chaque trait dont un segment passe à moins de `radius + width/2` du chemin de la gomme (gomme « par trait » ; pas de gomme partielle en V1).
  - `Set<String> selection` ; `void selectLasso(List<Offset> polygon)` — sélectionne les traits dont au moins la moitié des points est dans le polygone (pair-impair) ; `void clearSelection()` ; `Rect? get selectionBounds`.
  - `void moveSelection(Offset delta)`, `void scaleSelection(double factor, Offset anchor)` (échelle uniforme, épaisseur incluse, facteur borné 0.1–10), `void recolorSelection(Color c)`, `void deleteSelection()` — une étape d'annulation chacune ; pendant un glisser, `beginTransform()` / `endTransform()` regroupent les déplacements successifs en une seule étape.
  - `bool get canUndo`, `bool get canRedo`, `void undo()`, `void redo()` — pile illimitée d'instantanés `InkLayer` (les traits sont immuables, un instantané ne copie que la liste) ; toute nouvelle action vide la pile de rétablissement.

- [ ] **Step 1: Write the failing tests**

- `'ajouter puis annuler puis rétablir'` : 2 traits ajoutés → `undo()` → 1 trait, `canRedo` ; `redo()` → 2 ; ajouter un 3ᵉ après un `undo` → `canRedo` faux.
- `'la gomme retire les traits touchés, en une étape'` : traits A (0,0)→(100,0) et B (0,50)→(100,50), C (0,200)→(100,200) ; `erase([Offset(50,-10), Offset(50,60)], 8)` → reste C ; `undo()` → A, B, C.
- `'lasso : moitié des points dedans'` : trait de 4 points dont 2 dans le carré → sélectionné ; 1 sur 4 → non.
- `'déplacer, agrandir, recolorer, supprimer la sélection'` : `moveSelection(Offset(10,5))` décale tous les points ; `scaleSelection(2, anchor)` double distances à l'ancre et épaisseur ; `recolorSelection(Corail)` ; `deleteSelection()` ; chaque action annulable seule ; `beginTransform` + 3 `moveSelection` + `endTransform` → un seul `undo` revient à la position d'origine.
- `'frameWidth fixée au premier trait'` : `addStroke(..., viewWidth: 412)` → `layer.frameWidth == 412` ; un 2ᵉ trait avec 900 ne la change pas.

- [ ] **Step 2: Run to verify it fails**

Run: `flutter test test/ink/ink_controller_test.dart`
Expected: FAIL (`ink_controller.dart` absent).

- [ ] **Step 3: Implement `InkController` in `lib/ink/ink_controller.dart`**

Distance point-segment pour la gomme ; pour le lasso, test pair-impair classique.

- [ ] **Step 4: Run to verify it passes**

Run: `flutter test test/ink/ink_controller_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/ink/ink_controller.dart test/ink/ink_controller_test.dart
git commit -m "feat: ink operations - erase, lasso transform, unlimited undo"
```

---

### Task 3: Formes redressées et règle

**Files:**
- Create: `lib/ink/shape_recognizer.dart`, `lib/ink/ruler.dart`
- Test: `test/ink/shape_recognizer_test.dart`, `test/ink/ruler_test.dart`

**Interfaces:**
- Consumes: `ShapeKind`, `InkPoint` (Task 1).
- Produces:
  - `({ShapeKind kind, List<Offset> points})? recognizeShape(List<Offset> raw)` — `points` = la forme idéale en polyligne (ellipse : 48 points ; rectangle et triangle : fermés, premier point répété) ; `null` si rien de reconnu (le trait est alors gardé tel quel).
  - `class Ruler { const Ruler({required this.center, this.angle = 0, this.length = 600}); final Offset center; final double angle /* radians */; final double length; Ruler copyWith(...); }`
  - `List<Offset> snapToRuler(List<Offset> raw, Ruler r, {double tolerance = 24})` — si le **premier** point est à moins de `tolerance` d'un des deux bords (règle de 56 px d'épaisseur), tous les points sont projetés sur ce bord (trait droit) ; sinon `raw` inchangé.

- [ ] **Step 1: Write the failing tests**

`shape_recognizer_test.dart` (tracés générés avec un bruit pseudo-aléatoire fixe de ±3 px) :
- `'trait presque droit → ligne'` : (0,0)→(200,8) bruité → `line`, 2 points proches des extrémités.
- `'boucle carrée → rectangle'` : carré 150×150 bruité → `rectangle`, coins à moins de 10 px des vrais coins.
- `'boucle ronde → ellipse'` : cercle r=80 → `ellipse`, centre à moins de 6 px, rayon à ±10 %.
- `'triangle'` : 3 sommets → `triangle`.
- `'gribouillis → rien'` : zigzag ouvert de 6 allers-retours → `null`.

`ruler_test.dart` :
- `'trait commencé près du bord : redressé sur le bord'` : règle horizontale centrée (300,300) ; trait (100,275)→(400,262) → tous les y = 272 (bord supérieur : 300 − 28).
- `'trait commencé loin : inchangé'`.
- `'règle tournée de 45°'` : les points projetés sont alignés sur la droite à 45°.

- [ ] **Step 2: Run to verify it fails**

Run: `flutter test test/ink/shape_recognizer_test.dart test/ink/ruler_test.dart`
Expected: FAIL (fichiers absents).

- [ ] **Step 3: Implement**

Algorithme de `recognizeShape` (d = diagonale de la boîte englobante) :
1. Fermé si distance(début, fin) < 0,2·d. Ouvert : `line` si l'écart maximal à la droite début–fin < 0,08·longueur, sinon `null`.
2. Fermé : simplifier par Douglas-Peucker (ε = 0,06·d) en ignorant le point final répété ; 3 sommets → `triangle` ; 4 → `rectangle` (si tous les côtés sont à moins de 10° des axes, remplacer par la boîte englobante alignée) ; sinon `ellipse` si l'écart-type des distances au centre / leur moyenne < 0,25 (ellipse = boîte englobante) ; sinon `null`.

- [ ] **Step 4: Run to verify it passes**

Run: `flutter test test/ink`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/ink test/ink
git commit -m "feat: shape straightening and ruler snapping"
```

---

### Task 4: Calque d'encre dans la note (tracé, pression, défilement, enregistrement)

**Files:**
- Create: `lib/ink/ink_painter.dart`, `lib/ink/ink_canvas.dart`
- Modify: `lib/note/note_screen.dart`, `lib/editor/editor_style.dart` (marge basse du document)
- Test: `test/ink/ink_canvas_test.dart`

**Interfaces:**
- Consumes: Tasks 1–3 ; `inkSettingsProvider` (Task 5) n'existe pas encore → ce task prend l'outil courant via un paramètre `InkPen pen` (outil + couleur + épaisseur + opacité, défini ici dans `ink_canvas.dart`, valeurs par défaut du tableau ci-dessus).
- Produces:
  - `enum NoteMode { text, stylus }` (dans `note_screen.dart`) ; barre de modes `SegmentedButton` clés `Key('mode-text')`, `Key('mode-stylus')`, en tête de la barre d'outils, au-dessus de la palette.
  - `class InkPen { const InkPen({required this.tool, required this.color, required this.width, required this.opacity}); … }` et `const defaultPens = <InkTool, InkPen>{…}` (tableau des valeurs par défaut).
  - `class InkCanvas extends StatefulWidget` (`Key('inkCanvas')`) : `InkCanvas({required InkController controller, required ScrollController scroll, required InkPen pen, required bool active, Ruler? ruler, ValueChanged<Ruler>? onRulerChanged})`.
  - `class InkPainter extends CustomPainter` avec `static int debugTessellations` (incrémenté à chaque calcul de contour `getStroke`).
  - Dans `_NoteScreenState` : `InkController ink` (accessible aux tests via `find.byType(InkCanvas)` → `.controller`).

Comportement :
- Le corps de la note (SuperEditor) reçoit un `ScrollController` partagé ; `InkCanvas` est en `Positioned.fill` au-dessus de lui et peint les traits décalés de `-scroll.offset`, mis à l'échelle `inkScale(layer, largeur du corps)`.
- `active == false` (mode Texte) : `IgnorePointer`, encre visible.
- `active == true` (mode Stylet) : stylet, souris et doigt dessinent. Dès qu'un stylet a été vu dans la note, le doigt ne dessine plus et fait défiler (paume posée). Deux doigts : le trait en cours est abandonné et le glisser fait défiler. La molette fait défiler.
- Pression : `PointerEvent.pressure` ramenée sur 0–1 entre `pressureMin` et `pressureMax` ; si l'appareil ne fournit pas de plage (souris, doigt), `realPressure = false` et `perfect_freehand` simule la pression (`simulatePressure: true`).
- Outils : traits de dessin → `addStroke` ; Formes → `recognizeShape` au lever (si `null`, trait brut) ; Gomme → `erase` (chemin de la gomme, rayon = épaisseur/2) ; bout gomme du stylet (`PointerDeviceKind.invertedStylus`) → gomme quel que soit l'outil ; Lasso → polygone en pointillés puis `selectLasso`, cadre de sélection avec poignée d'angle (`Key('lassoResize')`) : glisser dedans = `moveSelection`, poignée = `scaleSelection` depuis l'angle opposé, toucher ailleurs = `clearSelection`. Règle (si `ruler != null`) : affichée, déplaçable à un doigt, poignée de rotation (`Key('rulerRotate')`), et chaque trait passe par `snapToRuler`.
- Le tracé en cours est peint par un second `CustomPainter` dans son propre `RepaintBoundary`. Les contours des traits terminés sont mis en cache par instance de `InkStroke` (immuable, `Expando<Path>`) : seul un trait nouveau ou modifié est recalculé ; les traits terminés sont peints depuis un `ui.Picture` refait quand `controller.layer` change, à partir des contours en cache.
- La page s'allonge : la marge basse du document vaut au moins 300 px sous le bas du dernier trait (`layer.bounds.bottom`), et en mode Stylet 600 px de page blanche de plus sous le contenu.
- Enregistrement : chaque changement de `ink` appelle `_changed()` (même `onChangedDeferred`, `inkJson: ink.toJson()`). À la fermeture (`dispose`) et à la mise en pause, un trait en cours est d'abord terminé (`addStroke`) puis `flush`.
- ↶ ↷ : en mode Stylet ils agissent sur `ink` (Task 5 place les boutons ; ici, `Ctrl+Z` / `Ctrl+Y` suivent le mode).
- Une nouvelle note où l'on a seulement dessiné n'est pas mise à la corbeille (`hasEdits` vrai par l'encre).

- [ ] **Step 1: Write the failing tests** (`test/ink/ink_canvas_test.dart`, écran 1280×900 sauf mention)

- `'mode Stylet : un glisser au doigt trace un trait enregistré'` : nouvelle note → `tap(mode-stylus)` → glisser de (300,400) à (500,450) en 10 pas → 1 trait ; après 700 ms, la note relue a un `inkJson` avec 1 trait ; rouvrir la note → `InkCanvas.controller.layer.strokes` a 1 trait.
- `'mode Texte : le glisser ne dessine pas'` : 0 trait.
- `'stylet vu : le doigt fait défiler au lieu de dessiner'` : un trait au stylet (`kind: PointerDeviceKind.stylus`) puis un glisser au doigt → toujours 1 trait.
- `'pression du stylet enregistrée'` : stylet avec `pressureMin: 0, pressureMax: 1`, pressions 0.2 puis 0.9 → `realPressure` vrai, pressions des points dans cet ordre.
- `'bout gomme du stylet efface'` : 1 trait, puis un passage `invertedStylus` dessus → 0 trait.
- `'trait en cours conservé si l’on quitte la note'` : pointeur posé + 5 déplacements, sans lever, puis `unmountApp` → la note enregistrée a 1 trait.
- `'note seulement dessinée : pas jetée'` : nouvelle note, un trait, retour → la note est dans la bibliothèque, pas à la corbeille.
- `'annuler suit le mode'` : texte « abc » tapé, puis un trait en mode Stylet, `Ctrl+Z` → 0 trait et le texte vaut toujours « abc » ; retour mode Texte, `Ctrl+Z` → le texte change, l'encre non.
- `'les traits terminés ne sont pas recalculés'` : note avec 500 traits seedée (`inkJson`) ; après le premier rendu, mettre `InkPainter.debugTessellations = 0`, tracer un trait de 20 points puis lever → `debugTessellations` ≤ 21 (seul le nouveau trait est calculé, une fois par point puis une fois au lever).
- `'dessin d’un grand écran sur téléphone : réduit, nouveau trait sous le doigt'` : note seedée `frameWidth: 1000` avec un trait jusqu'à x=950 ; écran 375 de large → le trait est peint entièrement dans la largeur (bornes à l'échelle ≤ largeur du corps) ; un nouveau trait au doigt à x=200 (écran) est stocké à x ≈ 200/échelle dans le repère.
- `'la page s’allonge sous le dessin'` : trait tracé à 40 px du bas du corps → l'étendue de défilement permet d'aller au moins 300 px sous ce trait.

- [ ] **Step 2: Run to verify it fails**

Run: `flutter test test/ink/ink_canvas_test.dart`
Expected: FAIL (`InkCanvas` absent).

- [ ] **Step 3: Implement `InkPainter`, `InkCanvas` and wire them in `note_screen.dart`**

`getStroke` de `perfect_freehand` avec les options du tableau ; contour rempli avec `color.withValues(alpha: opacity)` ; surligneur avec `BlendMode.multiply` en thème clair. Formes : polyligne tracée au trait (`PaintingStyle.stroke`, bouts ronds), pas de `getStroke`.

- [ ] **Step 4: Run to verify it passes**

Run: `flutter test`
Expected: tous verts.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat: ink canvas over the note with pressure, palm rejection and autosave"
```

---

### Task 5: Palette Stylet, réglages par outil, favoris, vérification Pixel 8

**Files:**
- Create: `lib/ink/ink_settings.dart`, `lib/ink/stylus_palette.dart`
- Modify: `lib/note/note_screen.dart`, `lib/app/providers.dart`, `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb` (+ `flutter gen-l10n`)
- Test: `test/ink/ink_settings_test.dart`, `test/ink/stylus_palette_test.dart`

**Interfaces:**
- Consumes: `InkPen`, `defaultPens`, `InkCanvas`, `InkController`, `Ruler` (Tasks 2–4) ; `paletteColors` de `lib/editor/text_palette.dart` ; `ColorPicker` (flex_color_picker) comme la palette Texte.
- Produces:
  - `class InkSettings { final InkTool tool; final Map<InkTool, InkPen> pens; final List<InkPen> favorites; final bool rulerOn; InkPen get current; copyWith(...); }`
  - `final inkSettingsProvider = NotifierProvider<InkSettingsNotifier, InkSettings>` : `selectTool(InkTool)`, `updateCurrent({Color? color, double? width, double? opacity})`, `pin()` (ajoute `current` aux favoris, 8 au plus, pas de doublon exact), `unpin(int index)`, `applyFavorite(int index)` (choisit l'outil et lui donne ces réglages), `toggleRuler()`. Persistance shared_preferences : clés `ink_pens` (JSON par outil), `ink_favorites` (JSON), `ink_tool`.
  - `class StylusPalette extends ConsumerWidget` (`Key('stylusPalette')`), `StylusPalette({required InkController ink})`, affichée à la place de `TextPalette` en mode Stylet. Clés : `Key('fav-<i>')` (favoris en tête), `Key('tool-<InkTool.name>')` pour les 8 outils puis `Key('tool-ruler')`, `Key('inkWidth')` (Slider 1–40), `Key('inkOpacity')` (Slider 10–100 %), `Key('inkColor-<HEX>')` pour les 7 couleurs, `Key('inkColor-custom')`, `Key('pinTool')`, `Key('inkUndo')`, `Key('inkRedo')`. Appui long sur un favori → `unpin`.
  - Barre d'actions du lasso (visible quand `ink.selection` n'est pas vide) : `Key('lassoColor-<HEX>')` pour les 7 couleurs, `Key('lassoDelete')`.
  - ARB (FR / EN) : `modeText` « Texte » / « Text », `modeStylus` « Stylet » / « Stylus », `toolFountain` « Plume » / « Fountain pen », `toolPen` « Stylo » / « Pen », `toolPencil` « Crayon » / « Pencil », `toolBrush` « Pinceau » / « Brush », `toolHighlighter` « Surligneur » / « Highlighter », `toolEraser` « Gomme » / « Eraser », `toolLasso` « Lasso » / « Lasso », `toolShape` « Formes » / « Shapes », `toolRuler` « Règle » / « Ruler », `inkWidth` « Épaisseur » / « Thickness », `inkOpacity` « Opacité » / « Opacity », `pinTool` « Épingler l'outil » / « Pin tool », `unpinTool` « Retirer des favoris » / « Remove from favorites », `deleteSelection` « Supprimer la sélection » / « Delete selection ».

- [ ] **Step 1: Write the failing tests**

`ink_settings_test.dart` (shared_preferences en mémoire) :
- `'chaque outil garde ses réglages'` : plume → Corail, 6 ; stylo → Bleu ; revenir à plume → Corail, 6 ; nouveau conteneur (relecture des préférences) → idem.
- `'favoris : épingler, appliquer, retirer, 8 au plus, pas de doublon'`.

`stylus_palette_test.dart` (note ouverte, mode Stylet) :
- `'outils dans l’ordre de la maquette'` : les clés `tool-fountain`, `tool-pen`, `tool-pencil`, `tool-brush`, `tool-highlighter`, `tool-eraser`, `tool-lasso`, `tool-shape`, `tool-ruler` apparaissent dans cet ordre (abscisses croissantes) ; aucun bouton « Écrit→Texte ».
- `'épaisseur, opacité, couleur s’appliquent au trait suivant'` : `tool-brush`, `inkColor-A99BE6`, épaisseur à 20, opacité à 50 % → le trait tracé a ces valeurs.
- `'↶ ↷ de la palette agissent sur l’encre'`.
- `'formes : un carré tracé devient un rectangle'` : outil Formes, carré bruité → trait `shape == ShapeKind.rectangle`.
- `'lasso : recolorer puis supprimer'` : 2 traits, lasso autour d'un → `lassoColor-FF8A6B` le recolore seul ; `lassoDelete` → 1 trait.
- `'règle : un trait près du bord est redressé'` : `tool-ruler`, trait commencé à 10 px du bord → tous les points sur la droite du bord.
- `'favori : épingler puis appliquer'` : pinceau Lilas → `pinTool` → passer au stylo → `fav-0` → outil pinceau Lilas.

- [ ] **Step 2: Run to verify it fails**

Run: `flutter test test/ink/ink_settings_test.dart test/ink/stylus_palette_test.dart`
Expected: FAIL (fichiers absents).

- [ ] **Step 3: Implement `InkSettingsNotifier`, `StylusPalette`, the lasso action bar, and replace the `InkPen` parameter of `InkCanvas` by `ref.watch(inkSettingsProvider).current` in `note_screen.dart`**

Palette en `SingleChildScrollView` horizontal (comme la palette Texte) : favoris · outils · épaisseur/opacité · couleurs · ↶ ↷ · épingler. Icônes Material proches de la maquette (`Icons.edit`, `Icons.create`, `Icons.mode_edit_outline`, `Icons.brush`, `Icons.highlight`, `Icons.cleaning_services`, `Icons.gesture`, `Icons.category`, `Icons.straighten`) avec le nom en infobulle.

- [ ] **Step 4: Run to verify it passes, then analyze**

Run: `flutter test` puis `flutter analyze`
Expected: tous verts ; « No issues found! ».

- [ ] **Step 5: Vérification sur l'émulateur Pixel 8**

Run: `flutter build apk --debug`, `adb install -r build/app/outputs/flutter-apk/app-debug.apk`, ouvrir une note, mode Stylet : tracer à la plume, au surligneur, une forme, utiliser la gomme, le lasso (déplacer, recolorer), la règle ; quitter puis rouvrir la note.
Expected: les traits suivent le doigt sans retard visible, tout est là à la réouverture, la note du Plan 1 et celle du Plan 2 s'ouvrent toujours (migration schéma 3). Captures dans `docs/captures/plan3-*.png`.

- [ ] **Step 6: Commit**

```bash
git add lib test docs/captures
git commit -m "feat: stylus palette with per-tool settings, favorites, lasso actions and ruler"
```
