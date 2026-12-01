import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/reader/verse_list.dart';
import 'package:sarca/features/today/devotional_screen.dart';
import 'package:sarca/features/today/today_screen.dart';

import '../../helpers/fake_bible_repository.dart';
import '../../helpers/fixed_clock.dart';
import '../../helpers/user_app.dart';

// O conteúdo é o real (assets/content/pt): 25/12 tem devocional e o
// versículo do dia é Lc 2:11; 01/12 não tem devocional.
final natal = DateTime(2026, 12, 25, 9);

Future<void> openToday(WidgetTester t, DateTime now) async {
  await pumpUserApp(
    t,
    clock: FixedClock(now),
    repo: FakeBibleRepository(versesPerChapter: 40),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Hoje mostra saudação, versículo do dia e devocional', (t) async {
    await openToday(t, natal);
    expect(find.byType(TodayScreen), findsOneWidget);
    expect(find.text('Bom dia'), findsOneWidget);
    expect(find.text('Lucas 2:11 blivre'), findsOneWidget);
    expect(find.text('Lucas 2:11 · BLIVRE'), findsOneWidget);
    expect(find.text('Hoje nasceu o Salvador'), findsOneWidget);
  });

  testWidgets('saudação pela hora', (t) async {
    await openToday(t, DateTime(2026, 12, 25, 14));
    expect(find.text('Boa tarde'), findsOneWidget);
  });

  testWidgets('saudação à noite', (t) async {
    await openToday(t, DateTime(2026, 12, 25, 21));
    expect(find.text('Boa noite'), findsOneWidget);
  });

  testWidgets('dia sem devocional mostra o aviso', (t) async {
    await openToday(t, DateTime(2026, 12, 1, 9));
    expect(
      find.text('O devocional de hoje chega na próxima atualização.'),
      findsOneWidget,
    );
  });

  testWidgets('versículo do dia abre o leitor e a seta volta ao Hoje', (
    t,
  ) async {
    await openToday(t, natal);
    await t.tap(find.text('Lucas 2:11 blivre'));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(find.text('Lucas 2'), findsOneWidget);
    final v = t
        .widgetList<VerseText>(find.byType(VerseText))
        .where((w) => w.verse.verse == 11);
    expect(v, isNotEmpty);
    await t.tap(find.byTooltip('Voltar'));
    await t.pumpAndSettle();
    expect(find.byType(TodayScreen), findsOneWidget);
  });

  testWidgets('concluir devocional grava, conta o dia e vira "Lido hoje"', (
    t,
  ) async {
    await openToday(t, natal);
    await t.tap(find.text('Hoje nasceu o Salvador'));
    await t.pumpAndSettle();
    expect(find.byType(DevotionalScreen), findsOneWidget);
    expect(find.text('25 de dezembro'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Concluí o devocional'), 300);
    expect(find.text('Oração'), findsOneWidget);
    await tapAndFlush(t, find.text('Concluí o devocional'));
    expect(find.text('Devocional lido'), findsOneWidget);
    expect(find.text('Conquista: Primeiro capítulo'), findsNothing);

    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Lido hoje'), findsOneWidget);
    // Conta para a sequência.
    expect(find.text('1 dia seguido'), findsOneWidget);
  });

  testWidgets('sem plano: "Escolha um plano"; com plano: "Dia 1 de 31"', (
    t,
  ) async {
    await openToday(t, natal);
    await t.scrollUntilVisible(find.text('Escolha um plano de leitura'), 300);
    expect(find.text('Escolha um plano de leitura'), findsOneWidget);
  });

  testWidgets('plano ativo aparece no Hoje', (t) async {
    await pumpUserApp(
      t,
      clock: FixedClock(natal),
      repo: FakeBibleRepository(versesPerChapter: 40),
      seed: (r) => r.startPlan('psalmsProverbs31', '2026-12-25'),
    );
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Dia 1 de 31'), 300);
    expect(find.text('Salmos e Provérbios em 31 dias'), findsOneWidget);
    expect(find.text('Ler o dia 1'), findsOneWidget);
  });
}
