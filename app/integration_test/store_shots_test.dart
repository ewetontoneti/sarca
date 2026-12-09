// Fotos das telas para a ficha da Play Store. Roda num celular virtual no
// GitHub (.github/workflows/telas-loja.yml), com o app de verdade (Bíblia,
// fontes e emojis reais) e dados de exemplo. Não faz parte da suíte comum.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sarca/app.dart';
import 'package:sarca/core/clock.dart';
import 'package:sarca/core/progress/day_key.dart';
import 'package:sarca/core/router.dart';
import 'package:sarca/data/user/user_data_repository.dart';
import 'package:sarca/features/account/account_providers.dart';
import 'package:sarca/core/bible/chapter_nav.dart';
import 'package:sarca/features/notifications/notifier_port.dart';
import 'package:sarca/features/settings/reader_settings.dart';
import 'package:sarca/features/supporter/supporter.dart';
import 'package:sarca/features/supporter/supporter_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import '../test/helpers/fake_auth.dart';
import '../test/helpers/fake_billing.dart';
import '../test/helpers/fake_cloud.dart';
import '../test/helpers/fake_notifier.dart';
import '../test/helpers/fixed_clock.dart';

late final IntegrationTestWidgetsFlutterBinding binding;

/// Quinta de manhã: dia com devocional e versículo do dia bonitos.
final hoje = DateTime(2026, 12, 3, 8, 30);

/// Deixa a tela assentar sem exigir que tudo pare (há telas com animação).
Future<void> settle(WidgetTester t, [int ms = 2500]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> shot(WidgetTester t, String name) async {
  await settle(t);
  await binding.takeScreenshot(name);
}

void main() {
  binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('telas da loja', (t) async {
    tzdata.initializeTimeZones();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await prefs.setBool('welcome.done', true);
    await prefs.setInt('consent.version', 1);
    await prefs.setInt('reader.lastBook', 43);
    await prefs.setInt('reader.lastChapter', 3);
    await prefs.setDouble('reader.fontSize', 22);

    final billing = FakeBilling(
      current: Supporter(active: true, expiresAt: DateTime.utc(2099)),
    );
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        clockProvider.overrideWithValue(FixedClock(hoje)),
        authProvider.overrideWithValue(
          FakeAuth(
            signedIn: (id: 'u1', email: 'maria.souza@gmail.com', name: 'Maria'),
          ),
        ),
        cloudProvider.overrideWithValue(FakeCloud()),
        notifierProvider.overrideWithValue(FakeNotifier()),
        billingProvider.overrideWithValue(billing),
      ],
    );
    addTearDown(container.dispose);

    // Dados de exemplo: 12 dias seguidos, plano de 1 ano no dia 34,
    // capítulos lidos e alguns destaques.
    final repo = await container.read(userDataRepositoryProvider.future);
    for (var d = 11; d >= 0; d--) {
      final day = dayKey(hoje.subtract(Duration(days: d)));
      await repo.addActivity(day, 'chapter');
      if (d > 0) await repo.addActivity(day, 'devotional');
    }
    final plan = await repo.startPlan(
      'bibleYear',
      dayKey(hoje.subtract(const Duration(days: 33))),
    );
    for (var d = 1; d <= 33; d++) {
      await repo.setPlanDayDone(plan, d, true);
    }
    for (var c = 1; c <= 3; c++) {
      await repo.setChapterRead(43, c, true);
    }
    for (var c = 1; c <= 23; c++) {
      await repo.setChapterRead(19, c, true);
    }
    await repo.setHighlight((book: 43, chapter: 3, verse: 16), 2);
    await repo.setHighlight((book: 43, chapter: 3, verse: 17), 2);
    await repo.setHighlight((book: 19, chapter: 23, verse: 1), 1);

    await t.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SarcaApp()),
    );
    await settle(t, 4000);
    await binding.convertFlutterSurfaceToImage();
    final router = container.read(routerProvider);

    Future<void> go(String route) async {
      router.go(route);
      await settle(t);
    }

    // 1. Hoje (sem propaganda).
    await go('/hoje');
    await shot(t, '01-hoje');

    // 4. Bíblia em João 3 (sem internet).
    await go('/biblia');
    await shot(t, '04-biblia');

    // 8. Imagem do versículo para o WhatsApp.
    try {
      await t.tap(find.textContaining('Nicodemos').first);
      await settle(t);
      final share = find.text('Compartilhar imagem');
      await t.ensureVisible(share);
      await t.tap(share);
      await shot(t, '08-imagem');
    } catch (e) {
      // ignore: avoid_print
      print('foto 08 não saiu: $e');
    }
    await t.tapAt(const Offset(20, 60)); // fecha a folha
    await settle(t);

    // 5. Devocional do dia.
    await go('/hoje/devocional');
    await shot(t, '05-devocional');

    // 6. Planos.
    await go('/planos');
    await shot(t, '06-planos');

    // 7. Conta: progresso guardado na nuvem.
    await go('/eu/conta');
    final syncNow = find.text('Sincronizar agora');
    if (syncNow.evaluate().isNotEmpty) await t.tap(syncNow);
    await shot(t, '07-conta');

    // 3. Letra grande no modo culto, no Salmo 23.
    container
        .read(readerSettingsProvider.notifier)
        .setLastPosition(const ChapterPos(19, 23));
    container.read(readerSettingsProvider.notifier).setFontSize(34);
    await go('/culto');
    await shot(t, '03-culto');

    // 9. Tela do Apoiador com os planos (foto para a revisão da Apple).
    billing.emit(Supporter.none);
    await go('/apoiador');
    await shot(t, '09-apoiador');
  });
}
