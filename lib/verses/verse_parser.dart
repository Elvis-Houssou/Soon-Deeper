import 'bible_books.dart';
import 'book_names_en.dart';
import 'book_names_fr.dart';
import 'verse_ref.dart';

/// Short aliases that are also everyday words: only accepted with a verse
/// ("Es 26:3" yes, "il est 3 fois" no).
const _needsVerse = {
  'es', 'is', 'est', 'ex', 'os', 'am', 'ab', 'mi', 'na', 'ha', 'so', 'ag', 'za', //
  'ga', 'ep', 'he', 'ap', 'ac', 'ne', 'col', 'job', 'jon', 'dan', 'act', 'ph', 'song',
};

const _accents = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'å': 'a', 'ç': 'c', //
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i',
  'ñ': 'n', 'ò': 'o', 'ó': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o', 'ù': 'u', 'ú': 'u',
  'û': 'u', 'ü': 'u', 'ý': 'y', 'ÿ': 'y',
};

/// Lowercases and strips accents one UTF-16 unit at a time, so offsets in the
/// result are offsets in [text].
String normalizeForMatch(String text) {
  final b = StringBuffer();
  for (final unit in text.codeUnits) {
    final ch = String.fromCharCode(unit);
    final lower = ch.toLowerCase();
    b.write(lower.length == 1 ? (_accents[lower] ?? lower) : ch);
  }
  return b.toString();
}

const _ordinals = {
  '1': ['1 ', '1', 'i ', '1er ', '1re ', '1ere '],
  '2': ['2 ', '2', 'ii ', '2e ', '2eme '],
  '3': ['3 ', '3', 'iii ', '3e ', '3eme '],
};

final Map<String, String> _aliasToBook = _buildAliases();

Map<String, String> _buildAliases() {
  final map = <String, String>{};
  for (final names in [bookNamesFr, bookNamesEn]) {
    names.forEach((osis, list) {
      for (final name in list) {
        final n = normalizeForMatch(name);
        final m = RegExp(r'^([123]) (.+)$').firstMatch(n);
        final variants = m == null ? [n] : _ordinals[m[1]]!.map((p) => '$p${m[2]}');
        for (final v in variants) {
          assert(map[v] == null || map[v] == osis, 'alias "$v" is ambiguous');
          map[v] = osis;
        }
      }
    });
  }
  return map;
}

final RegExp _pattern = () {
  final aliases = _aliasToBook.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
  final alt = aliases.map((a) => RegExp.escape(a).replaceAll(' ', r'\s+')).join('|');
  return RegExp(
    r'(?<![\p{L}\d])('
    '$alt'
    r')\.?\s*(\d{1,3})'
    r'(?:\s*[:.,]\s*(\d{1,3})(?:\s*[-–]\s*(\d{1,3}))?)?(?![\p{L}\d])',
    unicode: true,
  );
}();

/// Finds Bible references written in French or English.
List<VerseMatch> findVerseRefs(String text) {
  final out = <VerseMatch>[];
  for (final m in _pattern.allMatches(normalizeForMatch(text))) {
    final alias = m[1]!.replaceAll(RegExp(r'\s+'), ' ');
    final book = bookByOsis(_aliasToBook[alias]!)!;
    final chapter = int.parse(m[2]!);
    final start = m[3] == null ? null : int.parse(m[3]!);
    final end = m[4] == null ? null : int.parse(m[4]!);
    if (chapter < 1 || chapter > book.chapters) continue;
    // Everyday-word aliases ("est", "is") need a verse and a capital: "Est 4:14", not "il est 10:30".
    if (_needsVerse.contains(alias) && (start == null || text[m.start] == text[m.start].toLowerCase())) continue;
    if (start == 0 || (end != null && end < start!)) continue;
    out.add(VerseMatch(VerseRef(book.osis, chapter, start, end), m.start, m.end));
  }
  return out;
}

/// "Jean 3:16-18", "Psalms 23". Unknown languages fall back to English.
String formatVerseRef(VerseRef ref, String languageCode) {
  final names = languageCode == 'fr' ? bookNamesFr : bookNamesEn;
  final b = StringBuffer('${names[ref.book]![0]} ${ref.chapter}');
  if (ref.verseStart != null) b.write(':${ref.verseStart}');
  if (ref.verseEnd != null) b.write('-${ref.verseEnd}');
  return b.toString();
}
