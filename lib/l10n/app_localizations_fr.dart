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
}
