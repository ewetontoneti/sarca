import 'dart:async';

import 'package:sarca/features/listen/speaker.dart';

/// Voz falsa: guarda o que foi falado e só termina cada fala quando o teste
/// chama [finishCurrent].
class FakeSpeaker implements Speaker {
  FakeSpeaker({this.portuguese = true, List<TtsVoice>? voiceList})
    : voiceList = voiceList ?? const [];

  bool portuguese;
  final List<TtsVoice> voiceList;
  final spoken = <String>[];
  final configured = <({double speed, String? voiceName})>[];
  int stops = 0;
  final _done = StreamController<void>.broadcast();
  final _errors = StreamController<Object>.broadcast();

  /// Termina a fala atual (como o motor do Android faria).
  void finishCurrent() => _done.add(null);

  void fail(Object e) => _errors.add(e);

  @override
  Future<bool> hasPortugueseVoice() async => portuguese;

  @override
  Future<List<TtsVoice>> voices() async => voiceList;

  @override
  Future<void> configure({required double speed, String? voiceName}) async =>
      configured.add((speed: speed, voiceName: voiceName));

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stop() async => stops++;

  @override
  Stream<void> get completions => _done.stream;

  @override
  Stream<Object> get errors => _errors.stream;
}
