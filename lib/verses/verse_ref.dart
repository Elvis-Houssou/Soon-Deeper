class VerseRef {
  const VerseRef(this.book, this.chapter, [this.verseStart, this.verseEnd]);

  /// OSIS-style book id, e.g. `JHN`.
  final String book;
  final int chapter;
  final int? verseStart;
  final int? verseEnd;

  @override
  bool operator ==(Object other) =>
      other is VerseRef &&
      other.book == book &&
      other.chapter == chapter &&
      other.verseStart == verseStart &&
      other.verseEnd == verseEnd;

  @override
  int get hashCode => Object.hash(book, chapter, verseStart, verseEnd);

  @override
  String toString() => 'VerseRef($book $chapter:$verseStart-$verseEnd)';
}

class VerseMatch {
  const VerseMatch(this.ref, this.start, this.end);
  final VerseRef ref;

  /// Offsets in the original text (end exclusive).
  final int start;
  final int end;
}
