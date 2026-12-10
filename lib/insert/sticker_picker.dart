import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../ink/ink_model.dart';
import '../l10n/app_localizations.dart';

/// Built-in stickers, `assets/stickers/<id>.svg`.
const stickerIds = [
  'cross', 'dove', 'flame', 'crown', 'heart', 'star', 'olive', //
  'fish', 'anchor', 'lamp', 'wheat', 'bible', 'chalice', 'sunrise',
];

/// A sticker or an emoji (with search and recents), or null.
Future<(PageItemKind, String)?> pickSticker(BuildContext context) {
  final l = AppLocalizations.of(context);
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
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: SvgPicture.asset('assets/stickers/$id.svg'),
                          ),
                        ),
                    ],
                  ),
                  EmojiPicker(
                    onEmojiSelected: (_, e) => Navigator.pop(sheet, (PageItemKind.emoji, e.emoji)),
                    config: Config(
                      locale: Localizations.localeOf(sheet),
                      checkPlatformCompatibility: false,
                      categoryViewConfig: const CategoryViewConfig(initCategory: Category.SMILEYS),
                      bottomActionBarConfig: const BottomActionBarConfig(showBackspaceButton: false),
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
