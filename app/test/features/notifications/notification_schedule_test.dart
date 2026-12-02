import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/notifications/notification_schedule.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test('nextOccurrences: 7h, agora 06:59 → começa hoje; agora 07:00 → começa '
      'amanhã', () {
    final sp = tz.getLocation('America/Sao_Paulo');
    final a = nextOccurrences(tz.TZDateTime(sp, 2026, 12, 2, 6, 59), 420);
    expect(a, hasLength(30));
    expect(a.first, tz.TZDateTime(sp, 2026, 12, 2, 7));
    final b = nextOccurrences(tz.TZDateTime(sp, 2026, 12, 2, 7), 420);
    expect(b.first, tz.TZDateTime(sp, 2026, 12, 3, 7));
    expect(b.last, tz.TZDateTime(sp, 2027, 1, 1, 7));
  });

  test('nextOccurrences em Lisboa atravessa 29/03/2026 e continua às 7h '
      'locais', () {
    final lisboa = tz.getLocation('Europe/Lisbon');
    final list = nextOccurrences(
      tz.TZDateTime(lisboa, 2026, 3, 25, 12),
      420,
      days: 10,
    );
    for (final t in list) {
      expect((t.hour, t.minute), (7, 0), reason: '$t');
    }
    expect(list.map((t) => t.day), [26, 27, 28, 29, 30, 31, 1, 2, 3, 4]);
    // Antes da troca é 7h UTC; depois, 6h UTC (horário de verão).
    expect(list[2].toUtc().hour, 7);
    expect(list[4].toUtc().hour, 6);
  });

  test(
    'nextOccurrences em São Paulo atravessa 31/12 → 01/01 sem pular dia',
    () {
      final sp = tz.getLocation('America/Sao_Paulo');
      final list = nextOccurrences(
        tz.TZDateTime(sp, 2026, 12, 30, 8),
        20 * 60,
        days: 4,
      );
      expect(list.map((t) => (t.year, t.month, t.day, t.hour)), [
        (2026, 12, 30, 20),
        (2026, 12, 31, 20),
        (2027, 1, 1, 20),
        (2027, 1, 2, 20),
      ]);
    },
  );

  test('monthDayOf', () {
    expect(monthDayOf(DateTime(2027, 1, 5)), '01-05');
  });
}
