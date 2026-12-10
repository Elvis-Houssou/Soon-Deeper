import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/settings.dart';
import '../backup/backup_section.dart';
import '../note/page_palette.dart' show paperName;
import '../l10n/app_localizations.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: ListView(
        children: [
          const ThemePicker(),
          const LanguagePicker(),
          const DefaultPaperPicker(),
          const BackupSection(),
          const SizedBox(height: 16),
          ListTile(
            key: const Key('myVerseStyles'),
            leading: const Icon(LucideIcons.quote),
            title: Text(l.myVerseStyles),
            trailing: const Icon(LucideIcons.chevronRight),
            onTap: () => context.push('/styles'),
          ),
          ListTile(
            leading: const Icon(LucideIcons.trash2),
            title: Text(l.trash),
            trailing: const Icon(LucideIcons.chevronRight),
            onTap: () => context.push('/trash'),
          ),
        ],
      ),
    );
  }
}

/// Titled setting row (Settings, welcome screen).
class _Setting extends StatelessWidget {
  const _Setting({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}

Widget _segments<T>(T selected, List<(T, String)> options, ValueChanged<T> onPick) => SegmentedButton<T>(
  showSelectedIcon: false,
  segments: [for (final (v, label) in options) ButtonSegment(value: v, label: Text(label))],
  selected: {selected},
  onSelectionChanged: (v) => onPick(v.first),
);

class ThemePicker extends ConsumerWidget {
  const ThemePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return _Setting(
      title: l.theme,
      child: _segments(ref.watch(settingsProvider).themeMode, [
        (ThemeMode.system, l.themeAuto),
        (ThemeMode.light, l.themeLight),
        (ThemeMode.dark, l.themeDark),
      ], ref.read(settingsProvider.notifier).setThemeMode),
    );
  }
}

class LanguagePicker extends ConsumerWidget {
  const LanguagePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return _Setting(
      title: l.language,
      // Language names stay in their own language.
      child: _segments<String>(ref.watch(settingsProvider).locale?.languageCode ?? '', [
        ('', l.languageDevice),
        ('fr', 'Français'),
        ('en', 'English'),
      ], (code) => ref.read(settingsProvider.notifier).setLocale(code.isEmpty ? null : Locale(code))),
    );
  }
}

class DefaultPaperPicker extends ConsumerWidget {
  const DefaultPaperPicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final current = ref.watch(settingsProvider).defaultPaper;
    return _Setting(
      title: l.defaultPaper,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final p in const [Paper.blank, Paper.grid, Paper.lined, Paper.dotted, Paper.parchment])
            ChoiceChip(
              key: Key('defaultPaper-${p.name}'),
              label: Text(paperName(l, p)),
              selected: current == p,
              onSelected: (_) => ref.read(settingsProvider.notifier).setDefaultPaper(p),
            ),
        ],
      ),
    );
  }
}
