import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/bible/chapter_nav.dart';
import 'package:sarca/core/progress/achievements.dart';
import 'package:sarca/core/progress/day_key.dart';
import 'package:sarca/core/progress/reading_progress.dart';
import 'package:sarca/core/progress/streak.dart';

void main() {
  const today = '2026-12-10'; // quinta-feira

  group('dia', () {
    test('dayKey usa a data local do momento', () {
      expect(dayKey(DateTime(2026, 12, 1, 23, 59)), '2026-12-01');
      expect(dayKey(DateTime(2026, 12, 2, 0, 1)), '2026-12-02');
      expect(dayKey(DateTime(2026, 1, 5)), '2026-01-05');
    });
    test('weekStart é a segunda-feira', () {
      expect(dayKey(weekStart(dayFromKey('2026-12-10'))), '2026-12-07');
      expect(dayKey(weekStart(dayFromKey('2026-12-07'))), '2026-12-07');
      expect(dayKey(weekStart(dayFromKey('2026-12-13'))), '2026-12-07');
      expect(dayKey(weekStart(dayFromKey('2029-01-01'))), '2029-01-01');
      expect(dayKey(weekStart(dayFromKey('2028-12-31'))), '2028-12-25');
    });
  });

  group('sequência', () {
    test('sem histórico', () {
      final s = computeStreak({}, today);
      expect(
        (s.current, s.best, s.todayDone, s.graceUsedThisWeek),
        (0, 0, false, false),
      );
    });
    test('só hoje', () {
      final s = computeStreak({'2026-12-10'}, today);
      expect((s.current, s.todayDone), (1, true));
    });
    test('ontem conta: a sequência fica viva até o fim de hoje', () {
      final s = computeStreak({'2026-12-09'}, today);
      expect((s.current, s.todayDone), (1, false));
    });
    test('graça que não salvou nada não aparece como usada', () {
      // Hoje é quinta 10/12; terça 8 e quarta 9 sem leitura; a última leitura
      // antes foi na semana passada. A graça cobriria a quarta, mas a terça
      // quebra a sequência: nada foi salvo.
      final s = computeStreak({'2026-12-01', '2026-12-10'}, today);
      expect((s.current, s.graceUsedThisWeek), (1, false));
    });
    test('1 falta na semana é coberta e não soma', () {
      final s = computeStreak({'2026-12-08', '2026-12-10'}, today);
      expect((s.current, s.graceUsedThisWeek), (2, true));
    });
    test('2 faltas na mesma semana quebram', () {
      expect(computeStreak({'2026-12-07', '2026-12-10'}, today).current, 1);
    });
    test('falta na segunda usa a graça da semana nova', () {
      expect(
        computeStreak({
          '2026-12-05',
          '2026-12-06',
          '2026-12-08',
          '2026-12-09',
          '2026-12-10',
        }, today).current,
        5,
      );
    });
    test('virada de ano: domingo e segunda em semanas diferentes', () {
      expect(
        computeStreak({'2028-12-30', '2029-01-02'}, '2029-01-02').current,
        2,
      );
    });
    test('graça nunca é usada 2 vezes na mesma semana', () {
      // seg 07 e qua 09 faltando, mesma semana: quebra antes de 07.
      expect(
        computeStreak({
          '2026-12-06',
          '2026-12-08',
          '2026-12-10',
        }, today).current,
        2,
      );
    });
    test('melhor sequência do histórico', () {
      final s = computeStreak({
        '2026-12-01',
        '2026-12-02',
        '2026-12-03',
        '2026-12-10',
      }, today);
      expect((s.current, s.best), (1, 3));
    });
    test('melhor >= atual e conta 7 dias seguidos', () {
      final days = {
        for (var d = 4; d <= 10; d++) '2026-12-${d.toString().padLeft(2, '0')}',
      };
      final s = computeStreak(days, today);
      expect((s.current, s.best), (7, 7));
    });
    test('dias inválidos no histórico são ignorados', () {
      expect(computeStreak({'lixo', '2026-12-10'}, today).current, 1);
    });
  });

  group('leitura e conquistas', () {
    const zero = StreakInfo(
      current: 0,
      best: 0,
      todayDone: false,
      graceUsedThisWeek: false,
    );
    test('% lida', () {
      expect(percentRead({0, 1}), closeTo(2 / 1189, 1e-9));
      expect(percentRead({}), 0);
    });
    test('livros completos', () {
      final psalms = {
        for (var c = 1; c <= 150; c++) chapterIndex(ChapterPos(19, c)),
      };
      expect(readAll(psalms, [19]), isTrue);
      expect(readAll(psalms.skip(1).toSet(), [19]), isFalse);
    });
    test('primeiro capítulo', () {
      expect(earnedAchievements(readChapterIndexes: {0}, streak: zero), {
        AchievementCode.firstChapter,
      });
    });
    test('Bíblia inteira libera tudo de leitura', () {
      final all = {for (var i = 0; i < kTotalChapters; i++) i};
      expect(
        earnedAchievements(readChapterIndexes: all, streak: zero),
        AchievementCode.values.toSet()
          ..removeAll({AchievementCode.streak7, AchievementCode.streak30}),
      );
    });
    test('sequência de 7 e 30 dias pela melhor sequência', () {
      const s = StreakInfo(
        current: 2,
        best: 30,
        todayDone: true,
        graceUsedThisWeek: false,
      );
      expect(earnedAchievements(readChapterIndexes: {}, streak: s), {
        AchievementCode.streak7,
        AchievementCode.streak30,
      });
    });
  });
}
