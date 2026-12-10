import 'package:material_ui/material_ui.dart';

import 'library_sidebar.dart';

/// Everything the library is sorted by, in a tall sheet (phones).
Future<void> showBrowseSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: .85,
    maxChildSize: .95,
    builder: (_, scroll) => LibrarySidebar(inDrawer: true, scrollController: scroll),
  ),
);
