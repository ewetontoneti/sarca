// Testes dos detalhes menores apontados na revisão final do Plano 1.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/app.dart';
import 'package:sarca/core/theme/sarca_colors.dart';
import 'package:sarca/data/content/bible_repository.dart';
import 'package:sarca/data/content/content_db_installer.dart';
import 'package:sarca/features/reader/book_picker_screen.dart';
import 'package:sarca/features/reader/parallel_view.dart';
import 'package:sarca/features/reader/verse_list.dart';
import 'package:sarca/l10n/app_localizations.dart';
import 'package:sarca/core/theme/reader_palette.dart';
import 'package:sqlite3/sqlite3.dart';

import 'helpers/app_harness.dart';
import 'helpers/fake_bible_repository.dart';
import '../tool/bible_import/content_version.dart';
import '../tool/bible_import/db_writer.dart';
import '../tool/bible_import/vpl_parser.dart';

List<ParsedVerse> _fixture(String f) =>
    parseVpl(File('test/fixtures/$f').readAsStringSync(), onSkipped: (_) {});

Future<void> _pumpApp(
  WidgetTester t, {
  FakeBibleRepository? repo,
  Map<String, Object> prefs = const {},
}) async {
  await t.pumpWidget(
    ProviderScope(
      overrides: await testOverrides(repo: repo, prefs: prefs),
      child: const SarcaApp(),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _openSearch(WidgetTester t, String query) async {
  await t.tap(find.text('Bíblia'));
  await t.pumpAndSettle();
  await t.tap(find.byTooltip('Buscar'));
  await t.pumpAndSettle();
  await t.enterText(find.byType(TextField), query);
  await t.pump(const Duration(milliseconds: 350));
  await t.pumpAndSettle();
}

void main() {
  group('banco da Bíblia', () {
    late String path;
    setUp(() {
      path = '${Directory.systemTemp.createTempSync('sarca_m').path}/t.sqlite';
      writeBibleDb(path, {
        kBlivreInfo: _fixture('mini_blivre_vpl.txt'),
        kNbvInfo: _fixture('mini_nbv_vpl.txt'),
      }, contentVersion: 3);
    });

    test('M1: arquivo já sai com user_version = 1 (drift não grava nele)', () {
      final db = sqlite3.open(path);
      addTearDown(db.close);
      expect(db.select('PRAGMA user_version').single.values.first, 1);
    });

    test('M2: cada resultado do FTS aponta para o versículo certo', () {
      final db = sqlite3.open(path);
      addTearDown(db.close);
      final rows = db.select(
        'SELECT v.text FROM verses_fts JOIN verses v ON v.rowid = verses_fts.rowid '
        "WHERE verses_fts MATCH '\"deus\"'",
      );
      expect(rows, isNotEmpty);
      for (final r in rows) {
        expect((r['text'] as String).toLowerCase(), contains('deus'));
      }
    });
  });

  test('M1: substituir o banco apaga journal/WAL antigos', () async {
    final dir = Directory.systemTemp.createTempSync('sarca_j');
    var version = '1';
    Future<ByteData> load(String key) async => ByteData.sublistView(
      Uint8List.fromList(
        key == ContentDbInstaller.versionAsset ? utf8.encode(version) : [1, 2],
      ),
    );
    final inst = ContentDbInstaller(loadAsset: load, targetDir: dir);
    await inst.ensureInstalled();
    for (final s in ['-journal', '-wal', '-shm']) {
      File('${dir.path}/biblia.sqlite$s').writeAsStringSync('velho');
    }
    version = '2';
    await inst.ensureInstalled();
    for (final s in ['-journal', '-wal', '-shm']) {
      expect(File('${dir.path}/biblia.sqlite$s').existsSync(), isFalse);
    }
  });

  group('M3: versão do conteúdo', () {
    test('mesmo conteúdo mantém a versão', () {
      expect(nextContentVersion(4, 'abc', 'abc'), 4);
    });
    test('conteúdo novo sobe a versão sozinho', () {
      expect(nextContentVersion(4, 'abc', 'xyz'), 5);
      expect(nextContentVersion(4, null, 'xyz'), 5);
    });
    test('hash muda com o texto e não muda com a ordem do mapa', () {
      final a = _fixture('mini_blivre_vpl.txt');
      final b = [...a]..[0] = a[0].copyWith(text: 'outro');
      final h1 = contentHash({kBlivreInfo: a, kNbvInfo: a});
      expect(contentHash({kNbvInfo: a, kBlivreInfo: a}), h1);
      expect(contentHash({kBlivreInfo: b, kNbvInfo: a}), isNot(h1));
      expect(contentHash({kBlivreInfo: a}), isNot(h1));
    });
  });

  testWidgets('M4: destaque não reaparece depois de trocar de capítulo', (
    t,
  ) async {
    final repo = FakeBibleRepository(
      versesPerChapter: 40,
      searchResult: (
        total: 1,
        hits: [const SearchHit('blivre', 43, 3, 30, 'x')],
      ),
    );
    await _pumpApp(t, repo: repo);
    await _openSearch(t, 'x');
    await t.tap(find.text('João 3:30'));
    await t.pumpAndSettle();
    await t.fling(find.byType(PageView), const Offset(-500, 0), 1500);
    await t.pumpAndSettle();
    expect(find.text('João 4'), findsOneWidget);
    await t.fling(find.byType(PageView), const Offset(500, 0), 1500);
    await t.pumpAndSettle();
    expect(find.text('João 3'), findsOneWidget);
    expect(t.widget<VerseList>(find.byType(VerseList)).highlightVerse, isNull);
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('M5: referência com versículo inexistente avisa', (t) async {
    final repo = FakeBibleRepository()..missingVerses.add('43 3 99');
    await _pumpApp(t, repo: repo);
    await _openSearch(t, 'jo 3:99');
    expect(find.text('Ir para João 3:99'), findsOneWidget);
    expect(
      find.text('Este versículo não existe nesta tradução.'),
      findsOneWidget,
    );
  });

  testWidgets('M5: resultado em versículo combinado mostra 18-19', (t) async {
    final repo = FakeBibleRepository(
      searchResult: (
        total: 1,
        hits: [const SearchHit('blivre', 41, 5, 18, 'barco', verseEnd: 19)],
      ),
    );
    await _pumpApp(t, repo: repo);
    await _openSearch(t, 'barco');
    expect(find.text('Marcos 5:18-19'), findsOneWidget);
  });

  testWidgets('M5: erro na busca tem mensagem própria', (t) async {
    final repo = FakeBibleRepository()..failSearch = true;
    await _pumpApp(t, repo: repo);
    await _openSearch(t, 'luz');
    expect(find.text('Não foi possível buscar agora.'), findsOneWidget);
    expect(find.text('Nenhum resultado'), findsNothing);
    await t.pump(const Duration(minutes: 1));
  });

  testWidgets('M6: seletor de livros do modo culto abre escuro', (t) async {
    await _pumpApp(t);
    await t.tap(find.text('Bíblia'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Mais opções'));
    await t.pumpAndSettle();
    await t.tap(find.text('Modo culto'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Escolher livro e capítulo'));
    await t.pumpAndSettle();
    final ctx = t.element(find.byType(BookPickerScreen));
    expect(Theme.of(ctx).brightness, Brightness.dark);
    expect(Theme.of(ctx).colorScheme.surface, SarcaColors.vinho);
  });

  testWidgets('M7: lado a lado diz ao TalkBack qual tradução está lendo', (
    t,
  ) async {
    final h = t.ensureSemantics();
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ParallelView(
            rows: alignVerses(
              [const Verse(1, 1, 'um')],
              [const Verse(1, 1, 'one')],
            ),
            leftLabel: 'BLIVRE',
            rightLabel: 'NBV',
            fontSize: 20,
            background: ReaderBackground.sepia,
          ),
        ),
      ),
    );
    expect(
      find.bySemanticsLabel(RegExp(r'^BLIVRE, Versículo 1: um')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp(r'^NBV, Versículo 1: one')),
      findsOneWidget,
    );
    h.dispose();
  });
}
