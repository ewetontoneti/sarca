import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'read_aloud_controller.dart';

/// Liga a leitura em voz alta ao serviço de mídia do Android: mantém o app
/// vivo com a tela apagada e põe Pausar/Continuar/Parar na notificação.
class SarcaAudioHandler extends BaseAudioHandler {
  SarcaAudioHandler(this._container) {
    _container.listen<ListenState>(
      readAloudProvider,
      (_, s) => _mirror(s),
      fireImmediately: true,
    );
  }

  final ProviderContainer _container;

  ReadAloudController get _ctrl => _container.read(readAloudProvider.notifier);

  void _mirror(ListenState s) {
    final playing = s.status == ListenStatus.playing;
    if (s.active && s.sourceId != null) {
      mediaItem.add(
        MediaItem(id: s.sourceId!, title: s.title ?? '', album: 'Sarça'),
      );
    }
    playbackState.add(
      PlaybackState(
        controls: s.active
            ? [
                playing ? MediaControl.pause : MediaControl.play,
                MediaControl.stop,
              ]
            : const [],
        androidCompactActionIndices: s.active ? const [0, 1] : null,
        processingState: s.active
            ? AudioProcessingState.ready
            : AudioProcessingState.idle,
        playing: playing,
      ),
    );
  }

  @override
  Future<void> play() => _ctrl.resume();

  @override
  Future<void> pause() => _ctrl.pause();

  @override
  Future<void> stop() async {
    await _ctrl.stop();
    await super.stop();
  }
}

/// Inicia o serviço de mídia (só no app de verdade, nunca nos testes).
Future<void> initAudioService(ProviderContainer container) async {
  await AudioService.init(
    builder: () => SarcaAudioHandler(container),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'app.sarca.audio',
      androidNotificationChannelName: 'Leitura em voz alta',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      androidNotificationIcon: 'drawable/ic_stat_sarca',
    ),
  );
}
