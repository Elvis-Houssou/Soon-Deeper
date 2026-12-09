import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'library/trash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  // Notes stay 30 days in the trash.
  container.read(noteRepositoryProvider).purgeTrashedBefore(DateTime.now().subtract(trashRetention));
  runApp(UncontrolledProviderScope(container: container, child: const SoonDeeperApp()));
}
