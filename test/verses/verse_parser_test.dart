import 'package:flutter_test/flutter_test.dart';
import 'package:soon_deeper/verses/bible_books.dart';
import 'package:soon_deeper/verses/book_names_en.dart';
import 'package:soon_deeper/verses/book_names_fr.dart';
import 'package:soon_deeper/verses/verse_parser.dart';
import 'package:soon_deeper/verses/verse_ref.dart';

VerseRef r(String b, int c, [int? s, int? e]) => VerseRef(b, c, s, e);
List<VerseRef> refs(String t) => findVerseRefs(t).map((m) => m.ref).toList();

void main() {
  test('formes de base FR', () {
    expect(refs('Lire Jean 3:16 ce soir'), [r('JHN', 3, 16)]);
    expect(refs('Jn 3.16-18'), [r('JHN', 3, 16, 18)]);
    expect(refs('1 Co 13'), [r('1CO', 13)]);
    expect(refs('Ps 23'), [r('PSA', 23)]);
    expect(refs('Romains 8:28-39'), [r('ROM', 8, 28, 39)]);
    expect(refs('Philippiens 4:7'), [r('PHP', 4, 7)]);
  });
  test('anglais et français donnent le même passage', () {
    expect(refs('John 3:16'), refs('Jean 3:16'));
  });
  test('accents et casse ignorés', () {
    expect(refs('Esaie 26:3'), [r('ISA', 26, 3)]);
    expect(refs('ésaïe 26:3'), [r('ISA', 26, 3)]);
    expect(refs('JEAN 3:16'), [r('JHN', 3, 16)]);
  });
  test('livres numérotés non confondus', () {
    expect(refs('1 Jean 4:8'), [r('1JN', 4, 8)]);
    expect(refs('I Jean 4:8'), [r('1JN', 4, 8)]);
    expect(refs('1re Pierre 5:7'), [r('1PE', 5, 7)]);
    expect(refs('2Co 5:17'), [r('2CO', 5, 17)]);
  });
  test('Philippiens et Philémon distingués', () {
    expect(refs('Ph 4:7'), [r('PHP', 4, 7)]);
    expect(refs('Phm 1:6'), [r('PHM', 1, 6)]);
  });
  test('faux positifs rejetés', () {
    expect(refs('rendez-vous à 10:30'), isEmpty);
    expect(refs('Jean 30:1'), isEmpty); // Jean a 21 chapitres
    expect(refs('Jeanne 3:16'), isEmpty);
    expect(refs('Marc a dit que'), isEmpty);
    expect(refs('Jean 0:1'), isEmpty);
    expect(refs('il est 3 fois venu'), isEmpty); // « est » n'est Esther qu'avec un verset
    expect(refs('Jean 3:18-16'), isEmpty);
    expect(refs('Il est 10:30, on prie'), isEmpty);
    expect(refs('il est 3,5 fois plus grand'), isEmpty);
    expect(refs('The service is 10:30'), isEmpty);
  });
  test('alias courts ambigus acceptés avec majuscule et verset', () {
    expect(refs('Est 4:14'), [r('EST', 4, 14)]);
    expect(refs('Es 26:3'), [r('ISA', 26, 3)]);
  });
  test('plusieurs références et positions', () {
    final m = findVerseRefs('Voir Jean 3:16 et Rm 8:1.');
    expect(m.map((x) => x.ref), [r('JHN', 3, 16), r('ROM', 8, 1)]);
    expect('Voir Jean 3:16 et Rm 8:1.'.substring(m[0].start, m[0].end), 'Jean 3:16');
  });
  test('formatage', () {
    expect(formatVerseRef(r('JHN', 3, 16, 18), 'fr'), 'Jean 3:16-18');
    expect(formatVerseRef(r('PSA', 23), 'en'), 'Psalms 23');
  });
  test('66 livres, chaque livre nommé en FR et EN', () {
    expect(bibleBooks, hasLength(66));
    for (final b in bibleBooks) {
      expect(bookNamesFr[b.osis], isNotNull, reason: b.osis);
      expect(bookNamesEn[b.osis], isNotNull, reason: b.osis);
      expect(bookByOsis(b.osis), same(b));
    }
  });
}
