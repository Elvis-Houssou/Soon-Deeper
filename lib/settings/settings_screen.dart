import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/settings.dart';
import '../l10n/app_localizations.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);

    Widget section<T>(String title, T selected, List<(T, String)> options, ValueChanged<T> onPick) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<T>(
            showSelectedIcon: false,
            segments: [for (final (v, label) in options) ButtonSegment(value: v, label: Text(label))],
            selected: {selected},
            onSelectionChanged: (v) => onPick(v.first),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: ListView(
        children: [
          section(l.theme, s.themeMode, [
            (ThemeMode.system, l.themeAuto),
            (ThemeMode.light, l.themeLight),
            (ThemeMode.dark, l.themeDark),
          ], n.setThemeMode),
          // Language names stay in their own language.
          section<String>(l.language, s.locale?.languageCode ?? '', [
            ('', l.languageDevice),
            ('fr', 'Français'),
            ('en', 'English'),
          ], (code) => n.setLocale(code.isEmpty ? null : Locale(code))),
          section(l.defaultPaper, s.defaultPaper, [
            (Paper.grid, l.paperGrid),
            (Paper.blank, l.paperBlank),
          ], n.setDefaultPaper),
          const SizedBox(height: 16),
          ListTile(
            key: const Key('myVerseStyles'),
            leading: const Icon(Icons.format_quote_outlined),
            title: Text(l.myVerseStyles),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/styles'),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: Text(l.trash),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/trash'),
          ),
        ],
      ),
    );
  }
}
