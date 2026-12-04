import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/listen/listen_settings.dart';
import 'package:sarca/features/listen/read_aloud_controller.dart';
import 'package:sarca/features/listen/speaker.dart';
import 'package:sarca/features/settings/reader_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_speaker.dart';

const items = [
  Utterance(id: 'titulo', text: 'a'),
  Utterance(id: 'v1', text: 'b'),
  Utterance(id: 'v2', text: 'c'),
];

late FakeSpeaker speaker;
late StreamController<AudioInterruption> interruptions;
late StreamController<void> leftApp;
late SharedPreferences prefs;

Future<ProviderContainer> container({bool portuguese = true}) async {
  SharedPreferences.setMockInitialValues({});
  prefs = await SharedPreferences.getInstance();
  speaker = FakeSpeaker(portuguese: portuguese);
  interruptions = StreamController<AudioInterruption>.broadcast();
  addTearDown(interruptions.close);
  leftApp = StreamController<void>.broadcast();
  addTearDown(leftApp.close);
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      speakerProvider.overrideWithValue(speaker),
      audioInterruptionsProvider.overrideWithValue(interruptions.stream),
      appLeftProvider.overrideWithValue(leftApp.stream),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

/// Deixa os listeners de stream rodarem.
Future<void> flush() => Future<void>.delayed(Duration.zero);

void main() {
  test('play fala os itens em ordem e chama onFinished no fim', () async {
    final c = await container();
    var finished = 0;
    await c
        .read(readAloudProvider.notifier)
        .play(
          sourceId: 'cap:43:3',
          title: 'João 3',
          items: items,
          onFinished: () async => finished++,
        );
    expect(c.read(readAloudProvider).status, ListenStatus.playing);
    expect(c.read(readAloudProvider).currentId, 'titulo');
    speaker.finishCurrent();
    await flush();
    expect(c.read(readAloudProvider).currentId, 'v1');
    speaker.finishCurrent();
    await flush();
    speaker.finishCurrent();
    await flush();
    expect(speaker.spoken, ['a', 'b', 'c']);
    expect(finished, 1);
    expect(c.read(readAloudProvider).status, ListenStatus.idle);
  });

  test('pause guarda o índice; resume refala o item atual', () async {
    final c = await container();
    final n = c.read(readAloudProvider.notifier);
    await n.play(sourceId: 's', title: 't', items: items);
    speaker.finishCurrent();
    await flush();
    await n.pause();
    expect(c.read(readAloudProvider).status, ListenStatus.paused);
    expect(c.read(readAloudProvider).index, 1);
    expect(speaker.stops, greaterThan(0));
    // O motor avisa o fim da fala interrompida: não pode avançar.
    speaker.finishCurrent();
    await flush();
    expect(c.read(readAloudProvider).index, 1);
    await n.resume();
    expect(speaker.spoken, ['a', 'b', 'b']);
    expect(c.read(readAloudProvider).status, ListenStatus.playing);
  });

  test('stop limpa a fila e volta a idle', () async {
    final c = await container();
    final n = c.read(readAloudProvider.notifier);
    await n.play(sourceId: 's', title: 't', items: items);
    await n.stop();
    final s = c.read(readAloudProvider);
    expect(s.status, ListenStatus.idle);
    expect(s.sourceId, isNull);
    speaker.finishCurrent();
    await flush();
    expect(speaker.spoken, ['a']);
  });

  test('sem voz em português: status noVoice e nada é falado', () async {
    final c = await container(portuguese: false);
    await c
        .read(readAloudProvider.notifier)
        .play(sourceId: 's', title: 't', items: items);
    expect(c.read(readAloudProvider).status, ListenStatus.noVoice);
    expect(speaker.spoken, isEmpty);
  });

  test('interrupção (ligação) pausa; fim da interrupção não retoma', () async {
    final c = await container();
    await c
        .read(readAloudProvider.notifier)
        .play(sourceId: 's', title: 't', items: items);
    interruptions.add(AudioInterruption.began);
    await flush();
    expect(c.read(readAloudProvider).status, ListenStatus.paused);
    interruptions.add(AudioInterruption.ended);
    await flush();
    expect(c.read(readAloudProvider).status, ListenStatus.paused);
    expect(speaker.spoken, ['a']);
  });

  test('fone desconectado pausa', () async {
    final c = await container();
    await c
        .read(readAloudProvider.notifier)
        .play(sourceId: 's', title: 't', items: items);
    interruptions.add(AudioInterruption.becameNoisy);
    await flush();
    expect(c.read(readAloudProvider).status, ListenStatus.paused);
  });

  test('erro do motor de voz pausa em vez de travar', () async {
    final c = await container();
    await c
        .read(readAloudProvider.notifier)
        .play(sourceId: 's', title: 't', items: items);
    speaker.fail('falhou');
    await flush();
    expect(c.read(readAloudProvider).status, ListenStatus.paused);
  });

  test('setSpeed grava a preferência e reconfigura o motor', () async {
    final c = await container();
    await c.read(readAloudProvider.notifier).setSpeed(1.5);
    expect(c.read(listenSettingsProvider).speed, 1.5);
    expect(prefs.getDouble('listen.speed'), 1.5);
    expect(speaker.configured.last.speed, 1.5);
  });

  test('velocidade fora da lista cai na mais próxima', () async {
    final c = await container();
    await c.read(readAloudProvider.notifier).setSpeed(1.4);
    expect(c.read(listenSettingsProvider).speed, 1.5);
  });

  test('play de outra fonte troca a fila (para a anterior)', () async {
    final c = await container();
    final n = c.read(readAloudProvider.notifier);
    await n.play(sourceId: 'a', title: 't', items: items);
    await n.play(
      sourceId: 'b',
      title: 'u',
      items: const [Utterance(id: 'x', text: 'z')],
    );
    expect(c.read(readAloudProvider).sourceId, 'b');
    expect(speaker.spoken, ['a', 'z']);
    expect(speaker.stops, greaterThan(0));
  });

  test('sair do app ou apagar a tela pausa a leitura', () async {
    final c = await container();
    await c
        .read(readAloudProvider.notifier)
        .play(sourceId: 'cap:43:3', title: 'João 3', items: items);
    leftApp.add(null);
    await flush();
    expect(c.read(readAloudProvider).status, ListenStatus.paused);
    expect(speaker.stops, greaterThan(0));
  });
}
