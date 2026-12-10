import 'package:flutter_test/flutter_test.dart';
import 'package:soon_deeper/editor/verse_auto_format.dart';
import 'package:soon_deeper/verses/verse_ref.dart';

void main() {
  test('ligne qui commence par une référence', () {
    final c = verseConversionFor('Philippiens 4:7 : « Et la paix de Dieu… »')!;
    expect(c.match.ref, const VerseRef('PHP', 4, 7));
    expect(c.refText, 'Philippiens 4:7');
    expect(c.verseText, 'Et la paix de Dieu…');
    expect(c.consumesNext, isFalse);
  });

  test('espaces de tête ignorés, tiret retiré', () {
    final c = verseConversionFor('  Ps 23:1 – L’Éternel est mon berger')!;
    expect(c.match.ref, const VerseRef('PSA', 23, 1));
    expect(c.verseText, 'L’Éternel est mon berger');
  });

  test('référence seule : le paragraphe suivant devient le texte', () {
    final c = verseConversionFor('Jean 3:16', nextParagraph: 'Car Dieu a tant aimé le monde')!;
    expect(c.verseText, 'Car Dieu a tant aimé le monde');
    expect(c.consumesNext, isTrue);
  });

  test('référence seule suivie d’une autre référence : rien n’est absorbé', () {
    final c = verseConversionFor('Jean 3:16', nextParagraph: 'Romains 8:28 …')!;
    expect(c.verseText, '');
    expect(c.consumesNext, isFalse);
  });

  test('référence au milieu d’une phrase : pas de conversion', () {
    expect(verseConversionFor('→ Relire Ésaïe 26:3 demain'), isNull);
    expect(verseConversionFor('Comme dit Jean 3:16, Dieu aime'), isNull);
    expect(verseConversionFor(''), isNull);
  });
}
