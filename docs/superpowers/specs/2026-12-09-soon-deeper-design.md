# Soon Deeper — Document de conception

> Date : 9 décembre 2026 · Statut : brouillon à valider
> Famille : produit **Soon** (seul le préfixe est partagé ; identité visuelle propre)
> Maquettes validées : `.superpowers/brainstorm/3898-1796822119/content/` → `identite-v2-fusion.html`, `mise-en-forme-v1.html`

Légende : **[décidé]** = choix du porteur de projet · **[proposition]** = choix de Claude, modifiable · **[au builder]** = laissé à celui qui construit.

---

## 1. Intention

Soon Deeper est un **carnet de méditation chrétienne** pour téléphone, tablette et ordinateur. On y écrit ses méditations personnelles et ses notes d'enseignement (culte, conférence, étude) avec une **liberté totale de mise en forme** et un **rangement qui permet de tout retrouver**.

### Pourquoi
Aujourd'hui, les chrétiens prennent ces notes dans l'app Notes du téléphone ou une app de notes sur iPad. Deux frustrations **[décidé]** :
1. **Liberté d'expression trop limitée** : impossible de grossir un passage, colorer, encadrer, dessiner, mettre des formes comme on veut.
2. **Rangement pénible** : retrouver une méditation des mois plus tard est « très, très énervant » parce que rien n'est vraiment classé.

### Ressenti visé [décidé]
L'utilisateur doit être **joyeux de méditer et content d'écrire**. L'app doit être **libre, facile, fascinante**, « grandiose ». Certains reçoivent des images ou des dessins pendant la méditation : ils doivent pouvoir les dessiner.

### Public et modèle [décidé]
- **Les chrétiens du monde entier**, dès le lancement.
- **100 % gratuit**, sans version premium. Le but est de faire connaître la marque Soon et de bénir largement.
- Publié sur **App Store et Play Store** (+ stores desktop, voir §7).

---

## 2. Objectifs, non-objectifs, anti-objectifs

**Objectifs**
- Écrire au clavier **ou** au stylet, mélangés sur une même page.
- Mettre en forme avec une liberté proche d'un carnet papier + feutres, mais plus rapide.
- Reconnaître automatiquement les références bibliques et les styliser.
- Ranger et retrouver n'importe quelle note en quelques secondes.

**Non-objectifs**
- Pas de Bible intégrée ni de texte biblique fourni (évite les licences). L'utilisateur écrit ou colle le texte du verset lui-même **[décidé]**.
- Pas de réseau social, pas de fil, pas de commentaires publics.
- Pas de version web **[décidé]**.

**Anti-objectifs** (ce qui ferait échouer le produit même s'il « marche »)
- Une app où la belle mise en forme est **lente** : en plein enseignement, il faut suivre l'orateur.
- Des notes manuscrites **introuvables** (le rangement doit couvrir le stylet aussi).
- Perdre une note. Une méditation est intime et irremplaçable.
- Exiger un compte ou une connexion pour écrire.
- Publicité ou collecte de données personnelles.

---

## 3. Approches techniques considérées

| Approche | Pour | Contre |
|---|---|---|
| **Flutter** ✅ retenue | Un seul code pour iOS, iPadOS, Android, Windows, macOS. Moteur de rendu propre → idéal pour une page libre mélangeant encre, texte, images, fonds. Pression du stylet gérée. Desktop mature. | Pas de réutilisation des compétences React des autres projets Soon (tous en Next.js). |
| React Native + Expo | Proche de l'écosystème React existant | Desktop fragile (RN Windows/macOS), dessin libre moins abouti hors mobile |
| Apps natives par plateforme | Meilleure intégration Apple Pencil (PencilKit, Scribble) | 3 à 4 bases de code pour un produit gratuit : intenable |

**Choix : Flutter [proposition]**, parce que le cœur du produit est une page libre et fluide identique sur tous les appareils.

---

## 4. Fonctionnalités

### 4.1 La page (éditeur) [décidé sauf mention]

**Modèle de page [proposition]** — hybride, comme les apps de prise de notes manuscrites de référence :
- une **couche texte** qui s'écoule en colonne (titres, paragraphes, versets, listes, encadrés) ;
- une **couche libre** par-dessus, ancrée à la page : encre du stylet, images, autocollants, formes.
- Pages en défilement continu (pas de pagination stricte) **[proposition]**, avec export en pages A4/Lettre.

**Quatre palettes** (validées en maquette, `mise-en-forme-v1.html`) :

1. **Texte (clavier)**
   - Styles rapides en un geste : Titre, Sous-titre, Verset, Révélation, Citation, Prière, + « Mes styles ».
   - Police, taille, gras/italique/souligné/barré, couleur du texte, surligneur, alignement, listes, cases à cocher, cadre, effets (ombre, lueur).
   - Panneau contextuel à droite (tablette/desktop) ou feuille du bas (téléphone) pour l'élément sélectionné.
2. **Stylet**
   - Outils : plume, stylo, crayon, pinceau, surligneur, gomme, lasso, formes (avec redressement automatique), règle.
   - Épaisseur, opacité, couleurs (palette + couleur libre). Chaque outil mémorise ses réglages ; outils favoris épinglables.
   - Sensibilité à la pression (Apple Pencil, stylets Android/Samsung, stylets Windows).
   - Lasso : déplacer, redimensionner, recolorer, **convertir l'écriture en texte**.
   - Sur téléphone sans stylet : dessin au doigt.
3. **Insérer** : photo/image (recadrage, filtres simples, annotation au stylet), autocollants et pictos chrétiens (croix, colombe, flamme, couronne…), encadrés, séparateurs décoratifs, verset, orateur, lien vers une autre note.
4. **Page** : fond de page (blanche, petits carreaux, lignée, pointillés, parchemin, Abysse, Aube, photo personnelle, couleur unie) et **ambiance musicale** (piano doux, pluie & prière, nappes d'adoration, silence, import de sa propre musique), volume réglable, lecture pendant l'écriture.

Choix de la page **quadrillée (cahier) ou blanche** : par note, avec un défaut réglable **[décidé]**.

Annuler / rétablir illimité dans la session ; enregistrement automatique continu.

### 4.2 Les versets [décidé]

- **Détection automatique** des références pendant la frappe : « Jean 3:16 », « Jn 3.16-18 », « 1 Co 13 », « Ps 23 », « Romains 8:28-39 », abréviations usuelles, dans toutes les langues de l'app.
- La référence détectée (et le paragraphe de texte qui la suit, si l'utilisateur l'a collé/écrit) reçoit le **style de verset par défaut**, modifiable ensuite à la main.
- **12 styles intégrés** : Surligné, Halo (Abysse), Carte dégradée, Parchemin à lettrine, Grande citation, Post-it manuscrit, Ruban, Bulle, Néon, Double cadre doré, Machine à écrire, Affiche mot-clé.
- **Créateur de style** : point de départ, police, taille, couleur, position de la référence (au-dessus / en dessous / badge), alignement, icône, effets (italique, ombre, inclinaison, lueur). Un style enregistré peut devenir le style par défaut.
- Actions sur un verset : changer de style, appliquer à tous les versets de la note, **voir toutes les notes qui citent ce passage**.
- Les références sont stockées sous forme normalisée (livre, chapitre, verset début/fin) indépendante de la langue, pour que « Jean 3:16 » et « John 3:16 » soient le même passage **[proposition]**.

### 4.3 Le rangement [décidé sauf mention]

Chaque note peut porter :
- une **catégorie** et une **sous-catégorie** (arborescence libre : Méditations › Paix…) ;
- un ou plusieurs **thèmes** et **sous-thèmes** ;
- un ou plusieurs **orateurs** ;
- des **versets** (ajoutés automatiquement par la détection) ;
- une date, un lieu/événement facultatif (« Culte du dimanche »).

Plus :
- **Marque-pages** : sur une note entière ou à un endroit précis d'une note.
- **Index automatique des versets** : une entrée par livre/chapitre, avec le nombre de notes (« Romains 8 → 7 notes ») **[proposition]**.
- **Recherche** : plein texte sur le texte tapé, les titres, les orateurs, les thèmes, les versets, **et l'écriture manuscrite reconnue** **[proposition]**.
- Filtres combinables (orateur + thème + période…).
- Vues : grille de cartes (aperçu) ou liste.
- Rangement automatique **[proposition]** : à la création, l'app suggère catégorie/thème à partir des versets et mots-clés déjà associés ; l'utilisateur valide d'un geste. Aucun rangement n'est imposé.

### 4.4 Thèmes et confort
- Thème **clair par défaut**, thème **sombre**, et **automatique** (suit l'appareil) **[décidé]**.
- Langues de l'interface au lancement : **français et anglais** ; espagnol et portugais ensuite **[proposition]**. Les noms des livres bibliques et leurs abréviations sont fournis par langue.
- Accessibilité : tailles de texte système, contraste AA sur l'interface (les styles décoratifs créés par l'utilisateur sont libres), lecteur d'écran sur la navigation.

### 4.5 Sauvegarde, synchronisation, export [proposition]
- **Stockage local d'abord** : l'app fonctionne entièrement hors connexion, sans compte.
- **Synchronisation gratuite via le stockage de l'utilisateur** : Google Drive (fonctionne sur toutes les plateformes, donc iPhone + PC Windows possible) ; iCloud en option pour les utilisateurs 100 % Apple. Aucun serveur Soon à payer, les notes restent chez l'utilisateur.
- **Export** : PDF (une note ou un carnet), image (partager un verset stylisé en carte), sauvegarde complète en un fichier (restaurable).
- Verrouillage facultatif de l'app (Face ID / empreinte / code).

---

## 5. Identité de marque [décidé]

Validée en maquette (`identite-v2-fusion.html`) : fusion des pistes « Abysse » (logo, couleurs) et « Atelier » (versets surlignés, écriture libre).

- **Nom** : Soon Deeper. Écriture du logo : « soon » petit et espacé au-dessus de « deeper » en Outfit Light, minuscules.
- **Symbole** : une goutte qui plonge, contenant trois ondes de plus en plus profondes (« Un abîme appelle un autre abîme », Ps 42:8). Dégradé aqua → bleu.
- **Couleurs de marque** : Abysse `#0B1530`, Profondeur `#0F3B4C`, Aqua `#5EE6D0` (accent en sombre), Sarcelle `#0E7C70` (accent en clair), Écume `#F7FAFC` (fond clair).
- **Surligneurs** : Corail `#FF8A6B` (verset par défaut), Safran `#F6B93B`, Sauge `#8FBF9F`, Lilas `#A99BE6`, Bleu `#2F7CF6`.
- **Typographies** : Outfit (titres, logo), Manrope (texte, interface), Caveat (style manuscrit proposé). Polices supplémentaires pour l'utilisateur : Playfair Display, Cormorant Garamond, Kalam, Space Mono, Abril Fatface (toutes sous licence libre OFL) **[proposition]**.
- **Ne pas reprendre** les motifs des autres produits Soon (horizon, or, S stylisé) **[décidé]**.
- Le symbole des maquettes est une esquisse : il faudra un **SVG final redessiné** (designer, ou générateur d'images puis vectorisation).

---

## 6. Parcours principaux

1. **Premier lancement** : 3 écrans d'accueil (écrire librement · versets reconnus · tout retrouver), choix de la langue et du thème, choix du papier par défaut. Pas de compte.
2. **Notes en direct pendant un culte** : bouton « + » → nouvelle note → saisie rapide orateur/thème (facultatif, peut se faire après) → écriture. Les versets se stylisent seuls. Objectif : **écrire dans les 3 secondes** après l'ouverture de l'app **[proposition]**.
3. **Méditation personnelle** : choisir un fond et une ambiance musicale, écrire, dessiner, insérer une image reçue.
4. **Retrouver** : recherche ou navigation par catégorie / orateur / verset / marque-page.
5. **Partager un verset stylisé** en image (seul partage prévu).

---

## 7. Contraintes techniques

- **Plateformes** : iOS, iPadOS, Android (téléphone + tablette), Windows, macOS **[décidé : mobile + desktop]**. Linux non prévu **[proposition]**.
- **Reconnaissance de l'écriture** : Google ML Kit Digital Ink (gratuite, hors connexion) **ne fonctionne que sur iOS et Android**. Sur Windows/macOS, la recherche dans l'écriture manuscrite se fera via l'index calculé sur mobile et synchronisé, ou via les API système (Windows Ink, Vision sur macOS) **[au builder]**.
- **Musique d'ambiance** : uniquement des pistes libres de droits (CC0 ou licence commerciale gratuite vérifiée) embarquées ; import de fichiers locaux par l'utilisateur.
- **Polices** : uniquement sous licence OFL ou équivalente, embarquées dans l'app.
- **Performance** : tracé du stylet sans latence perceptible ; ouverture d'une note de plusieurs pages avec images en moins d'une seconde sur un appareil milieu de gamme.
- **Données** : format de sauvegarde ouvert et documenté, pour que l'utilisateur ne perde jamais ses notes.
- **Confidentialité** : aucune donnée personnelle collectée ; statistiques d'usage seulement anonymes et désactivables (ou aucune).

---

## 8. Laissé au builder

- Choix des bibliothèques Flutter (éditeur de texte riche, moteur d'encre, base locale).
- Structure exacte du format de note (blocs texte + couche libre).
- Stratégie de résolution des conflits de synchronisation.
- Algorithme de détection des références bibliques (tables d'abréviations par langue).
- Ordre de construction à l'intérieur de chaque version (le découpage V1 / V1.1 / V1.2 est décidé, §9).

## 9. Découpage en versions [décidé le 9 déc. 2026]

- **V1 (lancement)** : éditeur texte + stylet + images + fonds, 12 styles de versets + créateur, détection des versets, rangement complet (catégories, thèmes, orateurs, versets, marque-pages), recherche texte, thèmes clair/sombre, FR + EN, stockage local, export PDF, sauvegarde/restauration.
- **V1.1** : synchronisation Google Drive / iCloud, recherche et conversion de l'écriture manuscrite, ambiances musicales, partage de verset en image.
- **V1.2** : espagnol, portugais, rangement automatique suggéré, verrouillage de l'app.
