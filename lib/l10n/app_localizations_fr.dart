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
  String get paperGrid => 'Quadrillé';

  @override
  String get paperBlank => 'Blanc';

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
}
