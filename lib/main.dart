import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'data/image_store.dart';
import 'library/trash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = ImageStore(await getApplicationSupportDirectory());
  final container = ProviderContainer(overrides: [imageStoreProvider.overrideWithValue(store)]);
  final repo = container.read(noteRepositoryProvider);
  runApp(UncontrolledProviderScope(container: container, child: const SoonDeeperApp()));
  // Notes stay 30 days in the trash; then images no note uses any more are removed.
  Future(() async {
    try {
      await repo.purgeTrashedBefore(DateTime.now().subtract(trashRetention));
      await store.collectGarbage(await repo.allImageRefs(), minAge: const Duration(minutes: 10));
    } catch (e) {
      debugPrint('startup clean-up: $e');
    }
  });
}
