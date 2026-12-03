import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/data/prayer/prayer_database.dart';
import 'package:sarca/data/user/user_database.dart';

import '../helpers/fixed_clock.dart';

void main() {
  late PrayerDatabase db;
  late PrayerRepository repo;
  late FixedClock clock;

  setUp(() {
    db = PrayerDatabase.forTesting(NativeDatabase.memory());
    clock = FixedClock(DateTime.utc(2026, 12, 1, 12));
    repo = PrayerRepository(db, clock);
  });
  tearDown(() => db.close());

  test('diário fica fora do banco do usuário (que vai no backup)', () async {
    final user = UserDatabase.forTesting(NativeDatabase.memory());
    addTearDown(user.close);
    expect(
      user.allTables.map((t) => t.actualTableName),
      isNot(contains('prayer_requests')),
    );
    expect(db.prayerRequests.actualTableName, 'prayer_requests');
  });

  test('criar e editar um pedido', () async {
    final id = await repo.addPrayer('Saúde da mãe', 'Exame na sexta');
    var list = await repo.watchPrayers().first;
    expect(list.single.id, id);
    expect(list.single.title, 'Saúde da mãe');
    expect(list.single.body, 'Exame na sexta');
    expect(list.single.answeredAt, isNull);

    clock.value = DateTime.utc(2026, 12, 2, 12);
    await repo.updatePrayer(id, title: 'Saúde da minha mãe');
    list = await repo.watchPrayers().first;
    expect(list.single.title, 'Saúde da minha mãe');
    expect(list.single.body, 'Exame na sexta');
    expect(
      list.single.updatedAt,
      DateTime.utc(2026, 12, 2, 12).millisecondsSinceEpoch,
    );
  });

  test('marcar respondido com nota e desmarcar', () async {
    final id = await repo.addPrayer('Emprego', '');
    await repo.markAnswered(id, 'Fui chamado!');
    var row = (await repo.watchPrayers().first).single;
    expect(
      row.answeredAt,
      DateTime.utc(2026, 12, 1, 12).millisecondsSinceEpoch,
    );
    expect(row.answerNote, 'Fui chamado!');

    await repo.unmarkAnswered(id);
    row = (await repo.watchPrayers().first).single;
    expect(row.answeredAt, isNull);
    expect(row.answerNote, isNull);
  });

  test('apagar some da lista mas fica com deletedAt', () async {
    final id = await repo.addPrayer('Viagem', '');
    await repo.deletePrayer(id);
    expect(await repo.watchPrayers().first, isEmpty);
    final raw = await db.select(db.prayerRequests).getSingle();
    expect(raw.deletedAt, isNotNull);
  });

  test('mais recente primeiro', () async {
    await repo.addPrayer('Primeiro', '');
    clock.value = DateTime.utc(2026, 12, 3);
    await repo.addPrayer('Segundo', '');
    final list = await repo.watchPrayers().first;
    expect(list.map((p) => p.title), ['Segundo', 'Primeiro']);
  });
}
