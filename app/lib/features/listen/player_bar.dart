import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import 'listen_settings.dart';
import 'read_aloud_controller.dart';
import 'system_settings.dart';

/// "1,5×".
String speedLabel(double s) {
  final t = s == s.roundToDouble() ? s.toInt().toString() : '$s';
  return '${t.replaceAll('.', ',')}×';
}

/// Barra "Ouvindo…" acima das abas, enquanto a voz toca ou está pausada.
class PlayerBar extends ConsumerWidget {
  const PlayerBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(readAloudProvider);
    final speed = ref.watch(listenSettingsProvider.select((x) => x.speed));
    final n = ref.read(readAloudProvider.notifier);
    final theme = Theme.of(context);
    final playing = s.status == ListenStatus.playing;
    return Material(
      color: theme.colorScheme.secondaryContainer,
      child: SizedBox(
        height: 64,
        child: Row(
          children: [
            const SizedBox(width: 16),
            const Icon(Icons.headphones),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                s.title ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
            ),
            IconButton(
              tooltip: playing ? l.pauseVoice : l.resumeVoice,
              iconSize: 32,
              constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
              icon: Icon(playing ? Icons.pause : Icons.play_arrow),
              onPressed: playing ? n.pause : n.resume,
            ),
            PopupMenuButton<double>(
              tooltip: l.voiceSpeed,
              initialValue: speed,
              onSelected: n.setSpeed,
              itemBuilder: (_) => [
                for (final v in kListenSpeeds)
                  PopupMenuItem(value: v, child: Text(speedLabel(v))),
              ],
              child: SizedBox(
                width: 56,
                height: 56,
                child: Center(
                  child: Text(
                    speedLabel(speed),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: l.stopVoice,
              constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
              icon: const Icon(Icons.stop),
              onPressed: n.stop,
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

/// Mostra o aviso de "sem voz em português" quando a leitura não pode
/// começar. Fica na casca do app.
void listenForNoVoice(BuildContext context, WidgetRef ref) {
  ref.listen(readAloudProvider.select((s) => s.status), (_, status) {
    if (status != ListenStatus.noVoice) return;
    final l = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.noVoiceTitle),
        content: Text(
          defaultTargetPlatform == TargetPlatform.iOS
              ? l.noVoiceBodyIos
              : l.noVoiceBody,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(),
            child: Text(l.close),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(c).pop();
              ref.read(systemSettingsProvider).openTtsSettings();
            },
            child: Text(l.openVoiceSettings),
          ),
        ],
      ),
    ).whenComplete(() => ref.read(readAloudProvider.notifier).dismissNoVoice());
  });
}
