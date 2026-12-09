import 'package:go_router/go_router.dart';

import '../library/library_screen.dart';
import '../library/trash_screen.dart';
import '../note/note_screen.dart';
import '../search/search_screen.dart';
import '../settings/settings_screen.dart';

GoRouter buildRouter() => GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const LibraryScreen()),
      GoRoute(
        path: '/note/:id',
        builder: (_, s) => NoteScreen(noteId: s.pathParameters['id']!, isNew: s.extra == true),
      ),
      GoRoute(path: '/search', builder: (_, _) => const SearchScreen()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      GoRoute(path: '/trash', builder: (_, _) => const TrashScreen()),
    ]);
