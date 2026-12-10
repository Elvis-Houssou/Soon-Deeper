import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'app/settings.dart';
import 'data/image_store.dart';
import 'library/trash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = ImageStore(await getApplicationSupportDirectory());
  // Loaded before the first frame: the router knows whether to show the welcome screens.
  final settings = AppSettings.fromPrefs(await SharedPreferences.getInstance());
  final container = ProviderContainer(
    overrides: [
      imageStoreProvider.overrideWithValue(store),
      settingsProvider.overrideWith(() => SettingsNotifier(initial: settings)),
      // First launch: the welcome screens have their own drop.
      showIntroProvider.overrideWithValue(settings.onboarded),
    ],
  );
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
