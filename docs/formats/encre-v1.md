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
