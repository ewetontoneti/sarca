/// Datas comemorativas que mudam de dia a cada ano (datas do Brasil). Nelas,
/// o devocional especial entra no lugar do texto da data.
const kSpecialDays = ['sexta-santa', 'pascoa', 'dia-das-maes', 'dia-dos-pais'];

/// Domingo de Páscoa (calendário gregoriano), pelo algoritmo anônimo de
/// Meeus/Jones/Butcher.
DateTime easterSunday(int year) {
  final a = year % 19;
  final b = year ~/ 100;
  final c = year % 100;
  final d = b ~/ 4;
  final e = b % 4;
  final f = (b + 8) ~/ 25;
  final g = (b - f + 1) ~/ 3;
  final h = (19 * a + b - d - g + 15) % 30;
  final i = c ~/ 4;
  final k = c % 4;
  final l = (32 + 2 * e + 2 * i - h - k) % 7;
  final m = (a + 11 * h + 22 * l) ~/ 451;
  final month = (h + l - 7 * m + 114) ~/ 31;
  final day = (h + l - 7 * m + 114) % 31 + 1;
  return DateTime(year, month, day);
}

/// Segundo domingo de [month] em [year].
DateTime secondSunday(int year, int month) {
  final first = DateTime(year, month);
  final toSunday = (DateTime.sunday - first.weekday) % 7;
  return DateTime(year, month, 1 + toSunday + 7);
}

/// Id do dia especial de [date] (só a data conta, não a hora), ou null.
String? specialDayFor(DateTime date) {
  bool same(DateTime d) =>
      d.year == date.year && d.month == date.month && d.day == date.day;
  final easter = easterSunday(date.year);
  if (same(easter)) return 'pascoa';
  if (same(DateTime(easter.year, easter.month, easter.day - 2))) {
    return 'sexta-santa';
  }
  if (same(secondSunday(date.year, 5))) return 'dia-das-maes';
  if (same(secondSunday(date.year, 8))) return 'dia-dos-pais';
  return null;
}
