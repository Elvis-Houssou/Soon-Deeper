import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../ink/ink_model.dart';
import '../l10n/app_localizations.dart';

/// Built-in stickers, `assets/stickers/<id>.svg`.
const stickerIds = [
  'cross', 'dove', 'flame', 'crown', 'heart', 'star', 'olive', //
  'fish', 'anchor', 'lamp', 'wheat', 'bible', 'chalice', 'sunrise',
  // Microsoft Fluent 3D emoji (MIT, see assets/stickers/fluent/LICENSE).
  'fluent/dove', 'fluent/candle', 'fluent/folded_hands', 'fluent/red_heart', 'fluent/sparkles', //
  'fluent/glowing_star', 'fluent/sunrise', 'fluent/fire', 'fluent/crown', 'fluent/open_book',
  'fluent/rainbow', 'fluent/seedling', 'fluent/sheaf_of_rice', 'fluent/fish', 'fluent/blossom',
  'fluent/musical_notes',
];

/// A built-in sticker: flat SVG, or a 3D PNG for `fluent/…` ids.
Widget stickerImage(String id) => id.startsWith('fluent/')
    ? Image.asset('assets/stickers/$id.png', fit: BoxFit.contain)
    : SvgPicture.asset('assets/stickers/$id.svg', fit: BoxFit.contain);

/// A sticker or an emoji (with search and recents), or null.
Future<(PageItemKind, String)?> pickSticker(BuildContext context) {
  final l = AppLocalizations.of(context);
  final scheme = Theme.of(context).colorScheme;
  return showModalBottomSheet<(PageItemKind, String)>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheet) => SizedBox(
      height: MediaQuery.sizeOf(sheet).height * .55,
      child: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            TabBar(
              tabs: [
                Tab(key: const Key('stickerTab-sticker'), text: l.insertSticker),
                Tab(key: const Key('stickerTab-emoji'), text: l.emojis),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  GridView.extent(
                    maxCrossAxisExtent: 88,
                    padding: const EdgeInsets.all(16),
                    children: [
                      for (final id in stickerIds)
                        InkWell(
                          key: Key('sticker-$id'),
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.pop(sheet, (PageItemKind.sticker, id)),
                          child: Padding(padding: const EdgeInsets.all(10), child: stickerImage(id)),
                        ),
                    ],
                  ),
                  EmojiPicker(
                    onEmojiSelected: (_, e) => Navigator.pop(sheet, (PageItemKind.emoji, e.emoji)),
                    config: Config(
                      locale: Localizations.localeOf(sheet),
                      checkPlatformCompatibility: false,
                      // The app's own colors, not the package's blue.
                      categoryViewConfig: CategoryViewConfig(
                        initCategory: Category.SMILEYS,
                        backgroundColor: scheme.surfaceContainerLow,
                        indicatorColor: scheme.primary,
                        iconColor: scheme.onSurfaceVariant,
                        iconColorSelected: scheme.primary,
                      ),
                      emojiViewConfig: EmojiViewConfig(backgroundColor: scheme.surface),
                      bottomActionBarConfig: BottomActionBarConfig(
                        showBackspaceButton: false,
                        backgroundColor: scheme.surfaceContainerLow,
                        buttonColor: scheme.surfaceContainerLow,
                        buttonIconColor: scheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
