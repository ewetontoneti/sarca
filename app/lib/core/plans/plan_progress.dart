import '../progress/day_key.dart';

/// Dia do calendário do plano (1 = dia em que começou), contado por datas
/// locais 'AAAA-MM-DD', nunca por horas corridas.
int calendarDay(String startDay, String today) =>
    dayFromKey(today).difference(dayFromKey(startDay)).inDays + 1;

/// Próximo dia a ler: o menor de 1..[days] ainda não concluído (sem
/// cobrança por atraso), ou null se o plano terminou.
int? nextDayToRead(Set<int> done, int days) {
  for (var d = 1; d <= days; d++) {
    if (!done.contains(d)) return d;
  }
  return null;
}
