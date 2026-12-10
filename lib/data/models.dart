import 'dart:ui' show Color;

import '../app/settings.dart';
import '../verses/verse_ref.dart';

class NoteSummary {
  const NoteSummary({
    required this.id,
    required this.title,
    required this.excerpt,
    required this.updatedAt,
    this.verses = const [],
    this.categoryName,
    this.themeNames = const [],
    this.bookmarked = false,
    this.paper = Paper.grid,
    this.paperColor,
    this.sticker,
  });

  final String id;

  /// First sticker id or emoji placed on the page, shown on the card.
  final String? sticker;

  /// Background, shown as the card's tone in the library.
  final Paper paper;
  final Color? paperColor;

  /// Stored title, else the first non-empty line; '' means "Untitled".
  final String title;
  final String excerpt;
  final DateTime updatedAt;
  final List<VerseRef> verses;
  final String? categoryName;
  final List<String> themeNames;
  final bool bookmarked;
}

class NoteDetail {
  const NoteDetail({
    required this.id,
    required this.title,
    required this.plainText,
    this.documentJson,
    this.inkJson,
    required this.paper,
    this.trashed = false,
    this.paperColor,
    this.paperPhoto,
    this.categoryId,
    this.eventLabel,
    this.themeIds = const [],
    this.speakerIds = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String plainText;
  final String? documentJson;
  final String? inkJson;
  final Paper paper;

  /// In the trash (links to it show "note not found").
  final bool trashed;

  /// Set when [paper] is [Paper.color].
  final Color? paperColor;

  /// Image store file name, set when [paper] is [Paper.photo].
  final String? paperPhoto;
  final String? categoryId;
  final String? eventLabel;
  final List<String> themeIds;
  final List<String> speakerIds;
  final DateTime createdAt;
  final DateTime updatedAt;
}

/// Library filter; category and theme filters include their descendants.
class NoteFilter {
  const NoteFilter({
    this.categoryId,
    this.themeId,
    this.speakerId,
    this.verseBook,
    this.verseChapter,
    this.bookmarkedOnly = false,
  });

  final String? categoryId;
  final String? themeId;
  final String? speakerId;
  final String? verseBook;
  final int? verseChapter;
  final bool bookmarkedOnly;

  bool get isEmpty =>
      categoryId == null && themeId == null && speakerId == null && verseBook == null && !bookmarkedOnly;
}
