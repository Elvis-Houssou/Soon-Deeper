// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Soon Deeper';

  @override
  String get libraryTitle => 'My notes';

  @override
  String get untitled => 'Untitled';

  @override
  String get allNotes => 'All notes';

  @override
  String get categories => 'Categories';

  @override
  String get themes => 'Themes';

  @override
  String get speakers => 'Speakers';

  @override
  String get verses => 'Verses';

  @override
  String get bookmarks => 'Bookmarks';

  @override
  String get trash => 'Trash';

  @override
  String get emptyLibrary => 'No notes yet. Tap + to start.';

  @override
  String get noNotesHere => 'No notes here.';

  @override
  String get search => 'Search';

  @override
  String get settings => 'Settings';

  @override
  String get newNote => 'New note';

  @override
  String get noteTitleHint => 'Title';

  @override
  String get noteBodyHint => 'Write your meditation…';

  @override
  String get info => 'Info';

  @override
  String get moveToTrash => 'Move to trash';

  @override
  String get bookmark => 'Bookmark';

  @override
  String get category => 'Category';

  @override
  String get noCategory => 'None';

  @override
  String get event => 'Event';

  @override
  String get eventHint => 'Conference, Sunday service…';

  @override
  String get paper => 'Paper';

  @override
  String get paperGrid => 'Grid';

  @override
  String get paperBlank => 'Blank';

  @override
  String get add => 'Add';

  @override
  String get newCategory => 'New category';

  @override
  String get newTheme => 'New theme';

  @override
  String get newSpeaker => 'New speaker';

  @override
  String get name => 'Name';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get searchHint => 'Search notes, verses, speakers…';

  @override
  String get noResults => 'No results.';

  @override
  String get theme => 'Theme';

  @override
  String get themeAuto => 'Automatic';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get language => 'Language';

  @override
  String get languageDevice => 'Device';

  @override
  String get defaultPaper => 'Default paper';

  @override
  String get restore => 'Restore';

  @override
  String get deleteForever => 'Delete permanently';

  @override
  String get deleteForeverConfirm =>
      'Delete this note permanently? This cannot be undone.';

  @override
  String get delete => 'Delete';

  @override
  String get trashEmpty => 'The trash is empty.';

  @override
  String get trashInfo => 'Notes are deleted permanently after 30 days.';

  @override
  String get quickTitle => 'Title';

  @override
  String get quickSubtitle => 'Subtitle';

  @override
  String get quickVerse => 'Verse';

  @override
  String get quickRevelation => 'Revelation';

  @override
  String get quickQuote => 'Quote';

  @override
  String get quickPrayer => 'Prayer';

  @override
  String get myStyles => 'My styles';

  @override
  String get noCustomStyles => 'No custom style yet';

  @override
  String get font => 'Font';

  @override
  String get textSizeDown => 'Smaller';

  @override
  String get textSizeUp => 'Larger';

  @override
  String get bold => 'Bold';

  @override
  String get italic => 'Italic';

  @override
  String get underline => 'Underline';

  @override
  String get strikethrough => 'Strikethrough';

  @override
  String get textColor => 'Text color';

  @override
  String get highlighter => 'Highlighter';

  @override
  String get alignment => 'Alignment';

  @override
  String get alignLeft => 'Left';

  @override
  String get alignCenter => 'Center';

  @override
  String get alignRight => 'Right';

  @override
  String get bullets => 'Bulleted list';

  @override
  String get numbers => 'Numbered list';

  @override
  String get checklist => 'Checklist';

  @override
  String get frame => 'Frame';

  @override
  String get effect => 'Effect';

  @override
  String get effectShadow => 'Shadow';

  @override
  String get effectGlow => 'Glow';

  @override
  String get undo => 'Undo';

  @override
  String get redo => 'Redo';

  @override
  String get colorNone => 'None';

  @override
  String get colorCustom => 'Custom color';

  @override
  String verseDetected(String ref) {
    return 'Detected automatically · $ref';
  }

  @override
  String get verseStyle => 'Verse style';

  @override
  String get applyToAllVerses => 'Apply to all verses';

  @override
  String get useAsDefault => 'Use as default';

  @override
  String get saveAsStyle => 'Save as a style';

  @override
  String seeNotesWith(String passage) {
    return 'See notes with $passage';
  }

  @override
  String get removeVerseStyle => 'Remove verse style';

  @override
  String get myVerseStyles => 'My verse styles';

  @override
  String get newStyle => 'New style';

  @override
  String get styleCreator => 'Create my style';

  @override
  String get startFrom => 'Starting point';

  @override
  String get baseHighlight => 'Highlight';

  @override
  String get baseCard => 'Card';

  @override
  String get baseBubble => 'Bubble';

  @override
  String get baseFrame => 'Frame';

  @override
  String get basePlain => 'Plain';

  @override
  String get verseFont => 'Verse font';

  @override
  String sizeLabel(int size) {
    return 'Size: $size px';
  }

  @override
  String get mainColor => 'Main color';

  @override
  String get reference => 'Reference';

  @override
  String get refTop => 'Above';

  @override
  String get refBottom => 'Below';

  @override
  String get refBadge => 'Badge';

  @override
  String get iconLabel => 'Icon';

  @override
  String get effects => 'Effects';

  @override
  String get fxTilt => 'Tilted';

  @override
  String get styleName => 'Style name';

  @override
  String get defaultStyleName => 'My style';

  @override
  String get save => 'Save';

  @override
  String get defaultVerseStyle => 'Default verse style';

  @override
  String deleteStyleConfirm(String name) {
    return 'Delete the style “$name”? Verses using it will take the default style.';
  }

  @override
  String get edit => 'Edit';

  @override
  String get sampleVerse =>
      'And the peace of God, which passeth all understanding, shall keep your hearts and minds through Christ Jesus.';

  @override
  String get modeText => 'Text';

  @override
  String get modeStylus => 'Stylus';

  @override
  String get toolFountain => 'Fountain pen';

  @override
  String get toolPen => 'Pen';

  @override
  String get toolPencil => 'Pencil';

  @override
  String get toolBrush => 'Brush';

  @override
  String get toolHighlighter => 'Highlighter';

  @override
  String get toolEraser => 'Eraser';

  @override
  String get toolLasso => 'Lasso';

  @override
  String get toolShape => 'Shapes';

  @override
  String get toolRuler => 'Ruler';

  @override
  String get inkWidth => 'Thickness';

  @override
  String get inkOpacity => 'Opacity';

  @override
  String get pinTool => 'Pin tool';

  @override
  String get unpinTool => 'Remove from favorites';

  @override
  String get deleteSelection => 'Delete selection';

  @override
  String get inkNewerVersion => 'Drawing made with a newer version of the app';

  @override
  String get noteNotFound => 'Note not found';

  @override
  String get modeInsert => 'Insert';

  @override
  String get modePage => 'Page';

  @override
  String get insertPhoto => 'Photo';

  @override
  String get insertSticker => 'Sticker';

  @override
  String get insertBox => 'Box';

  @override
  String get insertSeparator => 'Separator';

  @override
  String get insertVerse => 'Verse';

  @override
  String get insertSpeaker => 'Speaker';

  @override
  String get insertLink => 'Link';

  @override
  String get verseReference => 'Reference';

  @override
  String get photoGallery => 'Gallery';

  @override
  String get photoCamera => 'Camera';

  @override
  String get imageMissing => 'Image not found';

  @override
  String get itemDelete => 'Delete item';

  @override
  String get itemCrop => 'Crop';

  @override
  String get cropReset => 'Whole image';

  @override
  String get filterNone => 'Original';

  @override
  String get filterWarm => 'Warm';

  @override
  String get filterCool => 'Cool';

  @override
  String get filterMono => 'Black & white';

  @override
  String get filterSepia => 'Sepia';

  @override
  String get filterFade => 'Faded';

  @override
  String get paperLined => 'Lined';

  @override
  String get paperDotted => 'Dotted';

  @override
  String get paperParchment => 'Parchment';

  @override
  String get paperAbyss => 'Abyss';

  @override
  String get paperDawn => 'Dawn';

  @override
  String get paperPhoto => 'My photo';

  @override
  String get paperColor => 'Solid color';

  @override
  String get backupSection => 'Backup';

  @override
  String get backupCreate => 'Create a backup';

  @override
  String get backupRestore => 'Restore a backup';

  @override
  String get backupFileStem => 'backup';

  @override
  String get backupSaved => 'Backup saved';

  @override
  String get backupRestoreConfirm =>
      'The notes in the backup will be added. No note on this device will be deleted.';

  @override
  String get backupRestoreAction => 'Restore';

  @override
  String backupRestored(int added, int updated) {
    return 'Restore complete: $added added, $updated updated';
  }

  @override
  String get backupNewer =>
      'This backup comes from a newer version of Soon Deeper. Please update the app.';

  @override
  String get backupNotABackup => 'This file is not a Soon Deeper backup.';

  @override
  String get backupWriteFailed =>
      'Could not write to the device (storage full?). Your notes were not changed.';

  @override
  String unfinishedSave(String name) {
    return 'Saving “$name” did not finish. Please do it again.';
  }

  @override
  String get backupDamaged => 'This backup is damaged. Nothing was changed.';

  @override
  String get exportPdf => 'Export to PDF';

  @override
  String get exportNotebook => 'Export this notebook to PDF';

  @override
  String get exportStart => 'Export';

  @override
  String get exportPaperLetter => 'Letter';

  @override
  String exportProgress(int index, int count) {
    return 'Note $index of $count';
  }

  @override
  String get exportImagesHint => 'Pages are saved as images.';

  @override
  String get exportSaved => 'PDF saved';

  @override
  String get welcomeTitle1 => 'Write freely';

  @override
  String get welcomeBody1 => 'Text, pen, photos and stickers on the same page.';

  @override
  String get welcomeTitle2 => 'Verses recognized';

  @override
  String get welcomeBody2 => 'Type “John 3:16” and the verse styles itself.';

  @override
  String get welcomeTitle3 => 'Find everything';

  @override
  String get welcomeBody3 =>
      'Categories, themes, speakers, verses and bookmarks.';

  @override
  String get welcomeTitle4 => 'Your preferences';

  @override
  String get welcomeNext => 'Next';

  @override
  String get welcomeSkip => 'Skip';

  @override
  String get welcomeStart => 'Get started';

  @override
  String get allChip => 'All';

  @override
  String get browse => 'Browse';

  @override
  String allOf(String name) {
    return 'All $name';
  }

  @override
  String get secStyles => 'Styles';

  @override
  String get secFormat => 'Formatting';

  @override
  String get secColor => 'Color';

  @override
  String get secHighlight => 'Highlight';

  @override
  String get secTools => 'Tools';

  @override
  String get secStroke => 'Width and opacity';

  @override
  String get secRuler => 'Ruler and favorites';

  @override
  String get secSelection => 'Selection';

  @override
  String get secBackground => 'Background';

  @override
  String get secPattern => 'Pattern';

  @override
  String get verseSizePlace => 'Size and place';

  @override
  String get verseTextSize => 'Text size';

  @override
  String get verseWidthFull => 'Full';

  @override
  String get verseFloat => 'Place freely on the page';

  @override
  String get verseInline => 'Put back in the text';

  @override
  String get verseItemEdit => 'Edit the verse';

  @override
  String get verseText => 'Verse text';

  @override
  String get verseRefUnknown => 'Reference not recognized';

  @override
  String get recentVerses => 'Recent';

  @override
  String get imgLayout => 'Layout';

  @override
  String get imgInline => 'In the text';

  @override
  String get imgLeft => 'Left';

  @override
  String get imgRight => 'Right';

  @override
  String get imgBehind => 'Behind the text';

  @override
  String get imgFront => 'In front of the text';

  @override
  String get emojis => 'Emojis';
}
