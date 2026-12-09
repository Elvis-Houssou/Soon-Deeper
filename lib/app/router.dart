import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../library/library_screen.dart';

GoRouter buildRouter() => GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const LibraryScreen()),
      // Replaced by the real screens in Tasks 7-8.
      GoRoute(path: '/note/:id', builder: (_, _) => const Scaffold()),
    ]);
