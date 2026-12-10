// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'Soon Deeper';

  @override
  String get libraryTitle => 'Mes notes';

  @override
  String get untitled => 'Sans titre';

  @override
  String get allNotes => 'Toutes les notes';

  @override
  String get categories => 'Catégories';

  @override
  String get themes => 'Thèmes';

  @override
  String get speakers => 'Orateurs';

  @override
  String get verses => 'Versets';

  @override
  String get bookmarks => 'Marque-pages';

  @override
  String get trash => 'Corbeille';

  @override
  String get emptyLibrary =>
      'Aucune note pour l’instant. Touchez + pour commencer.';

  @override
  String get noNotesHere => 'Aucune note ici.';

  @override
  String get search => 'Rechercher';

  @override
  String get settings => 'Réglages';

  @override
  String get newNote => 'Nouvelle note';

  @override
  String get noteTitleHint => 'Titre';

  @override
  String get noteBodyHint => 'Écris ta méditation…';

  @override
  String get info => 'Infos';

  @override
  String get moveToTrash => 'Mettre à la corbeille';

  @override
  String get bookmark => 'Marque-page';

  @override
  String get category => 'Catégorie';

  @override
  String get noCategory => 'Aucune';

  @override
  String get event => 'Événement';

  @override
  String get eventHint => 'Conférence, culte du dimanche…';

  @override
  String get paper => 'Papier';

  @override
  String get paperGrid => 'Quadrillée';

  @override
  String get paperBlank => 'Blanche';

  @override
  String get add => 'Ajouter';

  @override
  String get newCategory => 'Nouvelle catégorie';

  @override
  String get newTheme => 'Nouveau thème';

  @override
  String get newSpeaker => 'Nouvel orateur';

  @override
  String get name => 'Nom';

  @override
  String get cancel => 'Annuler';

  @override
  String get ok => 'OK';

  @override
  String get searchHint =>
      'Rechercher dans les notes, les versets, les orateurs…';

  @override
  String get noResults => 'Aucun résultat.';

  @override
  String get theme => 'Thème';

  @override
  String get themeAuto => 'Automatique';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get language => 'Langue';

  @override
  String get languageDevice => 'Appareil';

  @override
  String get defaultPaper => 'Papier par défaut';

  @override
  String get restore => 'Restaurer';

  @override
  String get deleteForever => 'Supprimer définitivement';

  @override
  String get deleteForeverConfirm =>
      'Supprimer définitivement cette note ? Cette action est irréversible.';

  @override
  String get delete => 'Supprimer';

  @override
  String get trashEmpty => 'La corbeille est vide.';

  @override
  String get trashInfo =>
      'Les notes sont supprimées définitivement après 30 jours.';

  @override
  String get quickTitle => 'Titre';

  @override
  String get quickSubtitle => 'Sous-titre';

  @override
  String get quickVerse => 'Verset';

  @override
  String get quickRevelation => 'Révélation';

  @override
  String get quickQuote => 'Citation';

  @override
  String get quickPrayer => 'Prière';

  @override
  String get myStyles => 'Mes styles';

  @override
  String get noCustomStyles => 'Aucun style personnel pour l’instant';

  @override
  String get font => 'Police';

  @override
  String get textSizeDown => 'Plus petit';

  @override
  String get textSizeUp => 'Plus grand';

  @override
  String get bold => 'Gras';

  @override
  String get italic => 'Italique';

  @override
  String get underline => 'Souligné';

  @override
  String get strikethrough => 'Barré';

  @override
  String get textColor => 'Couleur du texte';

  @override
  String get highlighter => 'Surligneur';

  @override
  String get alignment => 'Alignement';

  @override
  String get alignLeft => 'À gauche';

  @override
  String get alignCenter => 'Centré';

  @override
  String get alignRight => 'À droite';

  @override
  String get bullets => 'Liste à puces';

  @override
  String get numbers => 'Liste numérotée';

  @override
  String get checklist => 'Cases à cocher';

  @override
  String get frame => 'Cadre';

  @override
  String get effect => 'Effet';

  @override
  String get effectShadow => 'Ombre';

  @override
  String get effectGlow => 'Lueur';

  @override
  String get undo => 'Annuler';

  @override
  String get redo => 'Rétablir';

  @override
  String get colorNone => 'Aucune';

  @override
  String get colorCustom => 'Couleur libre';

  @override
  String verseDetected(String ref) {
    return 'Détecté automatiquement · $ref';
  }

  @override
  String get verseStyle => 'Style du verset';

  @override
  String get applyToAllVerses => 'Appliquer à tous les versets';

  @override
  String get useAsDefault => 'Utiliser par défaut';

  @override
  String get saveAsStyle => 'Enregistrer comme style';

  @override
  String seeNotesWith(String passage) {
    return 'Voir les notes avec $passage';
  }

  @override
  String get removeVerseStyle => 'Retirer le style verset';

  @override
  String get myVerseStyles => 'Mes styles de versets';

  @override
  String get newStyle => 'Nouveau style';

  @override
  String get styleCreator => 'Créer mon style';

  @override
  String get startFrom => 'Point de départ';

  @override
  String get baseHighlight => 'Surligné';

  @override
  String get baseCard => 'Carte';

  @override
  String get baseBubble => 'Bulle';

  @override
  String get baseFrame => 'Cadre';

  @override
  String get basePlain => 'Simple';

  @override
  String get verseFont => 'Police du verset';

  @override
  String sizeLabel(int size) {
    return 'Taille : $size px';
  }

  @override
  String get mainColor => 'Couleur principale';

  @override
  String get reference => 'Référence';

  @override
  String get refTop => 'Au-dessus';

  @override
  String get refBottom => 'En dessous';

  @override
  String get refBadge => 'Badge';

  @override
  String get iconLabel => 'Icône';

  @override
  String get effects => 'Effets';

  @override
  String get fxTilt => 'Incliné';

  @override
  String get styleName => 'Nom du style';

  @override
  String get defaultStyleName => 'Mon style';

  @override
  String get save => 'Enregistrer';

  @override
  String get defaultVerseStyle => 'Style de verset par défaut';

  @override
  String deleteStyleConfirm(String name) {
    return 'Supprimer le style « $name » ? Les versets qui l’utilisent prendront le style par défaut.';
  }

  @override
  String get edit => 'Modifier';

  @override
  String get sampleVerse =>
      'Et la paix de Dieu, qui surpasse toute intelligence, gardera vos cœurs et vos pensées en Jésus-Christ.';

  @override
  String get modeText => 'Texte';

  @override
  String get modeStylus => 'Stylet';

  @override
  String get toolFountain => 'Plume';

  @override
  String get toolPen => 'Stylo';

  @override
  String get toolPencil => 'Crayon';

  @override
  String get toolBrush => 'Pinceau';

  @override
  String get toolHighlighter => 'Surligneur';

  @override
  String get toolEraser => 'Gomme';

  @override
  String get toolLasso => 'Lasso';

  @override
  String get toolShape => 'Formes';

  @override
  String get toolRuler => 'Règle';

  @override
  String get inkWidth => 'Épaisseur';

  @override
  String get inkOpacity => 'Opacité';

  @override
  String get pinTool => 'Épingler l\'outil';

  @override
  String get unpinTool => 'Retirer des favoris';

  @override
  String get deleteSelection => 'Supprimer la sélection';

  @override
  String get inkNewerVersion =>
      'Dessin créé par une version plus récente de l\'appli';

  @override
  String get noteNotFound => 'Note introuvable';

  @override
  String get modeInsert => 'Insérer';

  @override
  String get modePage => 'Page';

  @override
  String get insertPhoto => 'Photo';

  @override
  String get insertSticker => 'Autocollant';

  @override
  String get insertBox => 'Encadré';

  @override
  String get insertSeparator => 'Séparateur';

  @override
  String get insertVerse => 'Verset';

  @override
  String get insertSpeaker => 'Orateur';

  @override
  String get insertLink => 'Lien';

  @override
  String get verseReference => 'Référence';

  @override
  String get photoGallery => 'Galerie';

  @override
  String get photoCamera => 'Appareil photo';

  @override
  String get imageMissing => 'Image introuvable';

  @override
  String get itemDelete => 'Supprimer l\'objet';

  @override
  String get itemCrop => 'Recadrer';

  @override
  String get cropReset => 'Image entière';

  @override
  String get filterNone => 'Original';

  @override
  String get filterWarm => 'Chaud';

  @override
  String get filterCool => 'Froid';

  @override
  String get filterMono => 'Noir et blanc';

  @override
  String get filterSepia => 'Sépia';

  @override
  String get filterFade => 'Pâli';

  @override
  String get paperLined => 'Lignée';

  @override
  String get paperDotted => 'Pointillée';

  @override
  String get paperParchment => 'Parchemin';

  @override
  String get paperAbyss => 'Abysse';

  @override
  String get paperDawn => 'Aube';

  @override
  String get paperPhoto => 'Ma photo';

  @override
  String get paperColor => 'Couleur unie';

  @override
  String get backupSection => 'Sauvegarde';

  @override
  String get backupCreate => 'Créer une sauvegarde';

  @override
  String get backupRestore => 'Restaurer une sauvegarde';

  @override
  String get backupFileStem => 'sauvegarde';

  @override
  String get backupSaved => 'Sauvegarde enregistrée';

  @override
  String get backupRestoreConfirm =>
      'Les notes de la sauvegarde seront ajoutées. Aucune note de cet appareil ne sera supprimée.';

  @override
  String get backupRestoreAction => 'Restaurer';

  @override
  String backupRestored(int added, int updated) {
    String _temp0 = intl.Intl.pluralLogic(
      added,
      locale: localeName,
      other: '$added ajoutées',
      one: '1 ajoutée',
      zero: '0 ajoutée',
    );
    String _temp1 = intl.Intl.pluralLogic(
      updated,
      locale: localeName,
      other: '$updated mises à jour',
      one: '1 mise à jour',
      zero: '0 mise à jour',
    );
    return 'Restauration terminée : $_temp0, $_temp1';
  }

  @override
  String get backupNewer =>
      'Cette sauvegarde vient d\'une version plus récente de Soon Deeper. Mettez l\'application à jour.';

  @override
  String get backupNotABackup =>
      'Ce fichier n\'est pas une sauvegarde Soon Deeper.';

  @override
  String get backupWriteFailed =>
      'Impossible d\'écrire sur l\'appareil (espace plein ?). Vos notes n\'ont pas été modifiées.';

  @override
  String unfinishedSave(String name) {
    return 'L\'enregistrement de « $name » ne s\'est pas terminé. Recommencez-le.';
  }

  @override
  String get backupDamaged =>
      'Cette sauvegarde est abîmée. Rien n\'a été modifié.';

  @override
  String get exportPdf => 'Exporter en PDF';

  @override
  String get exportNotebook => 'Exporter ce carnet en PDF';

  @override
  String get exportStart => 'Exporter';

  @override
  String get exportPaperLetter => 'Lettre';

  @override
  String exportProgress(int index, int count) {
    return 'Note $index sur $count';
  }

  @override
  String get exportImagesHint =>
      'Les pages sont enregistrées comme des images.';

  @override
  String get exportSaved => 'PDF enregistré';

  @override
  String get welcomeTitle1 => 'Écrivez librement';

  @override
  String get welcomeBody1 =>
      'Texte, stylet, photos et autocollants sur la même page.';

  @override
  String get welcomeTitle2 => 'Vos versets reconnus';

  @override
  String get welcomeBody2 =>
      'Tapez « Jean 3:16 » : le verset prend son style tout seul.';

  @override
  String get welcomeTitle3 => 'Tout retrouver';

  @override
  String get welcomeBody3 =>
      'Catégories, thèmes, orateurs, versets et marque-pages.';

  @override
  String get welcomeTitle4 => 'Vos préférences';

  @override
  String get welcomeNext => 'Suivant';

  @override
  String get welcomeSkip => 'Passer';

  @override
  String get welcomeStart => 'Commencer';

  @override
  String get allChip => 'Toutes';

  @override
  String get browse => 'Parcourir';

  @override
  String allOf(String name) {
    return 'Tout $name';
  }

  @override
  String get secStyles => 'Styles';

  @override
  String get secFormat => 'Mise en forme';

  @override
  String get secColor => 'Couleur';

  @override
  String get secHighlight => 'Surligner';

  @override
  String get secTools => 'Outils';

  @override
  String get secStroke => 'Épaisseur et opacité';

  @override
  String get secRuler => 'Règle et favoris';

  @override
  String get secSelection => 'Sélection';

  @override
  String get secBackground => 'Fond';

  @override
  String get secPattern => 'Motif';

  @override
  String get verseSizePlace => 'Taille et place';

  @override
  String get verseTextSize => 'Taille du texte';

  @override
  String get verseWidthFull => 'Pleine';

  @override
  String get verseFloat => 'Placer librement sur la page';

  @override
  String get verseInline => 'Remettre dans le texte';

  @override
  String get verseItemEdit => 'Modifier le verset';

  @override
  String get verseText => 'Texte du verset';

  @override
  String get verseRefUnknown => 'Référence non reconnue';

  @override
  String get recentVerses => 'Récents';

  @override
  String get imgLayout => 'Mise en page';

  @override
  String get imgInline => 'Dans le texte';

  @override
  String get imgLeft => 'À gauche';

  @override
  String get imgRight => 'À droite';

  @override
  String get imgBehind => 'Derrière le texte';

  @override
  String get imgFront => 'Devant le texte';

  @override
  String get emojis => 'Émojis';
}
