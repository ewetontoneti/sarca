import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/app.dart';
import 'package:sarca/core/clock.dart';
import 'package:sarca/data/prayer/prayer_database.dart';
import 'package:sarca/data/user/user_data_repository.dart';
import 'package:sarca/data/user/user_database.dart';

import 'app_harness.dart';
import 'fake_auth.dart';
import 'fake_bible_repository.dart';
import 'fake_billing.dart';
import 'fake_cloud.dart';
import 'fake_review.dart';
import 'fake_home_widget.dart';
import 'fake_notifier.dart';
import 'fake_share_service.dart';
import 'fake_speaker.dart';
import 'fixed_clock.dart';

/// Hoje nos testes: terça, 1º/12/2026, 10h.
final kTestNow = DateTime(2026, 12, 1, 10);

/// Monta o app com um banco do usuário em memória, já preenchido por [seed].
Future<UserDatabase> pumpUserApp(
  WidgetTester t, {
  Map<String, Object> prefs = const {},
  Future<void> Function(UserDataRepository repo)? seed,
  Future<void> Function(PrayerRepository repo)? seedPrayers,
  FixedClock? clock,
  FakeBibleRepository? repo,
  FakeSpeaker? speaker,
  FakeNotifier? notifier,
  FakeHomeWidget? homeWidget,
  FakeShareService? share,
  Future<bool> Function(Uri)? launcher,
  FakeBilling? billing,
  Set<String> withoutDevotionals = const {},
  FakeAuth? auth,
  FakeCloud? cloud,
  FakeReview? review,
  bool welcomeDone = true,
}) async {
  final db = UserDatabase.forTesting(NativeDatabase.memory());
  addTearDown(db.close);
  // Desmonta a tela antes de fechar o banco: se o teste falhar, o
  // encerramento não trava esperando consultas abertas.
  addTearDown(() => t.pumpWidget(const SizedBox()));
  clock ??= FixedClock(kTestNow);
  if (seed != null) await seed(UserDataRepository(db, clock));
  final prayerDb = PrayerDatabase.forTesting(NativeDatabase.memory());
  addTearDown(prayerDb.close);
  if (seedPrayers != null) {
    await seedPrayers(PrayerRepository(prayerDb, clock));
  }
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        ...await testOverrides(
          repo: repo,
          prefs: prefs,
          userDb: db,
          prayerDb: prayerDb,
          speaker: speaker,
          notifier: notifier,
          homeWidget: homeWidget,
          share: share,
          launcher: launcher,
          billing: billing,
          withoutDevotionals: withoutDevotionals,
          auth: auth,
          cloud: cloud,
          review: review,
          welcomeDone: welcomeDone,
        ),
        clockProvider.overrideWithValue(clock),
      ],
      child: const SarcaApp(),
    ),
  );
  await t.pumpAndSettle();
  return db;
}

/// Toca e deixa o banco terminar todas as etapas no relógio falso.
Future<void> tapAndFlush(WidgetTester t, Finder f) async {
  await t.tap(f);
  for (var i = 0; i < 5; i++) {
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 20));
  }
  await t.pumpAndSettle();
}
