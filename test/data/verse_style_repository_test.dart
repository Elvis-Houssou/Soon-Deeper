import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soon_deeper/app/providers.dart';
import 'package:soon_deeper/app/settings.dart';
import 'package:soon_deeper/data/database.dart';
import 'package:soon_deeper/data/verse_style_repository.dart';
import 'package:soon_deeper/verses/verse_style.dart';

void main() {
  late AppDatabase db;
  late VerseStyleRepository repo;
  late ProviderContainer container;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.memory();
    repo = VerseStyleRepository(db);
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        settingsProvider.overrideWith(() => SettingsNotifier(initial: const AppSettings())),
      ],
    );
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('enregistrer, modifier, lister, supprimer un style personnel', () async {
    final id = await repo.saveStyle(builtinVerseStyles[1].copyWith(id: '', name: 'Lilas', builtin: () => null));
    expect(id, isNotEmpty);
    await repo.saveStyle((await repo.watchCustomStyles().first).single.copyWith(name: 'Lilas 2'));
    expect((await repo.watchCustomStyles().first).single.name, 'Lilas 2');
    await repo.deleteStyle(id);
    expect(await repo.watchCustomStyles().first, isEmpty);
  });

  test('supprimer le style par défaut remet surligne', () async {
    final id = await repo.saveStyle(builtinVerseStyles[0].copyWith(id: '', name: 'Défaut', builtin: () => null));
    await container.read(settingsProvider.notifier).setDefaultVerseStyle(id);
    expect(container.read(settingsProvider).defaultVerseStyleId, id);
    await container.read(deleteVerseStyleProvider)(id);
    expect(container.read(settingsProvider).defaultVerseStyleId, 'surligne');
    expect(await repo.watchCustomStyles().first, isEmpty);
  });

  test('style par défaut à l’installation : surligne', () {
    expect(const AppSettings().defaultVerseStyleId, 'surligne');
  });
}
