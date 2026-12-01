import 'day_key.dart';

class StreakInfo {
  const StreakInfo({
    required this.current,
    required this.best,
    required this.todayDone,
    required this.graceUsedThisWeek,
  });

  /// Dias com atividade na sequência atual (dias de graça não somam).
  final int current;
  final int best;
  final bool todayDone;

  /// Se a semana de hoje já gastou o dia de graça na sequência atual.
  final bool graceUsedThisWeek;
}

const _day = Duration(days: 1);

/// Sequência de dias com o "dia de graça": 1 dia sem atividade por semana
/// (segunda a domingo) é coberto automaticamente. Se hoje ainda não tem
/// atividade, a sequência continua viva contando até ontem.
StreakInfo computeStreak(Set<String> activeDayKeys, String todayKey) {
  final active = <DateTime>{for (final k in activeDayKeys) ?tryDayFromKey(k)};
  final today = dayFromKey(todayKey);
  if (active.isEmpty) {
    return const StreakInfo(
      current: 0,
      best: 0,
      todayDone: false,
      graceUsedThisWeek: false,
    );
  }
  final earliest = active.reduce((a, b) => a.isBefore(b) ? a : b);
  final todayDone = active.contains(today);

  // Sequência atual: anda para trás a partir de hoje (ou de ontem).
  // Uma graça só conta como usada se salvou algo: precisa haver um dia
  // com leitura antes dela. Até lá fica "pendente".
  var current = 0;
  final graceWeeks = <DateTime>{};
  final pending = <DateTime>{};
  var d = todayDone ? today : today.subtract(_day);
  while (!d.isBefore(earliest)) {
    final week = weekStart(d);
    if (active.contains(d)) {
      current++;
      graceWeeks.addAll(pending);
      pending.clear();
    } else if (!graceWeeks.contains(week) && pending.add(week)) {
      // dia coberto pela graça da semana (se houver leitura antes)
    } else {
      break;
    }
    d = d.subtract(_day);
  }
  if (current == 0) graceWeeks.clear();

  // Melhor sequência: varre o histórico do começo ao fim com as mesmas regras.
  var best = 0, run = 0;
  final runGrace = <DateTime>{};
  for (var x = earliest; !x.isAfter(today); x = x.add(_day)) {
    if (active.contains(x)) {
      run++;
      if (run > best) best = run;
    } else if (run > 0 && runGrace.add(weekStart(x))) {
      // coberto
    } else {
      run = 0;
      runGrace.clear();
    }
  }
  if (current > best) best = current;

  return StreakInfo(
    current: current,
    best: best,
    todayDone: todayDone,
    graceUsedThisWeek: graceWeeks.contains(weekStart(today)),
  );
}
