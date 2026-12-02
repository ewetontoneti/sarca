import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/bible/bible_ref.dart';
import 'package:sarca/core/content/devotional.dart';
import 'package:sarca/features/listen/listen_sources.dart';
import 'package:sarca/features/today/devotional_screen.dart';

import '../../helpers/fake_bible_repository.dart';
import '../../helpers/fake_speaker.dart';
import '../../helpers/fixed_clock.dart';
import '../../helpers/user_app.dart';

// Conteúdo real: 25/12 tem devocional ("Hoje nasceu o Salvador", Lc 2:11);
// 30/11 é tirado do conteúdo (dia sem devocional).
final natal = DateTime(2026, 12, 25, 9);
late FakeSpeaker speaker;

Future<void> openToday(WidgetTester t, DateTime now) async {
  speaker = FakeSpeaker();
  await pumpUserApp(
    t,
    clock: FixedClock(now),
    speaker: speaker,
    repo: FakeBibleRepository(versesPerChapter: 3),
    withoutDevotionals: {'11-30'},
  );
  await t.pumpAndSettle();
}

/// Rola a aba Hoje até [text] aparecer.
Future<void> scrollTo(WidgetTester t, String text) async {
  await t.scrollUntilVisible(
    find.text(text),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await t.pumpAndSettle();
}

/// Deixa a fala começar (o motor e o banco rodam fora do relógio falso).
Future<void> flush(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 20));
  }
  await t.pumpAndSettle();
}

void main() {
  test('devotionalUtterances: título, versículo por extenso, parágrafos, '
      'aplicação e oração na ordem', () {
    const d = Devotional(
      title: 'Misericórdias novas',
      verse: KeyVerse(
        ref: 'Lm 3:22-23',
        translation: 'blivre',
        text: 'As misericórdias do Senhor não têm fim.',
      ),
      body: ['Primeiro.', 'Segundo.'],
      application: 'Agradeça hoje.',
      prayer: 'Senhor, obrigado.',
    );
    final u = devotionalUtterances(d);
    expect(u.map((e) => e.id), [
      'titulo',
      'versiculo',
      'p0',
      'p1',
      'aplicacao',
      'oracao',
    ]);
    expect(u[0].text, 'Misericórdias novas');
    expect(
      u[1].text,
      'As misericórdias do Senhor não têm fim. '
      'Lamentações 3, versículos 22 e 23.',
    );
    expect(u[2].text, 'Primeiro.');
    expect(u[4].text, contains('Agradeça hoje.'));
    expect(u[5].text, 'Oração. Senhor, obrigado.');
  });

  test('spokenRef: um versículo, dois seguidos e intervalo', () {
    expect(spokenRef(const BibleRef(43, 3, 16, null)), 'João 3, versículo 16');
    expect(
      spokenRef(const BibleRef(19, 23, 1, 6)),
      'Salmos 23, versículos 1 a 6',
    );
  });

  testWidgets('Hoje tem o bloco Ouvir com o devocional e o capítulo atual', (
    t,
  ) async {
    await openToday(t, natal);
    await scrollTo(t, 'Ouvir João 1');
    expect(find.text('Ouvir o devocional de hoje'), findsOneWidget);

    await t.tap(find.text('Ouvir o devocional de hoje'));
    await flush(t);
    expect(speaker.spoken.first, 'Hoje nasceu o Salvador');
    // Enquanto toca, o botão vira "Pausar".
    expect(find.text('Pausar'), findsWidgets);
    expect(find.text('Ouvir o devocional de hoje'), findsNothing);

    // Ouvir o capítulo troca a fonte (a barra "Ouvindo" agora ocupa o pé).
    await scrollTo(t, 'Ouvir João 1');
    await t.tap(find.text('Ouvir João 1'));
    await flush(t);
    expect(speaker.spoken.last, 'João, capítulo 1.');
    expect(find.text('Ouvir o devocional de hoje'), findsOneWidget);
  });

  testWidgets('dia sem devocional: o bloco mostra só o capítulo', (t) async {
    await openToday(t, DateTime(2026, 11, 30, 9));
    await scrollTo(t, 'Ouvir João 1');
    expect(find.text('Ouvir o devocional de hoje'), findsNothing);
  });

  testWidgets('Ouvir no devocional fala o texto e não marca como lido', (
    t,
  ) async {
    await openToday(t, natal);
    await t.tap(find.text('Hoje nasceu o Salvador'));
    await t.pumpAndSettle();
    expect(find.byType(DevotionalScreen), findsOneWidget);

    // O botão da barra de cima (a barra "Ouvindo" também tem um Pausar).
    Finder top(String tip) => find.descendant(
      of: find.byType(AppBar),
      matching: find.byTooltip(tip),
    );
    await t.tap(top('Ouvir'));
    await flush(t);
    expect(speaker.spoken.first, 'Hoje nasceu o Salvador');
    expect(top('Pausar'), findsOneWidget);
    // A voz fala uma frase por vez: termina o título, vem o versículo.
    speaker.finishCurrent();
    await flush(t);
    expect(speaker.spoken[1], contains('Lucas 2, versículo 11.'));

    // Vai até o fim.
    for (
      var i = 0;
      i < 20 && top('Pausar').evaluate().isNotEmpty;
      i++
    ) {
      speaker.finishCurrent();
      await flush(t);
    }
    expect(speaker.spoken.last, startsWith('Oração.'));
    expect(top('Ouvir'), findsOneWidget);

    // Continua não lido: o botão "Concluí" segue lá.
    await t.scrollUntilVisible(
      find.text('Concluí o devocional'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Concluí o devocional'), findsOneWidget);
    expect(find.text('Devocional lido'), findsNothing);
  });
}
