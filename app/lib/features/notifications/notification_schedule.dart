import 'package:timezone/timezone.dart' as tz;

/// Os próximos [days] horários locais [minutes] (desde 0h) a partir de [now];
/// se o de hoje já chegou, começa amanhã. Monta cada data pelo calendário,
/// nunca somando 24 h, para o horário de verão não deslocar a hora.
List<tz.TZDateTime> nextOccurrences(
  tz.TZDateTime now,
  int minutes, {
  int days = 30,
}) {
  final h = minutes ~/ 60, m = minutes % 60;
  final first =
      tz.TZDateTime(
        now.location,
        now.year,
        now.month,
        now.day,
        h,
        m,
      ).isAfter(now)
      ? 0
      : 1;
  return [
    for (var i = first; i < first + days; i++)
      tz.TZDateTime(now.location, now.year, now.month, now.day + i, h, m),
  ];
}

/// 'MM-DD' de uma data.
String monthDayOf(DateTime d) =>
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
