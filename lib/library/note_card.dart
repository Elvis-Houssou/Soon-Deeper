import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app/settings.dart';
import '../app/theme.dart';
import '../data/models.dart';
import '../insert/sticker_picker.dart';
import '../l10n/app_localizations.dart';
import '../verses/verse_parser.dart';

/// The note's paper as the card's tone; null = the theme's card color.
Color? cardTone(NoteSummary n) => switch (n.paper) {
  Paper.parchment => const Color(0xFFFFF6E5),
  Paper.dawn => const Color(0xFFFFE8DC),
  Paper.abyss => SdColors.abyss,
  Paper.color => n.paperColor,
  _ => null,
};

class NoteCard extends StatefulWidget {
  const NoteCard(this.note, {super.key, this.index = 0});

  final NoteSummary note;

  /// Position in the list: staggers the entrance.
  final int index;

  @override
  State<NoteCard> createState() => _NoteCardState();
}

class _NoteCardState extends State<NoteCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final note = widget.note;
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final appDark = theme.brightness == Brightness.dark;
    final tone = cardTone(note) ?? (appDark ? SdColors.night : SdColors.white);
    final dark = tone.computeLuminance() < .4;
    final ink = dark ? const Color(0xFFE8EEF2) : SdColors.abyss;
    Widget tag(String text, Color bg, Color fg) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(SdRadius.chip)),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
    final soft = dark ? Colors.white.withValues(alpha: .14) : SdColors.abyss.withValues(alpha: .07);

    final card = AnimatedScale(
      scale: _down ? .96 : 1,
      duration: sdDur(context, SdMotion.tap),
      curve: SdMotion.move,
      child: Material(
        key: const Key('cardSurface'),
        color: tone,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: dark ? Colors.white12 : SdColors.abyss.withValues(alpha: .07)),
        ),
        child: InkWell(
          onTap: () => context.push('/note/${note.id}'),
          onHighlightChanged: (v) => setState(() => _down = v),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        note.title.isEmpty ? l.untitled : note.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                          height: 1.2,
                          color: ink,
                        ),
                      ),
                    ),
                    if (note.sticker case final s?)
                      SizedBox.square(
                        key: const Key('cardSticker'),
                        dimension: 28,
                        child: stickerIds.contains(s)
                            ? stickerImage(s)
                            : FittedBox(child: Text(s, style: const TextStyle(fontSize: 40))),
                      ),
                  ],
                ),
                if (note.excerpt.isNotEmpty && note.excerpt != note.title) ...[
                  const SizedBox(height: 6),
                  Expanded(
                    // As many whole lines as the tags leave room for (up to 3), so none is cut in half.
                    child: LayoutBuilder(
                      builder: (context, box) {
                        const style = TextStyle(fontSize: 12.5, height: 1.45);
                        final line = MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
                        final lines = (box.maxHeight / line).floor().clamp(0, 3);
                        if (lines == 0) return const SizedBox.shrink();
                        return Text(
                          note.excerpt,
                          maxLines: lines,
                          overflow: TextOverflow.ellipsis,
                          style: style.copyWith(color: ink.withValues(alpha: .72)),
                        );
                      },
                    ),
                  ),
                ] else
                  const Spacer(),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (note.bookmarked) const Icon(LucideIcons.bookmark, size: 14, color: SdColors.coral),
                    for (final v in note.verses.take(2))
                      tag(
                        formatVerseRef(v, lang),
                        SdColors.coral.withValues(alpha: .22),
                        dark ? const Color(0xFFFFC2B0) : const Color(0xFF9A3A1F),
                      ),
                    for (final t in note.themeNames.take(1)) tag(t, soft, ink),
                    tag(MaterialLocalizations.of(context).formatShortMonthDay(note.updatedAt), soft, ink),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (sdDur(context, SdMotion.base) == Duration.zero) return card;
    return card
        .animate(delay: (math.min(widget.index, 8) * 40).ms)
        .fadeIn(duration: 380.ms, curve: SdMotion.enter)
        .slideY(begin: .08, duration: 520.ms, curve: SdMotion.enter);
  }
}
