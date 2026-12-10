import 'dart:convert';
import 'dart:typed_data';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soon_deeper/app/app.dart';
import 'package:soon_deeper/backup/file_io.dart';
import 'package:soon_deeper/data/models.dart';
import 'package:soon_deeper/export/export_screen.dart';
import 'package:soon_deeper/export/note_export_view.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soon_deeper/library/library_controller.dart';

import '../helpers.dart';
import '../insert/insert_test_helpers.dart';

class Saved {
  String? name;
  Uint8List? bytes;
}

/// The app with a recording save; [seed] runs before the first frame.
Future<Widget> start(WidgetTester t, Saved saved, Future<void> Function(Widget app) seed, {Locale? locale}) async {
  t.view.physicalSize = const Size(1280, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final app = testApp(
    locale: locale ?? const Locale('fr'),
    overrides: [
      saveBytesProvider.overrideWithValue((_, bytes, name, ext) async {
        saved
          ..name = name
          ..bytes = bytes;
        return true;
      }),
    ],
  );
  await t.runAsync(() => seed(app));
  await t.pumpWidget(app);
  await settleIo(t);
  return app;
}

/// Pumps with real time passing until [done] (capture and PDF build are real IO).
Future<void> pumpUntil(WidgetTester t, bool Function() done) async {
  for (var i = 0; i < 80 && !done(); i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await t.pump(const Duration(milliseconds: 100));
  }
  expect(done(), isTrue, reason: 'export did not finish');
  await t.pump();
}

/// Taps Export in the real zone; no settle: the progress bar animates until the end.
Future<void> tapStart(WidgetTester t) async {
  await t.runAsync(() => t.tap(find.byKey(const Key('exportStart'))));
  await t.pump();
}

int pageCount(Uint8List pdf) => RegExp(r'/Type\s*/Page[^s]').allMatches(latin1.decode(pdf)).length;

void main() {
  testWidgets('exporter une note depuis son menu', (t) async {
    final saved = Saved();
    late String id;
    final app = await start(t, saved, (app) async => id = await seedNote(app, title: 'Culte du soir', plainText: 'x'));
    containerOf(app).read(routerProvider).go('/note/$id');
    await settleIo(t);
    await t.tap(find.byIcon(LucideIcons.ellipsis));
    await t.pumpAndSettle();
    await tapWithIo(t, 'exportPdf');
    expect(find.text('Les pages sont enregistrées comme des images.'), findsOneWidget);
    await tapStart(t);
    await pumpUntil(t, () => saved.bytes != null);
    expect(saved.name, startsWith('culte-du-soir-'));
    expect(saved.name, endsWith('.pdf'));
    expect(latin1.decode(saved.bytes!.sublist(0, 4)), '%PDF');
    expect(find.text('PDF enregistré'), findsOneWidget);
    await unmountApp(t);
  });

  testWidgets('exporter le carnet affiché', (t) async {
    for (final (locale, progress) in [(const Locale('fr'), 'Note 2 sur 2'), (const Locale('en'), 'Note 2 of 2')]) {
      final saved = Saved();
      late String cultes;
      final app = await start(t, saved, locale: locale, (app) async {
        final c = containerOf(app);
        cultes = await c.read(taxonomyRepositoryProvider).addCategory('Cultes');
        for (final title in ['Un', 'Deux']) {
          await c.read(noteRepositoryProvider).setCategory(await seedNote(app, title: title, plainText: title), cultes);
        }
        await seedNote(app, title: 'Ailleurs', plainText: 'x');
      });
      containerOf(app).read(libraryFilterProvider.notifier).select(NoteFilter(categoryId: cultes), title: 'Cultes');
      await settleIo(t);
      await tapWithIo(t, 'exportNotebook');
      final seen = <String>{};
      await tapStart(t);
      await pumpUntil(t, () {
        if (find.text(progress).evaluate().isNotEmpty) seen.add(progress);
        return saved.bytes != null;
      });
      expect(seen, {progress});
      expect(saved.name, startsWith('cultes-'));
      expect(pageCount(saved.bytes!), greaterThanOrEqualTo(2));
      await unmountApp(t);
    }
  });

  testWidgets('carnet vide : bouton désactivé', (t) async {
    final app = await start(t, Saved(), (_) async {});
    containerOf(app).read(libraryFilterProvider.notifier).select(const NoteFilter(bookmarkedOnly: true));
    await settleIo(t);
    expect(t.widget<IconButton>(find.byKey(const Key('exportNotebook'))).onPressed, isNull);
    await unmountApp(t);
  });

  testWidgets('Lettre choisie', (t) async {
    final saved = Saved();
    late String id;
    final app = await start(t, saved, (app) async => id = await seedNote(app, title: 'Lettre', plainText: 'x'));
    containerOf(app)
        .read(routerProvider)
        .push(
          '/export',
          extra: ExportRequest(noteIds: [id], title: 'Lettre'),
        );
    await settleIo(t);
    await t.tap(find.byKey(const Key('pdfPaper-letter')));
    await t.pumpAndSettle();
    await tapStart(t);
    await pumpUntil(t, () => saved.bytes != null);
    expect(latin1.decode(saved.bytes!), matches(RegExp(r'/MediaBox\s*\[\s*0(\.0)? 0(\.0)? 612(\.0)? 792(\.0)?\s*\]')));
    await unmountApp(t);
  });

  test('nom de fichier', () {
    final d = DateTime(2026, 3, 9);
    expect(pdfFileName('Culte de Pâques : « Il est vivant »', d), 'culte-de-paques-il-est-vivant-2026-03-09.pdf');
    expect(pdfFileName('', d), 'soon-deeper-2026-03-09.pdf');
    expect(pdfFileName('ÉÉÉ' * 30, d).length, lessThanOrEqualTo(40 + '-2026-03-09.pdf'.length));
  });

  testWidgets('carnet : chaque note imprime son propre texte', (t) async {
    final saved = Saved();
    late String cultes;
    final app = await start(t, saved, (app) async {
      final c = containerOf(app);
      cultes = await c.read(taxonomyRepositoryProvider).addCategory('Cultes');
      for (final title in ['Un', 'Deux']) {
        await c
            .read(noteRepositoryProvider)
            .setCategory(await seedNote(app, title: title, plainText: 'corps $title'), cultes);
      }
    });
    containerOf(app).read(libraryFilterProvider.notifier).select(NoteFilter(categoryId: cultes), title: 'Cultes');
    await settleIo(t);
    await tapWithIo(t, 'exportNotebook');
    final mismatches = <String>[];
    var checked = 0;
    await tapStart(t);
    await pumpUntil(t, () {
      final view = find.byType(NoteExportView);
      if (find.text('Note 2 sur 2').evaluate().isNotEmpty && view.evaluate().isNotEmpty) {
        final title = t.widget<NoteExportView>(view).note.title;
        final body = find.descendant(of: view, matching: find.textContaining('corps $title', findRichText: true));
        checked++;
        if (body.evaluate().isEmpty) mismatches.add(title);
      }
      return saved.bytes != null;
    });
    expect(checked, greaterThan(0));
    expect(mismatches, isEmpty);
    await unmountApp(t);
  });

  testWidgets('un enregistrement interrompu est signalé au lancement suivant', (t) async {
    t.view.physicalSize = const Size(1280, 900);
    addTearDown(t.view.reset);
    final app = testApp(locale: const Locale('fr'));
    SharedPreferences.setMockInitialValues({unfinishedSaveKey: 'cultes-2026-12-10.pdf'});
    await t.pumpWidget(app);
    await settleIo(t);
    expect(find.textContaining('cultes-2026-12-10.pdf'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getString(unfinishedSaveKey), isNull);
    await unmountApp(t);
  });

  testWidgets('lien direct vers /export sans carnet : retour à la bibliothèque', (t) async {
    final app = await start(t, Saved(), (_) async {});
    containerOf(app).read(routerProvider).go('/export');
    await settleIo(t);
    expect(t.takeException(), isNull);
    expect(find.byType(ExportScreen), findsNothing);
    expect(find.text('Mes notes'), findsOneWidget);
    await unmountApp(t);
  });
}
