import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Built-in stickers, `assets/stickers/<id>.svg`.
const stickerIds = [
  'cross', 'dove', 'flame', 'crown', 'heart', 'star', 'olive', //
  'fish', 'anchor', 'lamp', 'wheat', 'bible', 'chalice', 'sunrise',
];

Future<String?> pickSticker(BuildContext context) => showModalBottomSheet<String>(
  context: context,
  showDragHandle: true,
  builder: (sheet) => GridView.extent(
    maxCrossAxisExtent: 88,
    padding: const EdgeInsets.all(16),
    shrinkWrap: true,
    children: [
      for (final id in stickerIds)
        InkWell(
          key: Key('sticker-$id'),
          borderRadius: BorderRadius.circular(12),
          onTap: () => Navigator.pop(sheet, id),
          child: Padding(padding: const EdgeInsets.all(10), child: SvgPicture.asset('assets/stickers/$id.svg')),
        ),
    ],
  ),
);
