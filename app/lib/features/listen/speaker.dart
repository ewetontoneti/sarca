import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Uma voz instalada no aparelho.
class TtsVoice {
  const TtsVoice({
    required this.name,
    required this.locale,
    this.networkRequired = false,
    this.quality = 300,
  });

  final String name;
  final String locale;
  final bool networkRequired;
  final int quality;
}

/// A voz do celular. Fala uma frase por vez; [completions] avisa o fim.
abstract class Speaker {
  Future<bool> hasPortugueseVoice();
  Future<List<TtsVoice>> voices();
  Future<void> configure({required double speed, String? voiceName});
  Future<void> speak(String text);
  Future<void> stop();
  Stream<void> get completions;
  Stream<Object> get errors;
}

String _normLocale(String l) => l.toLowerCase().replaceAll('_', '-');

bool _isBrazil(String l) {
  final n = _normLocale(l);
  return n == 'pt-br' || n == 'por-bra';
}

bool _isPortuguese(String l) {
  final n = _normLocale(l);
  return n.startsWith('pt') || n.startsWith('por');
}

/// Vozes "de brincadeira" que o iPhone traz para o português (imitam vovó,
/// vovô etc.). Não servem para ler a Bíblia, então ficam fora da lista.
const _noveltyVoices = {
  'eddy', 'flo', 'grandma', 'grandpa', 'reed', 'rocko', 'sandy', 'shelley',
};

bool isNoveltyVoice(String name) {
  final first = name.trim().split(RegExp(r'[\s(]')).first.toLowerCase();
  return _noveltyVoices.contains(first);
}

/// Escolhe a voz: a [preferred] se ainda existir; senão a pt-BR sem internet
/// de maior qualidade; senão pt-BR com internet; senão outra portuguesa.
TtsVoice? pickVoice(List<TtsVoice> voices, {String? preferred}) {
  if (preferred != null) {
    final kept = voices.where((v) => v.name == preferred).firstOrNull;
    if (kept != null && _isPortuguese(kept.locale)) return kept;
  }
  TtsVoice? best(Iterable<TtsVoice> list) => list.isEmpty
      ? null
      : list.reduce((a, b) => b.quality > a.quality ? b : a);
  final br = voices.where((v) => _isBrazil(v.locale));
  return best(br.where((v) => !v.networkRequired)) ??
      best(br) ??
      best(voices.where((v) => _isPortuguese(v.locale)));
}

/// No flutter_tts do Android, 0,5 é a velocidade normal.
double ttsRate(double speed) => (speed * 0.5).clamp(0.0, 1.0);

/// Voz real (motor de voz do Android).
class FlutterTtsSpeaker implements Speaker {
  FlutterTtsSpeaker() {
    _tts.setCompletionHandler(() => _done.add(null));
    _tts.setErrorHandler((msg) => _errors.add(msg ?? 'erro'));
  }

  final _tts = FlutterTts();
  final _done = StreamController<void>.broadcast();
  final _errors = StreamController<Object>.broadcast();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    _ready = true;
    await _tts.awaitSpeakCompletion(false);
    await _tts.setLanguage('pt-BR');
  }

  @override
  Future<bool> hasPortugueseVoice() async {
    try {
      await _init();
      final br = await _tts.isLanguageAvailable('pt-BR');
      if (br == true) return true;
      return (await voices()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<TtsVoice>> voices() async {
    final raw = await _tts.getVoices;
    if (raw is! List) return const [];
    final out = <TtsVoice>[];
    for (final m in raw.whereType<Map>()) {
      final name = m['name']?.toString();
      final locale = m['locale']?.toString();
      if (name == null || locale == null || !_isPortuguese(locale)) continue;
      if (isNoveltyVoice(name)) continue;
      out.add(
        TtsVoice(
          name: name,
          locale: locale,
          networkRequired:
              m['network_required']?.toString() == '1' ||
              m['network_required'] == true,
          quality: int.tryParse(m['quality']?.toString() ?? '') ?? 300,
        ),
      );
    }
    return out;
  }

  @override
  Future<void> configure({required double speed, String? voiceName}) async {
    await _init();
    await _tts.setSpeechRate(ttsRate(speed));
    final voice = pickVoice(await voices(), preferred: voiceName);
    if (voice != null) {
      await _tts.setVoice({'name': voice.name, 'locale': voice.locale});
    }
  }

  @override
  Future<void> speak(String text) async {
    await _init();
    await _tts.speak(text);
  }

  @override
  Future<void> stop() => _tts.stop();

  @override
  Stream<void> get completions => _done.stream;

  @override
  Stream<Object> get errors => _errors.stream;
}

final speakerProvider = Provider<Speaker>((ref) => FlutterTtsSpeaker());
