import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/logo.dart';
import '../app/settings.dart';
import '../app/theme.dart';
import '../l10n/app_localizations.dart';
import '../settings/settings_screen.dart';

/// First launch: three welcome pages, then language, theme and default paper. No account.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  final _pages = PageController();
  int _page = 0;
  static const _last = 3;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int page) =>
      _pages.animateToPage(page, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);

  Future<void> _start() async {
    await ref.read(settingsProvider.notifier).setOnboarded();
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = buildDarkTheme();
    Widget intro(int i, IconData icon, String title, String body) =>
        _IntroPage(key: Key('welcomePage-$i'), icon: icon, title: title, body: body);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Theme(
        data: theme,
        child: Scaffold(
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [SdColors.abyss, SdColors.deep],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 28),
                  const AnimatedDrop(size: 76),
                  const SizedBox(height: 14),
                  const _WordMark(),
                  Expanded(
                    child: PageView(
                      controller: _pages,
                      onPageChanged: (p) => setState(() => _page = p),
                      children: [
                        intro(0, LucideIcons.notebookPen, l.welcomeTitle1, l.welcomeBody1),
                        intro(1, LucideIcons.bookOpenText, l.welcomeTitle2, l.welcomeBody2),
                        intro(2, LucideIcons.scanSearch, l.welcomeTitle3, l.welcomeBody3),
                        ListView(
                          key: const Key('welcomePage-3'),
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Text(l.welcomeTitle4, style: theme.textTheme.headlineSmall),
                            ),
                            const LanguagePicker(),
                            const ThemePicker(),
                            const DefaultPaperPicker(),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Row(
                      children: [
                        if (_page < _last)
                          TextButton(
                            key: const Key('welcomeSkip'),
                            onPressed: () => _go(_last),
                            child: Text(l.welcomeSkip),
                          ),
                        const Spacer(),
                        for (var i = 0; i <= _last; i++)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i == _page ? SdColors.aqua : Colors.white24,
                            ),
                          ),
                        const Spacer(),
                        if (_page < _last)
                          FilledButton(
                            key: const Key('welcomeNext'),
                            onPressed: () => _go(_page + 1),
                            child: Text(l.welcomeNext),
                          )
                        else
                          FilledButton(key: const Key('welcomeStart'), onPressed: _start, child: Text(l.welcomeStart)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// « soon » small and spaced above « deeper », Outfit Light.
class _WordMark extends StatelessWidget {
  const _WordMark();

  @override
  Widget build(BuildContext context) {
    final still = sdDur(context, SdMotion.base) == Duration.zero;
    final lines = [
      const Text(
        'soon',
        style: TextStyle(
          fontFamily: 'Outfit',
          fontWeight: FontWeight.w300,
          fontSize: 16,
          letterSpacing: 8,
          color: SdColors.aqua,
        ),
      ),
      const Text(
        'deeper',
        style: TextStyle(
          fontFamily: 'Outfit',
          fontWeight: FontWeight.w300,
          fontSize: 44,
          letterSpacing: 2,
          color: Colors.white,
        ),
      ),
    ];
    if (still) return Column(children: lines);
    return Column(
      children: lines
          .animate(interval: 120.ms, delay: 900.ms)
          .fadeIn(duration: 700.ms, curve: SdMotion.enter)
          .slideY(begin: .25, duration: 800.ms, curve: SdMotion.enter),
    );
  }
}

class _IntroPage extends StatelessWidget {
  const _IntroPage({super.key, required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title, body;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 44, color: SdColors.aqua),
          const SizedBox(height: 24),
          Text(title, style: t.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Text(
            body,
            style: t.bodyLarge?.copyWith(color: Colors.white70),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
