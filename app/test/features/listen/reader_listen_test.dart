import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/bible/chapter_nav.dart';
import 'package:sarca/data/content/bible_repository.dart';
import 'package:sarca/data/user/user_database.dart';
import 'package:sarca/features/listen/listen_sources.dart';
import 'package:sarca/features/listen/player_bar.dart';
import 'package:sarca/features/listen/read_aloud_controller.dart';

import '../../helpers/fake_bible_repository.dart';
import '../../helpers/fake_speaker.dart';
import '../../helpers/user_app.dart';

late FakeSpeaker speaker;

/// Abre o leitor (João 1 por padrão) com [verses] versículos por capítulo.
Future<UserDatabase> openReader(
  WidgetTester t, {
  int verses = 3,
  bool portuguese = true,
  Map<String, Object> prefs = const {},
}) async {
  speaker = FakeSpeaker(portuguese: portuguese);
  final db = await pumpUserApp(
    t,
    prefs: prefs,
    speaker: speaker,
    repo: FakeBibleRepository(versesPerChapter: verses),
  );
  await t.tap(find.text('Bíblia'));
  await t.pumpAndSettle();
  return db;
}

ProviderContainer containerOf(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.byType(Scaffold).first));

/// Termina a fala atual e deixa o banco e a próxima fala rodarem.
Future<void> finish(WidgetTester t) async {
  speaker.finishCurrent();
  for (var i = 0; i < 6; i++) {
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 20));
  }
  await t.pumpAndSettle();
}

Future<void> tapListen(WidgetTester t) async {
  await t.tap(find.byTooltip('Ouvir este capítulo'));
  for (var i = 0; i < 4; i++) {
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 20));
  }
  await t.pumpAndSettle();
}

void main() {
  test('chapterUtterances: título + um item por bloco (18-19 vira um só)', () {
    final u = chapterUtterances('Marcos', 5, const [
      Verse(17, 17, 'a'),
      Verse(18, 19, 'b'),
      Verse(20, 20, 'c'),
    ]);
    expect(u.map((e) => e.id), ['titulo', 'v17', 'v18', 'v20']);
    expect(u.first.text, 'Marcos, capítulo 5.');
    expect(u[2].text, 'b');
  });

  testWidgets('tocar em Ouvir fala o capítulo e destaca o versículo falado', (
    t,
  ) async {
    await openReader(t);
    await tapListen(t);
    expect(speaker.spoken, ['João, capítulo 1.']);
    await finish(t);
    expect(speaker.spoken.last, 'João 1:1 blivre');
    expect(containerOf(t).read(listeningVerseProvider)?.verse, 1);
    expect(find.byType(PlayerBar), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(PlayerBar),
        matching: find.text('João 1'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('fim do capítulo marca como lido e continua no próximo', (
    t,
  ) async {
    final db = await openReader(t, verses: 2);
    await tapListen(t);
    for (var i = 0; i < 3; i++) {
      await finish(t);
    }
    final reads = await t.runAsync(() => db.select(db.chapterReads).get());
    expect(reads!.map((r) => (r.book, r.chapter)), contains((43, 1)));
    expect(containerOf(t).read(readAloudProvider).sourceId, 'cap:43:2');
    expect(speaker.spoken.last, 'João, capítulo 2.');
    // O leitor acompanha o capítulo lido em voz alta.
    expect(find.text('João 2'), findsWidgets);
  });

  testWidgets('Apocalipse 22 termina e não continua', (t) async {
    await openReader(
      t,
      verses: 1,
      prefs: {'reader.lastBook': 66, 'reader.lastChapter': 22},
    );
    await tapListen(t);
    await finish(t);
    await finish(t);
    expect(containerOf(t).read(readAloudProvider).status, ListenStatus.idle);
    expect(find.byType(PlayerBar), findsNothing);
    expect(nextChapter(const ChapterPos(66, 22)), isNull);
  });

  testWidgets('PlayerBar: Pausar/Continuar alternam e Parar some com ela', (
    t,
  ) async {
    await openReader(t);
    await tapListen(t);
    await t.tap(find.byTooltip('Pausar'));
    await t.pumpAndSettle();
    expect(containerOf(t).read(readAloudProvider).status, ListenStatus.paused);
    await t.tap(find.byTooltip('Continuar'));
    await t.pumpAndSettle();
    expect(containerOf(t).read(readAloudProvider).status, ListenStatus.playing);
    await t.tap(find.byTooltip('Parar'));
    await t.pumpAndSettle();
    expect(find.byType(PlayerBar), findsNothing);
  });

  testWidgets('sem voz em português abre o aviso com "Abrir ajustes de voz"', (
    t,
  ) async {
    await openReader(t, portuguese: false);
    await tapListen(t);
    expect(
      find.text('Seu celular ainda não tem a voz em português'),
      findsOneWidget,
    );
    expect(find.text('Abrir ajustes de voz'), findsOneWidget);
    expect(speaker.spoken, isEmpty);
  });

  testWidgets('entrar no modo culto para a voz; lá não há botão Ouvir', (
    t,
  ) async {
    await openReader(t);
    await tapListen(t);
    await t.tap(find.byTooltip('Mais opções'));
    await t.pumpAndSettle();
    await t.tap(find.text('Modo culto'));
    await t.pumpAndSettle();
    expect(containerOf(t).read(readAloudProvider).status, ListenStatus.idle);
    expect(find.byTooltip('Ouvir este capítulo'), findsNothing);
    expect(find.byType(PlayerBar), findsNothing);
  });

  testWidgets('trocar a velocidade na PlayerBar grava 1,5×', (t) async {
    await openReader(t);
    await tapListen(t);
    await t.tap(find.byTooltip('Velocidade da voz'));
    await t.pumpAndSettle();
    await t.tap(find.text('1,5×'));
    await t.pumpAndSettle();
    expect(speaker.configured.last.speed, 1.5);
  });
}
