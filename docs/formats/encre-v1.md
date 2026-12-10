# Format de l'encre — version 1

La couche libre d'une note (traits du stylet) est enregistrée en JSON dans la colonne `notes.inkJson`. Une note sans dessin y a `NULL`.

```json
{
  "v": 1,
  "fw": 900,
  "strokes": [
    {"id": "7f3c…", "t": "fountain", "c": "FF0B1530", "w": 3, "o": 1, "rp": true,
     "pts": [12.5, 40.1, 0.42, 13.0, 41.7, 0.55]},
    {"id": "a91d…", "t": "shape", "c": "FFFF8A6B", "w": 2.5, "o": 1, "s": "rectangle",
     "pts": [0, 0, 0.5, 100, 0, 0.5, 100, 80, 0.5, 0, 80, 0.5, 0, 0, 0.5]}
  ]
}
```

- `v` : version du format (1). Un lecteur ignore un fichier d'une autre version.
- `fw` : largeur du corps de la note (pixels logiques) quand le premier trait a été tracé. À l'affichage, le dessin est réduit d'un facteur `min(1, largeur affichée / fw)`.
- `strokes` : traits, dans l'ordre de dessin (le dernier est au-dessus).
  - `id` : identifiant unique (uuid).
  - `t` : outil — `fountain` (plume), `pen` (stylo), `pencil` (crayon), `brush` (pinceau), `highlighter` (surligneur), `shape` (forme).
  - `c` : couleur ARGB en hexadécimal (`AARRGGBB`).
  - `w` : épaisseur en pixels logiques ; `o` : opacité de 0 à 1.
  - `rp` : présent et vrai si la pression vient du stylet ; absent, la pression est simulée.
  - `s` : pour une forme redressée, `line`, `rectangle`, `ellipse` ou `triangle` ; les points sont alors la forme idéale.
  - `pts` : suite à plat `x, y, pression` ; x et y en pixels logiques depuis le coin haut gauche du corps de la note (sous le titre), arrondis à 0,1 ; pression de 0 à 1, arrondie à 0,01.
- Un champ inconnu est ignoré.
- Un trait ou un objet illisible est ignoré seul ; le reste du dessin s'affiche.

## Objets de page (`items`)

Photos et autocollants posés sur la page, dessinés au-dessus du texte et sous l'encre. Même repère que les traits (`fw` compris).

```json
"items": [
  {"id": "c2e0…", "k": "image", "r": "5b1f….jpg", "x": 40, "y": 120, "w": 300, "h": 200,
   "rot": 0.12, "crop": [0.1, 0.2, 0.9, 0.8], "f": "sepia"},
  {"id": "e81a…", "k": "sticker", "r": "dove", "x": 400, "y": 60, "w": 96, "h": 96}
]
```

- `k` : `image` (photo ou image importée) ou `sticker` (autocollant intégré).
- `r` : pour une image, le nom du fichier dans le dossier `images` de l'appli ; pour un autocollant, son identifiant (`cross`, `dove`, `flame`, `crown`, `heart`, `star`, `olive`, `fish`, `anchor`, `lamp`, `wheat`, `bible`, `chalice`, `sunrise`).
- `x`, `y`, `w`, `h` : cadre de l'objet en pixels logiques.
- `rot` : rotation en radians autour du centre du cadre ; absent = 0.
- `crop` : partie visible de l'image, `[gauche, haut, droite, bas]` de 0 à 1 ; absent = image entière.
- `f` : filtre d'affichage, `warm`, `cool`, `mono`, `sepia` ou `fade` ; absent = aucun. Le fichier d'origine n'est jamais modifié.

## Fond de la note

Le fond n'est pas dans ce JSON : c'est une propriété de la note (`paper` = `blank`, `grid`, `lined`, `dotted`, `parchment`, `abyss`, `dawn`, `photo` ou `color` ; `paperColor` ARGB pour `color` ; `paperPhoto` nom de fichier du dossier `images` pour `photo`).
