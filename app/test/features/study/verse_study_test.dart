import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/app.dart';
import 'package:sarca/core/bible/bible_ref.dart';
import 'package:sarca/data/content/content_repository.dart';
import 'package:sarca/data/user/user_database.dart';
import 'package:sarca/features/settings/reader_settings.dart';
import 'package:sarca/features/supporter/supporter.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_bible_repository.dart';
import '../../helpers/fake_billing.dart';

FakeBilling supporter() => FakeBilling(
  current: Supporter(active: true, expiresAt: DateTime.utc(2099)),
);

/// Abre o leitor em João 3 e toca no versículo [verse].
Future<FakeBibleRepository> openVerse(
  WidgetTester t,
  int verse, {
  FakeBilling? billing,
  Map<String, List<BibleRef>> refs = const {},
  bool failCrossRefs = false,
}) async {
  final repo = FakeBibleRepository(versesPerChapter: 40)
    ..crossRefMap.addAll(refs)
    ..failCrossRefs = failCrossRefs;
  final db = UserDatabase.forTesting(NativeDatabase.memory());
  addTearDown(db.close);
  // Desmonta a tela antes de fechar o banco: se o teste falhar, o
  // encerramento não trava esperando consultas abertas.
  addTearDown(() => t.pumpWidget(const SizedBox()));
  await t.pumpWidget(
    ProviderScope(
      overrides: await testOverrides(
        repo: repo,
        userDb: db,
        billing: billing,
        prefs: {'reader.lastBook': 43, 'reader.lastChapter': 3},
      ),
      child: const SarcaApp(),
    ),
  );
  await t.pumpAndSettle();
  await t.tap(find.text('Bíblia'));
  await t.pumpAndSettle();
  final f = find.textContaining('João 3:$verse blivre');
  await t.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).last);
  await t.tap(f.first);
  await t.pumpAndSettle();
  return repo;
}

/// Rola a folha de estudo até [f] aparecer.
Future<void> scrollSheet(WidgetTester t, Finder f) =>
    t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).last);

Future<void> tapStudy(WidgetTester t) async {
  final f = find.text('Estudar este versículo');
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  final content = ContentRepository((k) async => File(k).readAsString());

  test('nota de contexto por versículo', () async {
    expect(await content.contextNote(43, 3, 16), isNotNull);
    expect(await content.contextNote(43, 3, 2), isNull);
  });

  testWidgets('sem Apoiador: item com cadeado abre a oferta', (t) async {
    await openVerse(t, 16, billing: FakeBilling());
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Estudar este versículo'),
        matching: find.byIcon(Icons.lock_outline),
      ),
      findsOneWidget,
    );
    await tapStudy(t);
    expect(find.text('Seja Apoiador'), findsOneWidget);
  });

  testWidgets('estudo que falha para de girar e avisa', (t) async {
    await openVerse(t, 16, billing: supporter(), failCrossRefs: true);
    await tapStudy(t);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Não foi possível carregar o estudo agora.'), findsOneWidget);
  });

  testWidgets('Apoiador vê contexto e "Veja também" com o texto', (t) async {
    await openVerse(
      t,
      16,
      billing: supporter(),
      refs: {
        '43 3 16': [const BibleRef(45, 5, 8, 8), const BibleRef(62, 4, 9, 10)],
      },
    );
    await tapStudy(t);
    expect(find.text('Contexto'), findsOneWidget);
    await scrollSheet(t, find.text('Veja também'));
    expect(find.text('Veja também'), findsOneWidget);
    await scrollSheet(t, find.textContaining('Romanos 5:8 blivre'));
    expect(find.text('Romanos 5:8'), findsOneWidget);
    expect(find.textContaining('Romanos 5:8 blivre'), findsOneWidget);
    await scrollSheet(t, find.text('1 João 4:9-10'));
    expect(find.text('1 João 4:9-10'), findsOneWidget);
  });

  testWidgets('sem nota e sem referências: aviso', (t) async {
    await openVerse(t, 2, billing: supporter());
    await tapStudy(t);
    expect(find.text('Contexto'), findsNothing);
    expect(
      find.text('Nenhuma referência para este versículo.'),
      findsOneWidget,
    );
  });

  testWidgets('mais de 20 referências: "Ver mais"', (t) async {
    await openVerse(
      t,
      2,
      billing: supporter(),
      refs: {
        '43 3 2': [for (var c = 1; c <= 25; c++) BibleRef(19, c, 1, 1)],
      },
    );
    await tapStudy(t);
    final more = find.text('Ver mais');
    await t.scrollUntilVisible(
      more,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Salmos 21:1', skipOffstage: false), findsNothing);
    await t.tap(more);
    await t.pumpAndSettle();
    expect(find.text('Salmos 25:1', skipOffstage: false), findsOneWidget);
  });

  testWidgets('tocar numa referência leva o leitor até ela', (t) async {
    await openVerse(
      t,
      16,
      billing: supporter(),
      refs: {
        '43 3 16': [const BibleRef(45, 5, 8, 8)],
      },
    );
    await tapStudy(t);
    await scrollSheet(t, find.text('Romanos 5:8'));
    await t.tap(find.text('Romanos 5:8'));
    await t.pumpAndSettle();
    final c = ProviderScope.containerOf(t.element(find.byType(Scaffold).first));
    final pos = c.read(readerSettingsProvider).lastPosition;
    expect((pos.book, pos.chapter), (45, 5));
  });
}
