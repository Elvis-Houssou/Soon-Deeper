import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../export/export_screen.dart';
import '../library/library_screen.dart';
import '../library/trash_screen.dart';
import '../note/note_screen.dart';
import '../search/search_screen.dart';
import '../settings/settings_screen.dart';
import '../verses/style_creator_screen.dart';
import '../verses/verse_style.dart';
import '../welcome/intro_screen.dart';
import '../welcome/welcome_screen.dart';
import 'providers.dart';

GoRouter buildRouter(Ref ref) => GoRouter(
  initialLocation: ref.read(showIntroProvider) ? '/intro' : '/',
  // First launch: the welcome screens come before anything else.
  redirect: (_, state) {
    final onboarded = ref.read(settingsProvider).onboarded;
    final welcome = state.matchedLocation == '/welcome';
    if (!onboarded && !welcome) return '/welcome';
    if (onboarded && welcome) return '/';
    // The export screen only opens with notes to export; a bare link goes home.
    if (state.matchedLocation == '/export' && state.extra is! ExportRequest) return '/';
    return null;
  },
  routes: [
    GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
    GoRoute(path: '/intro', builder: (_, _) => const IntroScreen()),
    GoRoute(
      path: '/',
      // Fades in (from the intro or a verse chip); notes still slide over it.
      pageBuilder: (_, s) => CustomTransitionPage(
        key: s.pageKey,
        child: const LibraryScreen(),
        transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      ),
    ),
    GoRoute(
      path: '/note/:id',
      builder: (_, s) => NoteScreen(noteId: s.pathParameters['id']!, isNew: s.extra == true),
    ),
    GoRoute(
      path: '/export',
      builder: (_, s) => ExportScreen(request: s.extra! as ExportRequest),
    ),
    GoRoute(path: '/search', builder: (_, _) => const SearchScreen()),
    GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
    GoRoute(path: '/trash', builder: (_, _) => const TrashScreen()),
    GoRoute(path: '/styles', builder: (_, _) => const VerseStylesScreen()),
    GoRoute(
      path: '/styles/new',
      builder: (_, s) => StyleCreatorScreen(initial: s.extra as VerseStyle?),
    ),
    GoRoute(
      path: '/styles/:id',
      builder: (_, s) => EditStyleRoute(styleId: s.pathParameters['id']!),
    ),
  ],
);
