import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Soon Deeper'**
  String get appName;

  /// No description provided for @libraryTitle.
  ///
  /// In en, this message translates to:
  /// **'My notes'**
  String get libraryTitle;

  /// No description provided for @untitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get untitled;

  /// No description provided for @allNotes.
  ///
  /// In en, this message translates to:
  /// **'All notes'**
  String get allNotes;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @themes.
  ///
  /// In en, this message translates to:
  /// **'Themes'**
  String get themes;

  /// No description provided for @speakers.
  ///
  /// In en, this message translates to:
  /// **'Speakers'**
  String get speakers;

  /// No description provided for @verses.
  ///
  /// In en, this message translates to:
  /// **'Verses'**
  String get verses;

  /// No description provided for @bookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarks;

  /// No description provided for @trash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get trash;

  /// No description provided for @emptyLibrary.
  ///
  /// In en, this message translates to:
  /// **'No notes yet. Tap + to start.'**
  String get emptyLibrary;

  /// No description provided for @noNotesHere.
  ///
  /// In en, this message translates to:
  /// **'No notes here.'**
  String get noNotesHere;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @newNote.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get newNote;

  /// No description provided for @noteTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get noteTitleHint;

  /// No description provided for @noteBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Write your meditation…'**
  String get noteBodyHint;

  /// No description provided for @info.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get info;

  /// No description provided for @moveToTrash.
  ///
  /// In en, this message translates to:
  /// **'Move to trash'**
  String get moveToTrash;

  /// No description provided for @bookmark.
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get bookmark;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @noCategory.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get noCategory;

  /// No description provided for @event.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get event;

  /// No description provided for @eventHint.
  ///
  /// In en, this message translates to:
  /// **'Conference, Sunday service…'**
  String get eventHint;

  /// No description provided for @paper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get paper;

  /// No description provided for @paperGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get paperGrid;

  /// No description provided for @paperBlank.
  ///
  /// In en, this message translates to:
  /// **'Blank'**
  String get paperBlank;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @newCategory.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get newCategory;

  /// No description provided for @newTheme.
  ///
  /// In en, this message translates to:
  /// **'New theme'**
  String get newTheme;

  /// No description provided for @newSpeaker.
  ///
  /// In en, this message translates to:
  /// **'New speaker'**
  String get newSpeaker;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search notes, verses, speakers…'**
  String get searchHint;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results.'**
  String get noResults;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get themeAuto;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageDevice.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get languageDevice;

  /// No description provided for @defaultPaper.
  ///
  /// In en, this message translates to:
  /// **'Default paper'**
  String get defaultPaper;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @deleteForever.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get deleteForever;

  /// No description provided for @deleteForeverConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this note permanently? This cannot be undone.'**
  String get deleteForeverConfirm;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @trashEmpty.
  ///
  /// In en, this message translates to:
  /// **'The trash is empty.'**
  String get trashEmpty;

  /// No description provided for @trashInfo.
  ///
  /// In en, this message translates to:
  /// **'Notes are deleted permanently after 30 days.'**
  String get trashInfo;

  /// No description provided for @quickTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get quickTitle;

  /// No description provided for @quickSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Subtitle'**
  String get quickSubtitle;

  /// No description provided for @quickVerse.
  ///
  /// In en, this message translates to:
  /// **'Verse'**
  String get quickVerse;

  /// No description provided for @quickRevelation.
  ///
  /// In en, this message translates to:
  /// **'Revelation'**
  String get quickRevelation;

  /// No description provided for @quickQuote.
  ///
  /// In en, this message translates to:
  /// **'Quote'**
  String get quickQuote;

  /// No description provided for @quickPrayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get quickPrayer;

  /// No description provided for @myStyles.
  ///
  /// In en, this message translates to:
  /// **'My styles'**
  String get myStyles;

  /// No description provided for @noCustomStyles.
  ///
  /// In en, this message translates to:
  /// **'No custom style yet'**
  String get noCustomStyles;

  /// No description provided for @font.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get font;

  /// No description provided for @textSizeDown.
  ///
  /// In en, this message translates to:
  /// **'Smaller'**
  String get textSizeDown;

  /// No description provided for @textSizeUp.
  ///
  /// In en, this message translates to:
  /// **'Larger'**
  String get textSizeUp;

  /// No description provided for @bold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get bold;

  /// No description provided for @italic.
  ///
  /// In en, this message translates to:
  /// **'Italic'**
  String get italic;

  /// No description provided for @underline.
  ///
  /// In en, this message translates to:
  /// **'Underline'**
  String get underline;

  /// No description provided for @strikethrough.
  ///
  /// In en, this message translates to:
  /// **'Strikethrough'**
  String get strikethrough;

  /// No description provided for @textColor.
  ///
  /// In en, this message translates to:
  /// **'Text color'**
  String get textColor;

  /// No description provided for @highlighter.
  ///
  /// In en, this message translates to:
  /// **'Highlighter'**
  String get highlighter;

  /// No description provided for @alignment.
  ///
  /// In en, this message translates to:
  /// **'Alignment'**
  String get alignment;

  /// No description provided for @alignLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get alignLeft;

  /// No description provided for @alignCenter.
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get alignCenter;

  /// No description provided for @alignRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get alignRight;

  /// No description provided for @bullets.
  ///
  /// In en, this message translates to:
  /// **'Bulleted list'**
  String get bullets;

  /// No description provided for @numbers.
  ///
  /// In en, this message translates to:
  /// **'Numbered list'**
  String get numbers;

  /// No description provided for @checklist.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get checklist;

  /// No description provided for @frame.
  ///
  /// In en, this message translates to:
  /// **'Frame'**
  String get frame;

  /// No description provided for @effect.
  ///
  /// In en, this message translates to:
  /// **'Effect'**
  String get effect;

  /// No description provided for @effectShadow.
  ///
  /// In en, this message translates to:
  /// **'Shadow'**
  String get effectShadow;

  /// No description provided for @effectGlow.
  ///
  /// In en, this message translates to:
  /// **'Glow'**
  String get effectGlow;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @redo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get redo;

  /// No description provided for @colorNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get colorNone;

  /// No description provided for @colorCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom color'**
  String get colorCustom;

  /// No description provided for @verseDetected.
  ///
  /// In en, this message translates to:
  /// **'Detected automatically · {ref}'**
  String verseDetected(String ref);

  /// No description provided for @verseStyle.
  ///
  /// In en, this message translates to:
  /// **'Verse style'**
  String get verseStyle;

  /// No description provided for @applyToAllVerses.
  ///
  /// In en, this message translates to:
  /// **'Apply to all verses'**
  String get applyToAllVerses;

  /// No description provided for @useAsDefault.
  ///
  /// In en, this message translates to:
  /// **'Use as default'**
  String get useAsDefault;

  /// No description provided for @saveAsStyle.
  ///
  /// In en, this message translates to:
  /// **'Save as a style'**
  String get saveAsStyle;

  /// No description provided for @seeNotesWith.
  ///
  /// In en, this message translates to:
  /// **'See notes with {passage}'**
  String seeNotesWith(String passage);

  /// No description provided for @removeVerseStyle.
  ///
  /// In en, this message translates to:
  /// **'Remove verse style'**
  String get removeVerseStyle;

  /// No description provided for @myVerseStyles.
  ///
  /// In en, this message translates to:
  /// **'My verse styles'**
  String get myVerseStyles;

  /// No description provided for @newStyle.
  ///
  /// In en, this message translates to:
  /// **'New style'**
  String get newStyle;

  /// No description provided for @styleCreator.
  ///
  /// In en, this message translates to:
  /// **'Create my style'**
  String get styleCreator;

  /// No description provided for @startFrom.
  ///
  /// In en, this message translates to:
  /// **'Starting point'**
  String get startFrom;

  /// No description provided for @baseHighlight.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get baseHighlight;

  /// No description provided for @baseCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get baseCard;

  /// No description provided for @baseBubble.
  ///
  /// In en, this message translates to:
  /// **'Bubble'**
  String get baseBubble;

  /// No description provided for @baseFrame.
  ///
  /// In en, this message translates to:
  /// **'Frame'**
  String get baseFrame;

  /// No description provided for @basePlain.
  ///
  /// In en, this message translates to:
  /// **'Plain'**
  String get basePlain;

  /// No description provided for @verseFont.
  ///
  /// In en, this message translates to:
  /// **'Verse font'**
  String get verseFont;

  /// No description provided for @sizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Size: {size} px'**
  String sizeLabel(int size);

  /// No description provided for @mainColor.
  ///
  /// In en, this message translates to:
  /// **'Main color'**
  String get mainColor;

  /// No description provided for @reference.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get reference;

  /// No description provided for @refTop.
  ///
  /// In en, this message translates to:
  /// **'Above'**
  String get refTop;

  /// No description provided for @refBottom.
  ///
  /// In en, this message translates to:
  /// **'Below'**
  String get refBottom;

  /// No description provided for @refBadge.
  ///
  /// In en, this message translates to:
  /// **'Badge'**
  String get refBadge;

  /// No description provided for @iconLabel.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get iconLabel;

  /// No description provided for @effects.
  ///
  /// In en, this message translates to:
  /// **'Effects'**
  String get effects;

  /// No description provided for @fxTilt.
  ///
  /// In en, this message translates to:
  /// **'Tilted'**
  String get fxTilt;

  /// No description provided for @styleName.
  ///
  /// In en, this message translates to:
  /// **'Style name'**
  String get styleName;

  /// No description provided for @defaultStyleName.
  ///
  /// In en, this message translates to:
  /// **'My style'**
  String get defaultStyleName;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @defaultVerseStyle.
  ///
  /// In en, this message translates to:
  /// **'Default verse style'**
  String get defaultVerseStyle;

  /// No description provided for @deleteStyleConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete the style “{name}”? Verses using it will take the default style.'**
  String deleteStyleConfirm(String name);

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @sampleVerse.
  ///
  /// In en, this message translates to:
  /// **'And the peace of God, which passeth all understanding, shall keep your hearts and minds through Christ Jesus.'**
  String get sampleVerse;

  /// No description provided for @modeText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get modeText;

  /// No description provided for @modeStylus.
  ///
  /// In en, this message translates to:
  /// **'Stylus'**
  String get modeStylus;

  /// No description provided for @toolFountain.
  ///
  /// In en, this message translates to:
  /// **'Fountain pen'**
  String get toolFountain;

  /// No description provided for @toolPen.
  ///
  /// In en, this message translates to:
  /// **'Pen'**
  String get toolPen;

  /// No description provided for @toolPencil.
  ///
  /// In en, this message translates to:
  /// **'Pencil'**
  String get toolPencil;

  /// No description provided for @toolBrush.
  ///
  /// In en, this message translates to:
  /// **'Brush'**
  String get toolBrush;

  /// No description provided for @toolHighlighter.
  ///
  /// In en, this message translates to:
  /// **'Highlighter'**
  String get toolHighlighter;

  /// No description provided for @toolEraser.
  ///
  /// In en, this message translates to:
  /// **'Eraser'**
  String get toolEraser;

  /// No description provided for @toolLasso.
  ///
  /// In en, this message translates to:
  /// **'Lasso'**
  String get toolLasso;

  /// No description provided for @toolShape.
  ///
  /// In en, this message translates to:
  /// **'Shapes'**
  String get toolShape;

  /// No description provided for @toolRuler.
  ///
  /// In en, this message translates to:
  /// **'Ruler'**
  String get toolRuler;

  /// No description provided for @inkWidth.
  ///
  /// In en, this message translates to:
  /// **'Thickness'**
  String get inkWidth;

  /// No description provided for @inkOpacity.
  ///
  /// In en, this message translates to:
  /// **'Opacity'**
  String get inkOpacity;

  /// No description provided for @pinTool.
  ///
  /// In en, this message translates to:
  /// **'Pin tool'**
  String get pinTool;

  /// No description provided for @unpinTool.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get unpinTool;

  /// No description provided for @deleteSelection.
  ///
  /// In en, this message translates to:
  /// **'Delete selection'**
  String get deleteSelection;

  /// No description provided for @inkNewerVersion.
  ///
  /// In en, this message translates to:
  /// **'Drawing made with a newer version of the app'**
  String get inkNewerVersion;

  /// No description provided for @noteNotFound.
  ///
  /// In en, this message translates to:
  /// **'Note not found'**
  String get noteNotFound;

  /// No description provided for @modeInsert.
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get modeInsert;

  /// No description provided for @modePage.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get modePage;

  /// No description provided for @insertPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get insertPhoto;

  /// No description provided for @insertSticker.
  ///
  /// In en, this message translates to:
  /// **'Sticker'**
  String get insertSticker;

  /// No description provided for @insertBox.
  ///
  /// In en, this message translates to:
  /// **'Box'**
  String get insertBox;

  /// No description provided for @insertSeparator.
  ///
  /// In en, this message translates to:
  /// **'Separator'**
  String get insertSeparator;

  /// No description provided for @insertVerse.
  ///
  /// In en, this message translates to:
  /// **'Verse'**
  String get insertVerse;

  /// No description provided for @insertSpeaker.
  ///
  /// In en, this message translates to:
  /// **'Speaker'**
  String get insertSpeaker;

  /// No description provided for @insertLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get insertLink;

  /// No description provided for @verseReference.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get verseReference;

  /// No description provided for @photoGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get photoGallery;

  /// No description provided for @photoCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get photoCamera;

  /// No description provided for @imageMissing.
  ///
  /// In en, this message translates to:
  /// **'Image not found'**
  String get imageMissing;

  /// No description provided for @itemDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete item'**
  String get itemDelete;

  /// No description provided for @itemCrop.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get itemCrop;

  /// No description provided for @cropReset.
  ///
  /// In en, this message translates to:
  /// **'Whole image'**
  String get cropReset;

  /// No description provided for @filterNone.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get filterNone;

  /// No description provided for @filterWarm.
  ///
  /// In en, this message translates to:
  /// **'Warm'**
  String get filterWarm;

  /// No description provided for @filterCool.
  ///
  /// In en, this message translates to:
  /// **'Cool'**
  String get filterCool;

  /// No description provided for @filterMono.
  ///
  /// In en, this message translates to:
  /// **'Black & white'**
  String get filterMono;

  /// No description provided for @filterSepia.
  ///
  /// In en, this message translates to:
  /// **'Sepia'**
  String get filterSepia;

  /// No description provided for @filterFade.
  ///
  /// In en, this message translates to:
  /// **'Faded'**
  String get filterFade;

  /// No description provided for @paperLined.
  ///
  /// In en, this message translates to:
  /// **'Lined'**
  String get paperLined;

  /// No description provided for @paperDotted.
  ///
  /// In en, this message translates to:
  /// **'Dotted'**
  String get paperDotted;

  /// No description provided for @paperParchment.
  ///
  /// In en, this message translates to:
  /// **'Parchment'**
  String get paperParchment;

  /// No description provided for @paperAbyss.
  ///
  /// In en, this message translates to:
  /// **'Abyss'**
  String get paperAbyss;

  /// No description provided for @paperDawn.
  ///
  /// In en, this message translates to:
  /// **'Dawn'**
  String get paperDawn;

  /// No description provided for @paperPhoto.
  ///
  /// In en, this message translates to:
  /// **'My photo'**
  String get paperPhoto;

  /// No description provided for @paperColor.
  ///
  /// In en, this message translates to:
  /// **'Solid color'**
  String get paperColor;

  /// No description provided for @backupSection.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backupSection;

  /// No description provided for @backupCreate.
  ///
  /// In en, this message translates to:
  /// **'Create a backup'**
  String get backupCreate;

  /// No description provided for @backupRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore a backup'**
  String get backupRestore;

  /// No description provided for @backupFileStem.
  ///
  /// In en, this message translates to:
  /// **'backup'**
  String get backupFileStem;

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get backupSaved;

  /// No description provided for @backupRestoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'The notes in the backup will be added. No note on this device will be deleted.'**
  String get backupRestoreConfirm;

  /// No description provided for @backupRestoreAction.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get backupRestoreAction;

  /// No description provided for @backupRestored.
  ///
  /// In en, this message translates to:
  /// **'Restore complete: {added} added, {updated} updated'**
  String backupRestored(int added, int updated);

  /// No description provided for @backupNewer.
  ///
  /// In en, this message translates to:
  /// **'This backup comes from a newer version of Soon Deeper. Please update the app.'**
  String get backupNewer;

  /// No description provided for @backupNotABackup.
  ///
  /// In en, this message translates to:
  /// **'This file is not a Soon Deeper backup.'**
  String get backupNotABackup;

  /// No description provided for @backupWriteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not write to the device (storage full?). Your notes were not changed.'**
  String get backupWriteFailed;

  /// No description provided for @unfinishedSave.
  ///
  /// In en, this message translates to:
  /// **'Saving “{name}” did not finish. Please do it again.'**
  String unfinishedSave(String name);

  /// No description provided for @backupDamaged.
  ///
  /// In en, this message translates to:
  /// **'This backup is damaged. Nothing was changed.'**
  String get backupDamaged;

  /// No description provided for @exportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export to PDF'**
  String get exportPdf;

  /// No description provided for @exportNotebook.
  ///
  /// In en, this message translates to:
  /// **'Export this notebook to PDF'**
  String get exportNotebook;

  /// No description provided for @exportStart.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportStart;

  /// No description provided for @exportPaperLetter.
  ///
  /// In en, this message translates to:
  /// **'Letter'**
  String get exportPaperLetter;

  /// No description provided for @exportProgress.
  ///
  /// In en, this message translates to:
  /// **'Note {index} of {count}'**
  String exportProgress(int index, int count);

  /// No description provided for @exportImagesHint.
  ///
  /// In en, this message translates to:
  /// **'Pages are saved as images.'**
  String get exportImagesHint;

  /// No description provided for @exportSaved.
  ///
  /// In en, this message translates to:
  /// **'PDF saved'**
  String get exportSaved;

  /// No description provided for @welcomeTitle1.
  ///
  /// In en, this message translates to:
  /// **'Write freely'**
  String get welcomeTitle1;

  /// No description provided for @welcomeBody1.
  ///
  /// In en, this message translates to:
  /// **'Text, pen, photos and stickers on the same page.'**
  String get welcomeBody1;

  /// No description provided for @welcomeTitle2.
  ///
  /// In en, this message translates to:
  /// **'Verses recognized'**
  String get welcomeTitle2;

  /// No description provided for @welcomeBody2.
  ///
  /// In en, this message translates to:
  /// **'Type “John 3:16” and the verse styles itself.'**
  String get welcomeBody2;

  /// No description provided for @welcomeTitle3.
  ///
  /// In en, this message translates to:
  /// **'Find everything'**
  String get welcomeTitle3;

  /// No description provided for @welcomeBody3.
  ///
  /// In en, this message translates to:
  /// **'Categories, themes, speakers, verses and bookmarks.'**
  String get welcomeBody3;

  /// No description provided for @welcomeTitle4.
  ///
  /// In en, this message translates to:
  /// **'Your preferences'**
  String get welcomeTitle4;

  /// No description provided for @welcomeNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get welcomeNext;

  /// No description provided for @welcomeSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get welcomeSkip;

  /// No description provided for @welcomeStart.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get welcomeStart;

  /// No description provided for @allChip.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allChip;

  /// No description provided for @browse.
  ///
  /// In en, this message translates to:
  /// **'Browse'**
  String get browse;

  /// No description provided for @allOf.
  ///
  /// In en, this message translates to:
  /// **'All {name}'**
  String allOf(String name);

  /// No description provided for @secStyles.
  ///
  /// In en, this message translates to:
  /// **'Styles'**
  String get secStyles;

  /// No description provided for @secFormat.
  ///
  /// In en, this message translates to:
  /// **'Formatting'**
  String get secFormat;

  /// No description provided for @secColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get secColor;

  /// No description provided for @secHighlight.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get secHighlight;

  /// No description provided for @secTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get secTools;

  /// No description provided for @secStroke.
  ///
  /// In en, this message translates to:
  /// **'Width and opacity'**
  String get secStroke;

  /// No description provided for @secRuler.
  ///
  /// In en, this message translates to:
  /// **'Ruler and favorites'**
  String get secRuler;

  /// No description provided for @secSelection.
  ///
  /// In en, this message translates to:
  /// **'Selection'**
  String get secSelection;

  /// No description provided for @secBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get secBackground;

  /// No description provided for @secPattern.
  ///
  /// In en, this message translates to:
  /// **'Pattern'**
  String get secPattern;

  /// No description provided for @verseSizePlace.
  ///
  /// In en, this message translates to:
  /// **'Size and place'**
  String get verseSizePlace;

  /// No description provided for @verseTextSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get verseTextSize;

  /// No description provided for @verseWidthFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get verseWidthFull;

  /// No description provided for @verseFloat.
  ///
  /// In en, this message translates to:
  /// **'Place freely on the page'**
  String get verseFloat;

  /// No description provided for @verseInline.
  ///
  /// In en, this message translates to:
  /// **'Put back in the text'**
  String get verseInline;

  /// No description provided for @verseItemEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit the verse'**
  String get verseItemEdit;

  /// No description provided for @verseText.
  ///
  /// In en, this message translates to:
  /// **'Verse text'**
  String get verseText;

  /// No description provided for @verseRefUnknown.
  ///
  /// In en, this message translates to:
  /// **'Reference not recognized'**
  String get verseRefUnknown;

  /// No description provided for @recentVerses.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get recentVerses;

  /// No description provided for @imgLayout.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get imgLayout;

  /// No description provided for @imgInline.
  ///
  /// In en, this message translates to:
  /// **'In the text'**
  String get imgInline;

  /// No description provided for @imgLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get imgLeft;

  /// No description provided for @imgRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get imgRight;

  /// No description provided for @imgBehind.
  ///
  /// In en, this message translates to:
  /// **'Behind the text'**
  String get imgBehind;

  /// No description provided for @imgFront.
  ///
  /// In en, this message translates to:
  /// **'In front of the text'**
  String get imgFront;

  /// No description provided for @emojis.
  ///
  /// In en, this message translates to:
  /// **'Emojis'**
  String get emojis;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
