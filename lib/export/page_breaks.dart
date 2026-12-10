import 'dart:math' as math;

/// Start of each page (first is 0) for content [total] high. A page ends at the
/// lowest block bottom in its last two thirds, so no text line is cut in half;
/// failing that, at the last block bottom on the page when the next block then
/// fits on one page; a block taller than a page is cut at the page edge.
List<double> pageBreaks({required List<double> blockBottoms, required double pageHeight, required double total}) {
  final starts = <double>[0];
  var start = 0.0;
  while (total - start > pageHeight) {
    final limit = start + pageHeight;
    final fits = blockBottoms.where((b) => b > start + pageHeight / 3 && b <= limit);
    if (fits.isNotEmpty) {
      start = fits.reduce(math.max);
    } else {
      final before = blockBottoms.where((b) => b > start && b <= limit);
      final after = blockBottoms.where((b) => b > limit);
      final last = before.isEmpty ? null : before.reduce(math.max);
      final next = after.isEmpty ? total : after.reduce(math.min);
      start = last != null && next - last <= pageHeight ? last : limit;
    }
    starts.add(start);
  }
  return starts;
}
