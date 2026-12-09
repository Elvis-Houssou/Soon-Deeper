import 'package:go_router/go_router.dart';

import '../library/library_screen.dart';
import '../note/note_screen.dart';

GoRouter buildRouter() => GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const LibraryScreen()),
      GoRoute(
        path: '/note/:id',
        builder: (_, s) => NoteScreen(noteId: s.pathParameters['id']!, isNew: s.extra == true),
      ),
    ]);
