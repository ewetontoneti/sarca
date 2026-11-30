// Testes que reproduzem os achados da revisão final do Plano 1.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/app.dart';
import 'package:sarca/core/bible/chapter_nav.dart';
import 'package:sarca/core/theme/sarca_theme.dart';
import 'package:sarca/data/content/bible_repository.dart';
import 'package:sarca/features/reader/parallel_view.dart';
import 'package:sarca/features/reader/verse_list.dart';

import 'helpers/app_harness.dart';
import 'helpers/fake_bible_repository.dart';

import '../tool/bible_import/db_writer.dart';

Future<void> pumpApp(
  WidgetTester t, {
  Map<String, Object> prefs = const {},
  FakeBibleRepository? repo,
}) async {
  await t.pumpWidget(
    ProviderScope(
      overrides: await testOverrides(prefs: prefs, repo: repo),
      child: const SarcaApp(),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> searchAndOpen(WidgetTester t, String query, String result) async {
  await t.tap(find.text('Bíblia'));
  await t.pumpAndSettle();
  await t.tap(find.byTooltip('Buscar'));
  await t.pumpAndSettle();
  await t.enterText(find.byType(TextField), query);
  await t.pump(const Duration(milliseconds: 350));
  await t.pumpAndSettle();
  await t.tap(find.text(result));
  await t.pumpAndSettle();
}

FakeBibleRepository repoWithHit() => FakeBibleRepository(
  versesPerChapter: 40,
  searchResult: (
    total: 1,
    hits: [const SearchHit('blivre', 43, 3, 30, 'texto')],
  ),
);

void main() {
  test('I1: ftsQuery é exata e só o último termo pode ter prefixo', () {
    expect(ftsQuery('fé'), '"fé"');
    expect(ftsQuery('jesus chorou'), '"jesus" "chorou"');
    expect(ftsQuery('jesus cho', prefixLast: true), '"jesus" "cho"*');
    expect(ftsQuery('a b', prefixLast: true), '"a" "b"');
  });

  testWidgets('I2: título do leitor não estoura com livro longo e escala 2.0', (
    t,
  ) async {
    t.view.physicalSize = const Size(720, 1400);
    t.view.devicePixelRatio = 2;
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(t, prefs: {'reader.lastBook': 53, 'reader.lastChapter': 3});
    await t.tap(find.text('Bíblia'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('I3: busca destaca o versículo também no lado a lado', (t) async {
    await pumpApp(t, prefs: {'reader.parallel': 'nbv'}, repo: repoWithHit());
    await searchAndOpen(t, 'texto', 'João 3:30');
    expect(
      t.widget<ParallelView>(find.byType(ParallelView)).highlightVerse,
      30,
    );
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(
      t.widget<ParallelView>(find.byType(ParallelView)).highlightVerse,
      isNull,
    );
  });

  testWidgets('I4b: rolar até o versículo não desloca a página para o lado', (
    t,
  ) async {
    await pumpApp(t, repo: repoWithHit());
    await searchAndOpen(t, 'texto', 'João 3:30');
    final page = t.widget<PageView>(find.byType(PageView)).controller!.page;
    expect(page, chapterIndex(const ChapterPos(43, 3)).toDouble());
    expect(t.widget<VerseList>(find.byType(VerseList)).highlightVerse, 30);
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('I4: "Tentar de novo" refaz a abertura do banco', (t) async {
    final repo = FakeBibleRepository();
    var failing = true;
    final base = await testOverrides(repo: repo);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          ...base.skip(1),
          bibleRepositoryProvider.overrideWith((ref) async {
            if (failing) throw const FileSystemException('sem espaço');
            return repo;
          }),
        ],
        child: const SarcaApp(),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Bíblia'));
    await t.pumpAndSettle();
    expect(find.text('Tentar de novo'), findsOneWidget);
    failing = false; // a pessoa liberou espaço
    await t.tap(find.text('Tentar de novo'));
    await t.pumpAndSettle();
    expect(find.textContaining('João 1:1 blivre'), findsOneWidget);
    await t.pump(const Duration(minutes: 1)); // esgota timers de nova tentativa
  });

  test('I5: atribuições exigidas pelas licenças', () {
    expect(kNbvInfo.name, 'Biblica® Open Nova Bíblia Viva™');
    expect(
      kNbvInfo.attribution,
      contains('Copyright © 2007, 2010 by Biblica, Inc.'),
    );
    expect(kNbvInfo.attribution, contains('é uma marca registrada'));
    expect(
      kNbvInfo.license,
      contains('https://creativecommons.org/licenses/by-sa/4.0/'),
    );
    expect(
      kBlivreInfo.license,
      contains('http://creativecommons.org/licenses/by/3.0/br/'),
    );
    for (final id in ['blivre', 'nbv']) {
      expect(
        File('assets/legal/changes_$id.md').readAsStringSync(),
        contains('não necessariamente endossa'),
      );
    }
  });

  test('I6: tema sem som nem vibração em botões, dicas e listas', () {
    for (final theme in [sarcaLightTheme(), sarcaDarkTheme()]) {
      expect(theme.tooltipTheme.enableFeedback, isFalse);
      expect(theme.listTileTheme.enableFeedback, isFalse);
      expect(theme.iconButtonTheme.style?.enableFeedback, isFalse);
      expect(theme.filledButtonTheme.style?.enableFeedback, isFalse);
      expect(theme.outlinedButtonTheme.style?.enableFeedback, isFalse);
      expect(theme.textButtonTheme.style?.enableFeedback, isFalse);
    }
  });

  test('I7: nome do app e Bíblia fora do Backup automático', () {
    const res = 'android/app/src/main';
    final manifest = File('$res/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android:label="Sarça"'));
    expect(manifest, contains('android:fullBackupContent="@xml/backup_rules"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
    for (final f in ['backup_rules.xml', 'data_extraction_rules.xml']) {
      final xml = File('$res/res/xml/$f').readAsStringSync();
      for (final name in [
        'biblia.sqlite',
        'biblia.sqlite.tmp',
        'biblia.version',
      ]) {
        expect(xml, contains('path="$name"'), reason: '$f $name');
      }
    }
  });
}
