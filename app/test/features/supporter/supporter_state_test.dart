import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/clock.dart';
import 'package:sarca/features/account/account_providers.dart';
import 'package:sarca/features/settings/reader_settings.dart';
import 'package:sarca/features/supporter/billing_port.dart';
import 'package:sarca/features/supporter/supporter.dart';
import 'package:sarca/features/supporter/supporter_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_auth.dart';
import '../../helpers/fake_billing.dart';
import '../../helpers/fixed_clock.dart';

void main() {
  final today = DateTime(2026, 12, 2, 10);

  Future<(ProviderContainer, SharedPreferences)> make(
    FakeBilling billing, {
    Map<String, Object> prefs = const {},
    FixedClock? clock,
    FakeAuth? auth,
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    final sp = await SharedPreferences.getInstance();
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        billingProvider.overrideWithValue(billing),
        clockProvider.overrideWithValue(clock ?? FixedClock(today)),
        if (auth != null) authProvider.overrideWithValue(auth),
      ],
    );
    addTearDown(c.dispose);
    return (c, sp);
  }

  test('conta de revisão da Play abre os extras sem compra', () async {
    final auth = FakeAuth(
      signedIn: (id: 'r1', email: 'revisao@x.com', name: null),
    )..reviewer = true;
    final (c, _) = await make(FakeBilling(), auth: auth);
    c.listen(cloudUserProvider, (_, _) {});
    await c.read(cloudUserProvider.future);
    expect(c.read(isSupporterProvider), isTrue);
  });

  test('conta comum não abre os extras', () async {
    final auth = FakeAuth(
      signedIn: (id: 'u1', email: 'ana@gmail.com', name: null),
    );
    final (c, _) = await make(FakeBilling(), auth: auth);
    c.listen(cloudUserProvider, (_, _) {});
    await c.read(cloudUserProvider.future);
    expect(c.read(isSupporterProvider), isFalse);
  });

  test('começa sem Apoiador', () async {
    final (c, _) = await make(FakeBilling());
    expect(c.read(supporterProvider).active, isFalse);
    expect(c.read(isSupporterProvider), isFalse);
  });

  test('loja diz ativo → active true e guarda cópia', () async {
    final billing = FakeBilling(
      current: Supporter(
        active: true,
        willRenew: true,
        expiresAt: DateTime.utc(2027, 3, 12),
      ),
    );
    final (c, sp) = await make(billing);
    await c.read(supporterProvider.notifier).refresh();
    expect(c.read(supporterProvider).active, isTrue);
    final cache = jsonDecode(sp.getString('supporter.cache')!) as Map;
    expect(cache['active'], isTrue);
  });

  test('sem internet usa a cópia até vencer', () async {
    final tomorrow = today.add(const Duration(days: 1)).toUtc();
    final cached = Supporter(active: true, expiresAt: tomorrow);
    final billing = FakeBilling()..throwOnStatus = true;
    final clock = FixedClock(today);
    final (c, _) = await make(
      billing,
      prefs: {'supporter.cache': jsonEncode(cached.toJson())},
      clock: clock,
    );
    await c.read(supporterProvider.notifier).refresh();
    final s = c.read(supporterProvider);
    expect(s.active, isTrue);
    expect(isSupporter(s, today), isTrue);
    expect(isSupporter(s, today.add(const Duration(days: 2))), isFalse);
  });

  test('vitalício offline nunca vence', () async {
    const cached = Supporter(active: true, lifetime: true);
    final billing = FakeBilling()..throwOnStatus = true;
    final (c, _) = await make(
      billing,
      prefs: {'supporter.cache': jsonEncode(cached.toJson())},
    );
    await c.read(supporterProvider.notifier).refresh();
    final s = c.read(supporterProvider);
    expect(isSupporter(s, DateTime(2036, 12, 2)), isTrue);
  });

  test('cópia corrompida não trava: começa sem Apoiador', () async {
    final (c, _) = await make(
      FakeBilling()..throwOnStatus = true,
      prefs: {'supporter.cache': '{quebrado'},
    );
    await c.read(supporterProvider.notifier).refresh();
    expect(c.read(supporterProvider).active, isFalse);
  });

  test('NoStoreBilling não trava', () async {
    const b = NoStoreBilling();
    expect(await b.buy(SupporterPlan.annual), PurchaseOutcome.unavailable);
    expect(await b.offers(), isEmpty);
    expect((await b.status()).active, isFalse);
    await expectLater(b.restore(), throwsA(isA<StoreUnavailable>()));
  });

  test('restaurar: resultado diz se achou, se não achou ou se a loja '
      'não respondeu', () async {
    final billing = FakeBilling();
    final (c, _) = await make(billing);
    final n = c.read(supporterProvider.notifier);
    expect(await n.restore(), RestoreOutcome.none);
    billing.throwOnRestore = true;
    expect(await n.restore(), RestoreOutcome.unavailable);
    billing
      ..throwOnRestore = false
      ..restored = const Supporter(active: true, lifetime: true);
    expect(await n.restore(), RestoreOutcome.restored);
  });

  test('"já comprado" na loja: restaura e vale como compra', () async {
    final billing = FakeBilling(nextOutcome: PurchaseOutcome.alreadyOwned)
      ..restored = const Supporter(active: true, lifetime: true);
    final (c, _) = await make(billing);
    final out = await c
        .read(supporterProvider.notifier)
        .buy(SupporterPlan.lifetime);
    expect(out, PurchaseOutcome.success);
    expect(billing.restoreCalls, 1);
    expect(c.read(isSupporterProvider), isTrue);
  });

  test('"já comprado" mas a loja não confirma: falha', () async {
    final billing = FakeBilling(nextOutcome: PurchaseOutcome.alreadyOwned);
    final (c, _) = await make(billing);
    final out = await c
        .read(supporterProvider.notifier)
        .buy(SupporterPlan.lifetime);
    expect(out, PurchaseOutcome.failed);
  });

  test('compra bem-sucedida atualiza o estado', () async {
    final billing = FakeBilling();
    final (c, _) = await make(billing);
    final out = await c
        .read(supporterProvider.notifier)
        .buy(SupporterPlan.annual);
    expect(out, PurchaseOutcome.success);
    expect(c.read(supporterProvider).active, isTrue);
    expect(billing.bought, [SupporterPlan.annual]);
  });

  test('compra cancelada não muda nada', () async {
    final billing = FakeBilling(nextOutcome: PurchaseOutcome.cancelled);
    final (c, _) = await make(billing);
    final out = await c
        .read(supporterProvider.notifier)
        .buy(SupporterPlan.monthly);
    expect(out, PurchaseOutcome.cancelled);
    expect(c.read(supporterProvider).active, isFalse);
  });

  test('restaurar consulta a loja e atualiza', () async {
    final billing = FakeBilling(
      current: const Supporter(active: true, lifetime: true),
    );
    final (c, _) = await make(billing);
    await c.read(supporterProvider.notifier).restore();
    expect(billing.restoreCalls, 1);
    expect(c.read(isSupporterProvider), isTrue);
  });

  test('mudança avisada pela loja chega ao estado', () async {
    final billing = FakeBilling(
      current: Supporter(active: true, expiresAt: DateTime.utc(2099)),
    );
    final (c, _) = await make(billing);
    await c.read(supporterProvider.notifier).refresh();
    expect(c.read(isSupporterProvider), isTrue);
    billing.emit(Supporter.none);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(isSupporterProvider), isFalse);
  });
}
