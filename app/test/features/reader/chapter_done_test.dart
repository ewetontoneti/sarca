import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/reader/book_picker_screen.dart';
import 'package:sarca/app.dart';
import 'package:sarca/core/clock.dart';
import 'package:sarca/data/user/user_data_repository.dart';
import 'package:sarca/data/user/user_database.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fixed_clock.dart';

const _done = 'Concluí este capítulo';

/// Toca e deixa o banco terminar todas as etapas (vários timers de zero ms).
Future<void> tapAndFlush(WidgetTester t, Finder f) async {
  await t.tap(f);
  for (var i = 0; i < 5; i++) {
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 20));
  }
  await t.pumpAndSettle();
}

Future<UserDatabase> openReader(
  WidgetTester t, {
  Map<String, Object> prefs = const {},
  Future<void> Function(UserDataRepository repo)? seed,
}) async {
  final db = UserDatabase.forTesting(NativeDatabase.memory());
  addTearDown(db.close);
  // Desmonta a tela antes de fechar o banco: se o teste falhar, o
  // encerramento não trava esperando consultas abertas.
  addTearDown(() => t.pumpWidget(const SizedBox()));
  final clock = FixedClock(DateTime(2026, 12, 1, 10));
  if (seed != null) await seed(UserDataRepository(db, clock));
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        ...await testOverrides(prefs: prefs, userDb: db),
        clockProvider.overrideWithValue(clock),
      ],
      child: const SarcaApp(),
    ),
  );
  await t.pumpAndSettle();
  await t.tap(find.text('Bíblia'));
  await t.pumpAndSettle();
  return db;
}

void main() {
  testWidgets('concluir capítulo muda o botão, grava e mostra conquista', (
    t,
  ) async {
    final db = await openReader(t);
    await t.ensureVisible(find.text(_done));
    await tapAndFlush(t, find.text(_done));

    expect(find.text('Capítulo lido'), findsOneWidget);
    expect(find.text(_done), findsNothing);
    expect(find.text('Conquista: Primeiro capítulo'), findsOneWidget);
    final reads = await db.select(db.chapterReads).get();
    expect(reads.single.book, 43);
    expect(reads.single.chapter, 1);
    expect((await db.select(db.activityDays).get()).single.day, '2026-12-01');

    // Tocar de novo desmarca.
    await tapAndFlush(t, find.text('Capítulo lido'));
    expect(find.text(_done), findsOneWidget);
    expect(
      (await db.select(db.chapterReads).get()).single.deletedAt,
      isNotNull,
    );
  });

  testWidgets('capítulo lido aparece com ✓ no seletor; livro lido também', (
    t,
  ) async {
    final h = t.ensureSemantics();
    await openReader(
      t,
      seed: (r) async {
        await r.setChapterRead(43, 1, true);
        await r.setChapterRead(31, 1, true); // Obadias: livro inteiro
      },
    );
    await t.tap(find.text('João 1'));
    await t.pumpAndSettle();
    final books = find
        .descendant(
          of: find.byType(BookPickerScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await t.scrollUntilVisible(find.text('Obadias'), 300, scrollable: books);
    expect(find.bySemanticsLabel('Obadias, lido'), findsOneWidget);

    await t.scrollUntilVisible(find.text('João'), 300, scrollable: books);
    expect(find.bySemanticsLabel(RegExp(r'^João, lido')), findsNothing);
    await t.ensureVisible(find.text('João'));
    await t.pumpAndSettle();
    await t.tap(find.text('João'));
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel('1, lido'), findsOneWidget);
    expect(find.bySemanticsLabel('2, lido'), findsNothing);
    expect(find.byIcon(Icons.check), findsOneWidget);
    h.dispose();
  });

  testWidgets('lado a lado também tem o botão de concluir', (t) async {
    await openReader(t, prefs: {'reader.parallel': 'nbv'});
    await t.ensureVisible(find.text(_done));
    expect(find.text(_done), findsOneWidget);
  });

  testWidgets('modo culto não mostra o rodapé', (t) async {
    await openReader(t);
    await t.tap(find.byTooltip('Mais opções'));
    await t.pumpAndSettle();
    await t.tap(find.text('Modo culto'));
    await t.pumpAndSettle();
    expect(find.text(_done), findsNothing);
  });
}
