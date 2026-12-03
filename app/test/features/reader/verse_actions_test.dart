import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/app.dart';
import 'package:sarca/core/bible/chapter_nav.dart';
import 'package:sarca/core/theme/reader_palette.dart';
import 'package:sarca/data/content/bible_repository.dart';
import 'package:sarca/data/user/user_data_repository.dart';
import 'package:sarca/data/user/user_database.dart';
import 'package:sarca/features/reader/highlight_colors.dart';
import 'package:sarca/features/reader/verse_list.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_bible_repository.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

VerseText verseText(WidgetTester t, int verse) => t
    .widgetList<VerseText>(find.byType(VerseText))
    .firstWhere((w) => w.verse.verse == verse);

Future<UserDatabase> openReader(
  WidgetTester t, {
  FakeBibleRepository? repo,
  Map<String, Object> prefs = const {},
}) async {
  final db = UserDatabase.forTesting(NativeDatabase.memory());
  addTearDown(db.close);
  // Desmonta a tela antes de fechar o banco: se o teste falhar, o
  // encerramento não trava esperando consultas abertas.
  addTearDown(() => t.pumpWidget(const SizedBox()));
  await t.pumpWidget(
    ProviderScope(
      overrides: await testOverrides(repo: repo, prefs: prefs, userDb: db),
      child: const SarcaApp(),
    ),
  );
  await t.pumpAndSettle();
  await t.tap(find.text('Bíblia'));
  await t.pumpAndSettle();
  return db;
}

Future<void> tapVerse(WidgetTester t, String text) async {
  await t.tap(find.textContaining(text).first);
  await t.pumpAndSettle();
}

void main() {
  test('texto legível sobre cada cor em cada fundo (≥ 4.5)', () {
    for (final b in ReaderBackground.values) {
      for (var c = 0; c < kHighlightBase.length; c++) {
        expect(
          contrast(readerPalette(b).text, highlightFill(c, b)),
          greaterThanOrEqualTo(4.5),
          reason: '$b cor $c',
        );
      }
    }
    expect(kHighlightBase, hasLength(6));
  });

  testWidgets('tocar no versículo abre ações; verde pinta o versículo', (
    t,
  ) async {
    await openReader(t);
    expect(verseText(t, 2).highlightColor, isNull);
    await tapVerse(t, 'João 1:2 blivre');
    expect(find.text('João 1:2'), findsOneWidget); // título da folha
    await t.tap(find.bySemanticsLabel('Verde'));
    await t.pumpAndSettle();
    expect(
      verseText(t, 2).highlightColor,
      highlightFill(1, ReaderBackground.sepia),
    );

    await tapVerse(t, 'João 1:2 blivre');
    await t.tap(find.text('Remover destaque'));
    await t.pumpAndSettle();
    expect(verseText(t, 2).highlightColor, isNull);
  });

  testWidgets('versículo combinado 18-19: marca o 18 e pinta o bloco', (
    t,
  ) async {
    final repo = FakeBibleRepository()
      ..setChapter('blivre', const ChapterPos(43, 1), const [
        Verse(17, 17, 'antes'),
        Verse(18, 19, 'bloco combinado'),
      ]);
    final db = await openReader(t, repo: repo);
    await tapVerse(t, 'bloco combinado');
    expect(find.text('João 1:18-19'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Azul'));
    await t.pumpAndSettle();
    expect(verseText(t, 18).highlightColor, isNotNull);
    final rows = await db.select(db.highlights).get();
    expect(rows.single.verse, 18);
  });

  testWidgets('anotar mostra marca; reabrir edita; salvar vazio remove', (
    t,
  ) async {
    await openReader(t);
    await tapVerse(t, 'João 1:3 blivre');
    await t.tap(find.text('Anotar'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Tudo foi feito por ele');
    await t.tap(find.text('Salvar'));
    await t.pumpAndSettle();
    expect(verseText(t, 3).hasNote, isTrue);

    await tapVerse(t, 'João 1:3 blivre');
    await t.tap(find.text('Editar anotação'));
    await t.pumpAndSettle();
    expect(find.text('Tudo foi feito por ele'), findsOneWidget);
    await t.enterText(find.byType(TextField), '   ');
    await t.tap(find.text('Salvar'));
    await t.pumpAndSettle();
    expect(verseText(t, 3).hasNote, isFalse);
  });

  testWidgets('favoritar e copiar texto com referência', (t) async {
    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await openReader(t);
    await tapVerse(t, 'João 1:4 blivre');
    await t.tap(find.text('Favoritar'));
    await t.pumpAndSettle();
    expect(verseText(t, 4).isFavorite, isTrue);

    await tapVerse(t, 'João 1:4 blivre');
    expect(find.text('Remover dos favoritos'), findsOneWidget);
    await t.tap(find.text('Copiar'));
    await t.pumpAndSettle();
    expect(copied, 'João 1:4 blivre\n— João 1:4 (BLIVRE)');
    expect(find.text('Versículo copiado'), findsOneWidget);
  });

  testWidgets('TalkBack anuncia anotação e favorito', (t) async {
    final h = t.ensureSemantics();
    await openReader(t);
    await tapVerse(t, 'João 1:1 blivre');
    await t.tap(find.text('Favoritar'));
    await t.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp(r'Versículo 1: .*favorito')),
      findsOneWidget,
    );
    h.dispose();
  });

  testWidgets('lado a lado mostra o destaque nas duas colunas', (t) async {
    await openReader(t, prefs: {'reader.parallel': 'nbv'});
    await tapVerse(t, 'João 1:2 blivre');
    await t.tap(find.bySemanticsLabel('Amarelo'));
    await t.pumpAndSettle();
    final cells = t
        .widgetList<VerseText>(find.byType(VerseText))
        .where((w) => w.verse.verse == 2);
    expect(cells, hasLength(2));
    expect(cells.every((w) => w.highlightColor != null), isTrue);
  });

  testWidgets('anotação: tocar fora não fecha; voltar pergunta antes', (
    t,
  ) async {
    await openReader(t);
    await tapVerse(t, 'João 1:3 blivre');
    await t.tap(find.text('Anotar'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Texto importante');
    await t.pump();

    // Toque fora da janela: continua aberta.
    await t.tapAt(const Offset(5, 5));
    await t.pumpAndSettle();
    expect(find.text('Texto importante'), findsOneWidget);

    // Voltar do Android: pergunta; "Continuar editando" mantém o texto.
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Descartar a anotação?'), findsOneWidget);
    await t.tap(find.text('Continuar editando'));
    await t.pumpAndSettle();
    expect(find.text('Texto importante'), findsOneWidget);

    // "Descartar" fecha sem salvar.
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await t.tap(find.text('Descartar'));
    await t.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(verseText(t, 3).hasNote, isFalse);
  });

  test('bloco combinado 18-19 mostra marca feita no 19 (outra tradução)', () {
    final v = markedVerseText(
      verse: const Verse(18, 19, 'bloco'),
      fontSize: 20,
      background: ReaderBackground.sepia,
      marks: const VerseMarks(colors: {19: 2}, notes: {19}, favorites: {19}),
    );
    expect(v.highlightColor, highlightFill(2, ReaderBackground.sepia));
    expect(v.hasNote, isTrue);
    expect(v.isFavorite, isTrue);
  });
}
