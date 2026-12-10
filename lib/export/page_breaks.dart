import 'dart:math' as math;

/// Start of each page (first is 0) for content [total] high. A page ends at the
/// lowest block bottom in its last two thirds, so no text line is cut in half;
/// a block taller than that is cut at the page edge.
List<double> pageBreaks({required List<double> blockBottoms, required double pageHeight, required double total}) {
  final starts = <double>[0];
  var start = 0.0;
  while (total - start > pageHeight) {
    final limit = start + pageHeight;
    final fits = blockBottoms.where((b) => b > start + pageHeight / 3 && b <= limit);
    start = fits.isEmpty ? limit : fits.reduce(math.max);
    starts.add(start);
  }
  return starts;
}
