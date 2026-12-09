import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

GoRouter buildRouter() => GoRouter(routes: [
      GoRoute(path: '/', builder: (context, _) => const _HomePlaceholder()),
    ]);

class _HomePlaceholder extends StatelessWidget {
  const _HomePlaceholder();

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: AppBar(title: Text(AppLocalizations.of(context).libraryTitle)));
}
