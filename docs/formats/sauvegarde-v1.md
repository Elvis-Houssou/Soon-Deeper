# Format de sauvegarde Soon Deeper — version 1

Une sauvegarde est un fichier **zip** ordinaire (`soon-deeper-sauvegarde-AAAA-MM-JJ.zip`). On peut l'ouvrir avec n'importe quel outil d'archives.

## Contenu

| Entrée | Rôle |
|---|---|
| `backup.json` | Toutes les données, en JSON UTF-8. |
| `images/<nom>` | Un fichier par image des notes (photos posées sur la page, photos de fond). `<nom>` est un uuid suivi de l'extension d'origine en minuscules, par exemple `3f2a…-9c.jpg`. |

## `backup.json`

```json
{
  "format": "soon-deeper-backup",
  "v": 1,
  "createdAt": 1765363200000,
  "tables": {
    "notes": [ … ],
    "categories": [ … ],
    "themes": [ … ],
    "speakers": [ … ],
    "noteThemes": [ … ],
    "noteSpeakers": [ … ],
    "noteVerses": [ … ],
    "bookmarks": [ … ],
    "verseStyles": [ … ]
  }
}
```

- `createdAt` est en millisecondes depuis le 1er janvier 1970 (UTC).
- Chaque ligne reprend les colonnes de la base locale, avec leurs noms en camelCase. Les dates sont en millisecondes.
- `notes[].documentJson` est le texte de la note, au format de document de l'éditeur (blocs, styles, versets).
- `notes[].inkJson` est la couche libre (encre, photos, autocollants) : voir [`encre-v1.md`](encre-v1.md). Les photos y sont désignées par leur nom dans `images/`.
- `notes[].paperPhoto` est le nom, dans `images/`, de la photo de fond.
- `verseStyles[].json` est un style de verset créé par l'utilisateur.

Les réglages de l'appareil (thème, langue, papier par défaut) ne sont pas sauvegardés.

## Restauration

La restauration **ajoute et met à jour, elle ne supprime jamais rien** :

- **Note absente de l'appareil :** elle est ajoutée.
- **Note présente sur l'appareil :**
  - remplacée seulement si la copie de la sauvegarde est plus récente (`updatedAt`) ;
  - sinon la note de l'appareil est gardée.
  - Ses thèmes, orateurs et versets suivent la copie retenue.
- **Catégories, thèmes, orateurs, styles et marque-pages :** ajoutés s'ils manquent.
- **Images :** n'importe quelle entrée hors de `images/`, ou dont le nom n'est pas un nom de fichier simple, est ignorée.
- **Fichier refusé sans rien modifier :**
  - un fichier qui n'est pas une sauvegarde ;
  - une sauvegarde d'une version plus récente (`v` > 1) ;
  - une sauvegarde abîmée.
