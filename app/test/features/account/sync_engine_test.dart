import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/data/user/user_data_repository.dart';
import 'package:sarca/data/user/user_database.dart';
import 'package:sarca/features/account/cloud_port.dart';
import 'package:sarca/features/account/sync_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_cloud.dart';
import '../../helpers/fixed_clock.dart';

/// Um aparelho: banco próprio, preferências próprias, relógio próprio.
class Device {
  Device(this.cloud, this.prefs, DateTime now, {String prefix = ''})
    : clock = FixedClock(now),
      db = UserDatabase.forTesting(NativeDatabase.memory()) {
    repo = UserDataRepository(db, clock);
    engine = SyncEngine(db, cloud, prefs, clock, prefsPrefix: prefix);
  }
  final CloudPort cloud;
  final SharedPreferences prefs;
  final FixedClock clock;
  final UserDatabase db;
  late final UserDataRepository repo;
  late final SyncEngine engine;

  void tick([Duration d = const Duration(minutes: 1)]) =>
      clock.value = clock.value.add(d);

  Future<Map<int, int>> colors(int book, int chapter) async =>
      (await repo.watchChapterMarks(book, chapter).first).colors;
}

const jo316 = (book: 43, chapter: 3, verse: 16);
const jo317 = (book: 43, chapter: 3, verse: 17);

void main() {
  late FakeCloud cloud;
  late Device a;
  late Device b;

  Future<SharedPreferences> freshPrefs() async {
    SharedPreferences.setMockInitialValues({});
    return SharedPreferences.getInstance();
  }

  setUp(() async {
    cloud = FakeCloud();
    // Cada aparelho tem as suas preferências: o mock é global, então o B
    // guarda os cursores com outro prefixo.
    final prefs = await freshPrefs();
    a = Device(cloud, prefs, DateTime.utc(2026, 12, 1, 12));
    b = Device(cloud, prefs, DateTime.utc(2026, 12, 1, 12), prefix: 'b.');
  });
  tearDown(() async {
    await a.db.close();
    await b.db.close();
  });

  test('primeira sincronização sobe tudo o que há no aparelho', () async {
    await a.repo.setHighlight(jo316, 1);
    await a.repo.saveNote(jo317, 'nota');
    await a.repo.setChapterRead(43, 3, true);
    final r = await a.engine.run();
    expect(r.pushed, 3);
    expect(
      cloud.records.keys,
      containsAll(['highlight|43:3:16', 'note|43:3:17', 'chapter_read|43:3']),
    );
  });

  test(
    'mesmo versículo em dois aparelhos: fica a cor mais recente, sem erro de índice único',
    () async {
      await a.repo.setHighlight(jo316, 0); // amarelo no A
      b.tick();
      await b.repo.setHighlight(jo316, 2); // verde no B, depois
      await a.engine.run();
      await b.engine.run();
      await a.engine.run();
      expect(await a.colors(43, 3), {16: 2});
      expect(await b.colors(43, 3), {16: 2});
      expect(await a.db.select(a.db.highlights).get(), hasLength(1));
    },
  );

  test('empate de updated_at não regrava nem volta a subir', () async {
    await a.repo.setHighlight(jo316, 1);
    await a.engine.run();
    final stamp = cloud.records['highlight|43:3:16']!.serverAt;
    final rb = await b.engine.run();
    expect(rb.pulled, 1);
    expect(rb.pushed, 0, reason: 'o que veio da nuvem não volta para ela');
    final ra = await a.engine.run();
    expect(
      ra.pushed,
      0,
      reason: 'A recebe o próprio registro, mas não reenvia',
    );
    expect(cloud.records['highlight|43:3:16']!.serverAt, stamp);
  });

  test(
    'dia de atividade em dois aparelhos: kinds = união e a sequência não cai',
    () async {
      await a.repo.addActivity('2026-11-30', 'chapter');
      await a.repo.addActivity('2026-12-01', 'chapter');
      b.tick();
      await b.repo.addActivity('2026-12-01', 'devotional');
      await a.engine.run();
      await b.engine.run();
      await a.engine.run();
      for (final d in [a, b]) {
        final row = await (d.db.select(
          d.db.activityDays,
        )..where((t) => t.day.equals('2026-12-01'))).getSingle();
        expect(row.kinds.split(',').toSet(), {'chapter', 'devotional'});
        expect(
          await d.repo.watchActiveDays().first,
          containsAll(['2026-11-30', '2026-12-01']),
        );
      }
      final cloudDay = cloud.records['activity_day|2026-12-01']!;
      expect((cloudDay.data['kinds'] as String).split(',').toSet(), {
        'chapter',
        'devotional',
      });
    },
  );

  test('apagar um destaque no A some no B (deleted_at viaja)', () async {
    await a.repo.setHighlight(jo316, 1);
    await a.engine.run();
    await b.engine.run();
    expect(await b.colors(43, 3), {16: 1});
    a.tick();
    await a.repo.removeHighlight(jo316);
    await a.engine.run();
    await b.engine.run();
    expect(await b.colors(43, 3), isEmpty);
  });

  test(
    'push falha no meio: nada é dado como enviado e a próxima rodada reenvia',
    () async {
      await a.repo.setHighlight(jo316, 1);
      await a.repo.setHighlight(jo317, 2);
      await a.repo.setChapterRead(43, 3, true);
      cloud.failPushAfter = 1;
      await expectLater(a.engine.run(), throwsA(isA<CloudOffline>()));
      expect(cloud.records, hasLength(1));
      final r = await a.engine.run();
      // O que chegou na nuvem volta no pull; os outros 2 são reenviados.
      expect(r.pushed, 2);
      expect(cloud.records, hasLength(3));
    },
  );

  test('sem internet: o aparelho guarda tudo e envia na próxima vez', () async {
    cloud.offline = true;
    await a.repo.setHighlight(jo316, 1);
    await expectLater(a.engine.run(), throwsA(isA<CloudOffline>()));
    expect(await a.colors(43, 3), {16: 1});
    cloud.offline = false;
    expect((await a.engine.run()).pushed, 1);
  });

  test(
    'pull usa server_at: registro com updated_at "no passado" ainda chega',
    () async {
      await a.repo.setHighlight(jo316, 1);
      await a.engine.run();
      // B com o relógio atrasado um dia marca outro versículo depois.
      b.clock.value = DateTime.utc(2026, 11, 30);
      await b.engine.run();
      await b.repo.setHighlight(jo317, 4);
      await b.engine.run();
      await a.engine.run();
      expect(await a.colors(43, 3), {16: 1, 17: 4});
    },
  );

  test('relógio adiantado em outro aparelho não impede o meu envio', () async {
    b.clock.value = DateTime.utc(2027, 1, 1); // B um mês adiantado
    await b.repo.setHighlight(jo317, 3);
    await b.engine.run();
    await a.engine.run();
    await a.repo.setHighlight(jo316, 1); // A com a hora certa, depois
    expect((await a.engine.run()).pushed, 1);
    expect(cloud.records.keys, contains('highlight|43:3:16'));
  });

  test(
    'nuvem vazia depois de excluir a conta recebe a cópia do aparelho ao entrar de novo',
    () async {
      await a.repo.setHighlight(jo316, 1);
      await a.repo.setChapterRead(43, 3, true);
      await a.engine.run();
      await cloud.deleteAccount();
      await a.engine.reset();
      final r = await a.engine.run();
      expect(r.pushed, 2);
      expect(cloud.records, hasLength(2));
    },
  );

  test(
    'plano e dias do plano chegam ao outro aparelho com o mesmo id de inscrição',
    () async {
      final id = await a.repo.startPlan('gospels30', '2026-12-01');
      await a.repo.setPlanDayDone(id, 1, true);
      await a.repo.setPlanDayDone(id, 2, true);
      await a.engine.run();
      await b.engine.run();
      final enrollments = await b.repo.watchActiveEnrollments().first;
      expect(enrollments.map((e) => e.id), [id]);
      expect(await b.repo.watchPlanDaysDone(id).first, {1, 2});
    },
  );

  test('consentimento sobe uma vez', () async {
    await a.prefs.setInt('consent.version', 1);
    await a.prefs.setString('consent.at', '2026-12-01T12:00:00.000Z');
    expect((await a.engine.run()).pushed, 1);
    expect(cloud.records.keys, contains('consent|v1'));
    expect((await a.engine.run()).pushed, 0);
  });

  test('várias páginas de pull chegam todas', () async {
    cloud.pageSize = 2;
    for (var v = 1; v <= 5; v++) {
      await a.repo.setHighlight((book: 1, chapter: 1, verse: v), 1);
    }
    await a.engine.run();
    final r = await b.engine.run();
    expect(r.pulled, 5);
    expect((await b.colors(1, 1)).length, 5);
  });

  test(
    'conta excluída fora deste aparelho: ao entrar de novo, tudo sobe para a conta nova',
    () async {
      await a.repo.setHighlight(jo316, 2);
      final u1 = SyncEngine(a.db, cloud, a.prefs, a.clock, userId: 'u1');
      expect((await u1.run()).pushed, greaterThan(0));
      cloud.records.clear(); // excluída pelo outro celular ou por e-mail
      final u2 = SyncEngine(a.db, cloud, a.prefs, a.clock, userId: 'u2');
      await u2.run();
      expect(cloud.records.keys, contains('highlight|43:3:16'));
    },
  );

  test(
    'sair no meio de um envio não faz a próxima conta deixar de receber a cópia',
    () async {
      await a.repo.setHighlight(jo316, 2);
      final u1 = SyncEngine(a.db, cloud, a.prefs, a.clock, userId: 'u1');
      await u1.run();
      await u1.reset(); // saiu...
      await u1
          .run(); // ...e um envio antigo terminou depois, regravando o estado
      cloud.records.clear();
      final u2 = SyncEngine(a.db, cloud, a.prefs, a.clock, userId: 'u2');
      await u2.run();
      expect(cloud.records.keys, contains('highlight|43:3:16'));
    },
  );

  test(
    'restauração grande: registros com o mesmo carimbo na virada da página não se perdem',
    () async {
      cloud.sameStampPerPush = true;
      for (var v = 1; v <= 5; v++) {
        await a.repo.setHighlight((book: 43, chapter: 3, verse: v), 2);
      }
      await a.engine.run();
      cloud.pageSize = 2;
      await b.engine.run();
      expect((await b.colors(43, 3)).length, 5);
    },
  );

  test(
    'gravação de outro aparelho com carimbo um pouco mais antigo ainda chega',
    () async {
      await a.repo.setHighlight(jo316, 2);
      await a.engine.run();
      await b.engine.run();
      a.tick();
      await a.repo.setHighlight(jo317, 3);
      await a.engine.run();
      // O envio de A terminou depois, mas com carimbo de antes do que B já viu.
      final r = cloud.records['highlight|43:3:17']!;
      final earlier = cloud.records['highlight|43:3:16']!.serverAt!.subtract(
        const Duration(microseconds: 1),
      );
      cloud.records['highlight|43:3:17'] = r.withServerAt(earlier);
      await b.engine.run();
      expect((await b.colors(43, 3))[17], 3);
    },
  );

  test(
    'mesmo plano começado nos dois aparelhos: fica uma inscrição, com os dias dos dois',
    () async {
      final e1 = await a.repo.startPlan('p1', '2026-11-01');
      await a.repo.setPlanDayDone(e1, 1, true);
      await a.engine.run();
      b.tick(const Duration(days: 1)); // celular novo, plano começado de novo
      final e2 = await b.repo.startPlan('p1', '2026-12-02');
      await b.repo.setPlanDayDone(e2, 2, true);
      await b.engine.run();
      await a.engine.run();
      for (final d in [a, b]) {
        final active = await d.repo.watchActiveEnrollments().first;
        expect(active.map((e) => e.id), [
          e1,
        ], reason: 'aparelho ${d == a ? 'A' : 'B'}');
        final days =
            await (d.db.select(d.db.planDayCompletions)..where(
                  (c) => c.enrollmentId.equals(e1) & c.deletedAt.isNull(),
                ))
                .get();
        expect(days.map((c) => c.day).toSet(), {1, 2});
      }
    },
  );
}
