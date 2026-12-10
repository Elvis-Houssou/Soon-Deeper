# Soon Deeper : refonte du design (v3)

Référence visuelle approuvée : `docs/maquettes/refonte-v3.html` et le kit `docs/brand/` (tokens.json).
Spécification produit d'origine : `docs/superpowers/specs/2026-12-09-soon-deeper-design.md` (inchangée sauf ce qui suit).

## Pourquoi

L'utilisateur trouve l'application « fade » : icônes Material, outils empilés en haut de la note, palette peu lisible,
logo absent, aucune animation. Il veut une application fidèle à la marque, vivante et fluide, où l'écriture et la mise
en forme se font sans effort.

## Objectifs

- Fidélité à la marque : goutte et mot « soon deeper » partout où la marque apparaît (accueil, bibliothèque, icône
  d'application) ; couleurs, typographies, arrondis et mouvements de `docs/brand/tokens.json`.
- Icônes Lucide (trait 1,75) à la place de Material Icons, dans toute l'application.
- Mouvement qui répond aux gestes : transitions de page, panneau qui monte depuis la barre d'outils, pastille qui
  glisse, appuis qui rebondissent ; un seul moment orchestré par écran (la goutte qui se dessine à l'accueil).
  « Réduire les animations » du système coupe tout.
- Note : barre d'outils flottante en bas (Texte, Stylet, Insérer, Page) ; chaque outil ouvre un panneau qui monte
  depuis le bas, se ferme en le tirant ou en touchant à nouveau l'outil. Plus rien en haut de la page.
- Couleurs proposées d'abord pour le texte et le stylet, dans cet ordre : Abysse, Blanc, Sarcelle, Bleu, Corail,
  Safran, Sauge, Lilas, Rouge (#E5484D), Ardoise (#6B7A90).
- Images : dans le texte, à gauche ou à droite avec du texte à côté, derrière le texte, devant le texte (plan 7).
- Autocollants Fluent Emoji 3D (MIT) en 5 thèmes, et émojis (plan 7).

## Non-objectifs

- La musique d'ambiance (bouton ♫ de la maquette) : pas de fonctionnalité audio dans cette refonte.
- Un texte biblique embarqué : on insère la référence, l'utilisateur écrit ou colle le texte (droits d'auteur des
  traductions).
- Un vrai habillage du texte autour d'une image de forme libre : l'éditeur ne le permet pas.

## Décisions sur les trois remarques du 10 déc.

1. **Catégories, sous-catégories, thèmes, orateurs, versets** (téléphone). La rangée de pastilles montre un niveau à
   la fois : « Toutes » et les catégories principales. Toucher une catégorie qui a des sous-catégories descend d'un
   niveau : pastille retour « ‹ Méditations », pastille « Tout Méditations », puis ses sous-catégories. Au bout de la
   rangée, « Parcourir » ouvre un grand panneau avec tout le rangement : arbre des catégories dépliable, thèmes,
   orateurs, versets, marque-pages, corbeille, avec les nombres de notes. Un filtre autre qu'une catégorie (thème,
   orateur, verset, marque-pages) s'affiche en tête de rangée comme pastille avec une croix pour l'enlever. Sur
   tablette et ordinateur, la colonne latérale reste, redessinée.
2. **Versets** (panneau Insérer, onglet Verset, plan 7). Un champ où l'on tape n'importe quelle référence
   (« Jean 3:16 », « Ps 23 », « 1 Co 13:4-7 ») avec complétion des noms de livres et validation en direct ; dessous,
   « Récents » : les références déjà utilisées dans vos notes, la plus récente d'abord. Le verset inséré reçoit le
   style par défaut ; le curseur se place dedans pour écrire ou coller le texte.
3. **Émojis** (panneau Insérer, plan 7). Deux onglets côte à côte : Autocollants (Fluent 3D) et Émojis (tous les
   émojis du système, avec recherche et récents). Les deux se posent sur la page, se déplacent, se tournent et se
   redimensionnent de la même façon.

## Approches considérées

- **Retoucher le thème Material seulement** (couleurs, icônes) : rapide, mais laisse les outils en haut et la
  bibliothèque inchangée ; ne répond pas à la demande.
- **Refonte progressive par écrans, en deux plans** (retenue) : plan 6 = système de design, logo, icônes,
  transitions, bibliothèque, barre d'outils et panneaux de la note ; plan 7 = images autour du texte, autocollants et
  émojis, versets. Chaque plan livre une application qui fonctionne.
- **Réécriture de l'éditeur** : hors de proportion ; l'éditeur actuel (super_editor) reste.

## Laissé au constructeur

Valeurs exactes des courbes et durées : celles de tokens.json ; détails de mise en page des panneaux tant qu'ils
reprennent la maquette.
