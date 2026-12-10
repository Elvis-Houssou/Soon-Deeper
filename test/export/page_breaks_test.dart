import 'package:flutter_test/flutter_test.dart';
import 'package:soon_deeper/export/page_breaks.dart';

void main() {
  test('coupe entre les blocs', () {
    expect(pageBreaks(blockBottoms: [100, 250, 420, 600, 790], pageHeight: 500, total: 790), [0, 420]);
  });

  test("bloc plus haut qu'une page", () {
    expect(pageBreaks(blockBottoms: [1400], pageHeight: 500, total: 1400), [0, 500, 1000]);
  });

  test('note courte', () {
    expect(pageBreaks(blockBottoms: [120, 300], pageHeight: 500, total: 300), [0]);
  });

  test('aucun bloc trop tôt', () {
    expect(pageBreaks(blockBottoms: [50, 900], pageHeight: 500, total: 900), [0, 500]);
  });
}
