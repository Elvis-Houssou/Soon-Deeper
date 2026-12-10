import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/app/app.dart';
import 'package:soon_deeper/backup/backup.dart';
import 'package:soon_deeper/backup/file_io.dart';
import 'package:soon_deeper/data/database.dart';
import 'package:soon_deeper/data/image_store.dart';
import 'package:soon_deeper/data/note_repository.dart';

import '../helpers.dart';
import '../insert/insert_test_helpers.dart';

class Saved {
  String? name;
  Uint8List? bytes;
}

Future<Widget> openSettings(
  WidgetTester t, {
  Locale locale = const Locale('fr'),
  Saved? saved,
  Uint8List? pick,
  String? seed,
}) async {
  t.view.physicalSize = const Size(900, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final app = testApp(
    locale: locale,
    overrides: [
      saveBytesProvider.overrideWithValue((_, bytes, name, ext) async {
        saved?.name = name;
        saved?.bytes = bytes;
        return true;
      }),
      pickBytesProvider.overrideWithValue((_, ext) async => pick),
    ],
  );
  // Seeded before the first frame: a write while the library watches deadlocks the fake zone.
  if (seed != null) await t.runAsync(() => seedNote(app, title: seed, plainText: seed));
  await t.pumpWidget(app);
  await t.pumpAndSettle();
  containerOf(app).read(routerProvider).go('/settings');
  await t.pumpAndSettle();
  return app;
}

Future<Uint8List> backupWithOneNote(String title) async {
  final db = AppDatabase.memory();
  final repo = NoteRepository(db);
  final id = await repo.createNote();
  await repo.saveContent(id, title: title, plainText: title);
  return createBackup(db, ImageStore(await Directory.systemTemp.createTemp('sd_b')));
}

Uint8List zipWith(Map<String, Object?> manifest) {
  final json = utf8.encode(jsonEncode(manifest));
  return Uint8List.fromList(ZipEncoder().encode(Archive()..addFile(ArchiveFile('backup.json', json.length, json))));
}

void main() {
  testWidgets('créer une sauvegarde', (t) async {
    for (final (locale, stem) in [(const Locale('fr'), 'sauvegarde'), (const Locale('en'), 'backup')]) {
      final saved = Saved();
      await openSettings(t, locale: locale, saved: saved, seed: 'Culte');
      await tapWithIo(t, 'backupCreate');
      expect(saved.name, matches(RegExp('^soon-deeper-$stem-\\d{4}-\\d{2}-\\d{2}\\.zip\$')));
      final s = await t.runAsync(
        () =>
            restoreBackup(AppDatabase.memory(), ImageStore(Directory.systemTemp.createTempSync('sd_r')), saved.bytes!),
      );
      expect(s!.added, 1);
      if (locale.languageCode == 'fr') expect(find.text('Sauvegarde enregistrée'), findsOneWidget);
      await unmountApp(t);
    }
  });

  testWidgets('restaurer : résumé affiché', (t) async {
    final bytes = (await t.runAsync(() => backupWithOneNote('Venue de loin')))!;
    final app = await openSettings(t, pick: bytes);
    await tapWithIo(t, 'backupRestore');
    expect(
      find.text('Les notes de la sauvegarde seront ajoutées. Aucune note de cet appareil ne sera supprimée.'),
      findsOneWidget,
    );
    await tapWithIo(t, 'backupRestoreOk');
    expect(find.text('Restauration terminée : 1 ajoutée, 0 mise à jour'), findsOneWidget);
    containerOf(app).read(routerProvider).go('/');
    await settleIo(t);
    expect(find.text('Venue de loin'), findsWidgets);
    await unmountApp(t);
  });

  testWidgets('restaurer : résumé en anglais', (t) async {
    final bytes = (await t.runAsync(() => backupWithOneNote('Far')))!;
    await openSettings(t, locale: const Locale('en'), pick: bytes);
    await tapWithIo(t, 'backupRestore');
    await tapWithIo(t, 'backupRestoreOk');
    expect(find.text('Restore complete: 1 added, 0 updated'), findsOneWidget);
    await unmountApp(t);
  });

  testWidgets('restaurer : fichier refusé', (t) async {
    final cases = {
      zipWith({'format': backupFormat, 'v': 2, 'tables': {}}):
          "Cette sauvegarde vient d'une version plus récente de Soon Deeper. Mettez l'application à jour.",
      Uint8List.fromList([1, 2, 3]): "Ce fichier n'est pas une sauvegarde Soon Deeper.",
      zipWith({
        'format': backupFormat,
        'v': 1,
        'tables': {
          'notes': [
            {'title': 'sans id'},
          ],
        },
      }): "Cette sauvegarde est abîmée. Rien n'a été modifié.",
    };
    for (final MapEntry(key: bytes, value: message) in cases.entries) {
      final app = await openSettings(t, pick: bytes);
      await tapWithIo(t, 'backupRestore');
      await tapWithIo(t, 'backupRestoreOk');
      expect(find.text(message), findsOneWidget);
      final db = containerOf(app).read(databaseProvider);
      expect(await t.runAsync(() => db.select(db.notes).get()), isEmpty);
      await unmountApp(t);
    }
  });

  testWidgets('annuler le choix du fichier ne fait rien', (t) async {
    await openSettings(t);
    await tapWithIo(t, 'backupRestore');
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    await unmountApp(t);
  });
}
