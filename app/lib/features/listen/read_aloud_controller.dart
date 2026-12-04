import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'listen_settings.dart';
import 'speaker.dart';

/// Uma frase da leitura. No capítulo: 'titulo', 'v' + número do versículo.
/// No devocional: 'titulo', 'versiculo', 'p0'…, 'aplicacao', 'oracao'.
class Utterance {
  const Utterance({required this.id, required this.text});
  final String id;
  final String text;
}

enum ListenStatus { idle, playing, paused, noVoice }

class ListenState {
  const ListenState({
    this.status = ListenStatus.idle,
    this.sourceId,
    this.title,
    this.index = 0,
    this.currentId,
  });

  final ListenStatus status;

  /// Ex.: 'cap:43:3', 'dev:12-03'.
  final String? sourceId;
  final String? title;
  final int index;
  final String? currentId;

  bool get active =>
      status == ListenStatus.playing || status == ListenStatus.paused;
}

/// Ligação, outro app de áudio ou fone desconectado.
enum AudioInterruption { began, ended, becameNoisy }

/// Eventos de interrupção do áudio do aparelho (audio_session).
final audioInterruptionsProvider = Provider<Stream<AudioInterruption>>((ref) {
  final out = StreamController<AudioInterruption>.broadcast();
  final subs = <StreamSubscription<Object?>>[];
  AudioSession.instance.then((s) async {
    await s.configure(const AudioSessionConfiguration.speech());
    subs
      ..add(
        s.interruptionEventStream.listen(
          (e) => out.add(
            e.begin ? AudioInterruption.began : AudioInterruption.ended,
          ),
        ),
      )
      ..add(
        s.becomingNoisyEventStream.listen(
          (_) => out.add(AudioInterruption.becameNoisy),
        ),
      );
  });
  ref.onDispose(() {
    for (final s in subs) {
      s.cancel();
    }
    out.close();
  });
  return out.stream;
});

/// Avisa quando a pessoa sai do app ou apaga a tela. A leitura em voz alta
/// só toca com o app aberto (sem serviço em segundo plano).
final appLeftProvider = Provider<Stream<void>>((ref) {
  final out = StreamController<void>.broadcast();
  final listener = AppLifecycleListener(onHide: () => out.add(null));
  ref.onDispose(() {
    listener.dispose();
    out.close();
  });
  return out.stream;
});

/// Fila da leitura em voz alta: fala um item por vez e avança a cada fim.
/// Só começa por um toque da pessoa; qualquer interrupção pausa, e nada
/// volta a tocar sozinho.
class ReadAloudController extends Notifier<ListenState> {
  List<Utterance> _items = const [];
  Future<void> Function()? _onFinished;

  /// Uma fala foi mandada ao motor e ainda não terminou. O fim de uma fala
  /// interrompida (pausa, parar) não pode avançar a fila.
  bool _speaking = false;

  Speaker get _speaker => ref.read(speakerProvider);

  @override
  ListenState build() {
    final speaker = ref.watch(speakerProvider);
    final subs = [
      speaker.completions.listen((_) => _next()),
      speaker.errors.listen((_) => pause()),
      ref.watch(audioInterruptionsProvider).listen((e) {
        if (e != AudioInterruption.ended) pause();
      }),
      ref.watch(appLeftProvider).listen((_) => pause()),
    ];
    ref.onDispose(() {
      for (final s in subs) {
        s.cancel();
      }
    });
    return const ListenState();
  }

  Future<void> play({
    required String sourceId,
    required String title,
    required List<Utterance> items,
    int startAt = 0,
    Future<void> Function()? onFinished,
  }) async {
    if (state.active) await _halt();
    if (!await _speaker.hasPortugueseVoice()) {
      state = ListenState(
        status: ListenStatus.noVoice,
        sourceId: sourceId,
        title: title,
      );
      return;
    }
    if (items.isEmpty) return;
    final settings = ref.read(listenSettingsProvider);
    await _speaker.configure(
      speed: settings.speed,
      voiceName: settings.voiceName,
    );
    _items = items;
    _onFinished = onFinished;
    await _speakAt(startAt.clamp(0, items.length - 1), sourceId, title);
  }

  Future<void> pause() async {
    if (state.status != ListenStatus.playing) return;
    _speaking = false;
    state = _copy(status: ListenStatus.paused);
    await _speaker.stop();
  }

  Future<void> resume() async {
    if (state.status != ListenStatus.paused) return;
    await _speakAt(state.index, state.sourceId!, state.title!);
  }

  Future<void> stop() async {
    await _halt();
    state = const ListenState();
  }

  /// Muda a velocidade (vale já para a próxima frase).
  Future<void> setSpeed(double speed) async {
    ref.read(listenSettingsProvider.notifier).setSpeed(speed);
    final s = ref.read(listenSettingsProvider);
    await _speaker.configure(speed: s.speed, voiceName: s.voiceName);
  }

  /// Fecha o aviso de "sem voz".
  void dismissNoVoice() {
    if (state.status == ListenStatus.noVoice) state = const ListenState();
  }

  Future<void> _halt() async {
    _speaking = false;
    _items = const [];
    _onFinished = null;
    await _speaker.stop();
  }

  Future<void> _speakAt(int i, String sourceId, String title) async {
    state = ListenState(
      status: ListenStatus.playing,
      sourceId: sourceId,
      title: title,
      index: i,
      currentId: _items[i].id,
    );
    _speaking = true;
    await _speaker.speak(_items[i].text);
  }

  Future<void> _next() async {
    if (!_speaking || state.status != ListenStatus.playing) return;
    _speaking = false;
    final i = state.index + 1;
    if (i < _items.length) {
      await _speakAt(i, state.sourceId!, state.title!);
      return;
    }
    final done = _onFinished;
    _items = const [];
    _onFinished = null;
    state = const ListenState();
    if (done != null) await done();
  }

  ListenState _copy({required ListenStatus status}) => ListenState(
    status: status,
    sourceId: state.sourceId,
    title: state.title,
    index: state.index,
    currentId: state.currentId,
  );
}

final readAloudProvider = NotifierProvider<ReadAloudController, ListenState>(
  ReadAloudController.new,
);
