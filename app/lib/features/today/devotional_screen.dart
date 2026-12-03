import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/bible/bible_ref.dart';
import '../../core/content/devotional.dart';
import '../../core/current_day.dart';
import '../../data/user/user_data_repository.dart';
import '../../l10n/app_localizations.dart';
import '../listen/listen_sources.dart';
import '../notifications/daily_sync.dart';
import '../listen/read_aloud_controller.dart';
import '../progress/progress_providers.dart';
import '../progress/progress_service.dart';
import '../progress/progress_texts.dart';
import '../settings/reader_settings.dart';
import 'today_providers.dart';
import '../report/report_error.dart';
import '../review/review_prompter.dart';
import 'verse_of_day_card.dart';

/// Devocional de hoje: data, título, versículo-chave, reflexão, aplicação,
/// oração e "Concluí o devocional" (conta o dia na sequência). O dia fica
/// preso ao da abertura: quem lê às 23:58 não vê o texto trocar à meia-noite.
class DevotionalScreen extends ConsumerStatefulWidget {
  const DevotionalScreen({super.key});

  @override
  ConsumerState<DevotionalScreen> createState() => _DevotionalScreenState();
}

class _DevotionalScreenState extends ConsumerState<DevotionalScreen> {
  bool _busy = false;

  /// Dia da abertura ('AAAA-MM-DD').
  late final String _dayKey = ref.read(currentDayProvider);

  Future<void> _complete() async {
    if (_busy) return;
    setState(() => _busy = true);
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final repo = await ref.read(userDataRepositoryProvider.future);
      await repo.markDevotionalRead(_dayKey);
      // O lembrete de hoje não precisa mais tocar.
      unawaited(ref.read(dailySyncProvider).run());
      final service = await ref.read(progressServiceProvider.future);
      final unlocked = await service.recordActivity(ActivityKind.devotional);
      for (final a in unlocked) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(l.achievementUnlocked(achievementTitle(l, a))),
          ),
        );
      }
      unawaited(ref.read(reviewPrompterProvider).after(unlocked: unlocked));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l.saveError)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final devotional = ref.watch(devotionalForDayProvider(_dayKey));
    final d = devotional.value;
    final read = ref.watch(devotionalReadOnProvider(_dayKey)).value ?? false;
    final fontSize = ref.watch(
      readerSettingsProvider.select((s) => s.fontSize),
    );
    final day = DateTime.parse(_dayKey);
    final locale = Localizations.localeOf(context).toString();
    final body = theme.textTheme.bodyLarge?.copyWith(
      fontSize: fontSize,
      height: 1.5,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l.devotionalOfDay),
        actions: [if (d != null) _listenButton(l, d)],
      ),
      body: d == null
          ? (devotional.isLoading
                ? const Center(child: CircularProgressIndicator())
                : Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        l.devotionalComingSoon,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Text(
                  DateFormat("d 'de' MMMM", locale).format(day),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(d.title, style: theme.textTheme.headlineMedium),
                const SizedBox(height: 16),
                // Versículo-chave: toque abre o leitor, com volta.
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      final r = parseReference(d.verse.ref);
                      if (r != null) {
                        openVerseInReader(context, ref, r, '/hoje/devocional');
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.verse.text, style: body),
                          const SizedBox(height: 8),
                          Text(
                            '${_refLabel(d.verse.ref)} · '
                            '${d.verse.translation.toUpperCase()}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                for (final p in d.body) ...[
                  Text(p, style: body),
                  const SizedBox(height: 14),
                ],
                const SizedBox(height: 8),
                Text(l.application, style: theme.textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(d.application, style: body),
                const SizedBox(height: 20),
                Text(l.prayer, style: theme.textTheme.titleLarge),
                const SizedBox(height: 6),
                Text(
                  d.prayer,
                  style: body?.copyWith(fontStyle: FontStyle.italic),
                ),
                const SizedBox(height: 28),
                Center(
                  child: read
                      ? FilledButton.tonalIcon(
                          onPressed: null,
                          style: _style,
                          icon: const Icon(Icons.check),
                          label: Text(l.devotionalDone),
                        )
                      : FilledButton(
                          onPressed: _busy ? null : _complete,
                          style: _style,
                          child: Text(l.markDevotionalDone),
                        ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: TextButton.icon(
                    style: TextButton.styleFrom(minimumSize: const Size(0, 56)),
                    onPressed: () => reportError(
                      context,
                      ref,
                      where:
                          'Devocional de ${_dayKey.substring(8)}/'
                          '${_dayKey.substring(5, 7)} — ${d.title}',
                      quoted: d.verse.text,
                    ),
                    icon: const Icon(Icons.flag_outlined),
                    label: Text(l.reportError),
                  ),
                ),
              ],
            ),
    );
  }

  /// Ouvir / Pausar o devocional deste dia.
  Widget _listenButton(AppLocalizations l, Devotional d) {
    final monthDay = _dayKey.substring(5);
    final s = ref.watch(readAloudProvider);
    final playing =
        s.sourceId == devotionalSourceId(monthDay) &&
        s.status == ListenStatus.playing;
    return IconButton(
      tooltip: playing ? l.pauseVoice : l.listen,
      icon: Icon(playing ? Icons.pause : Icons.headphones),
      onPressed: () =>
          ref.read(listenActionsProvider).toggleDevotional(monthDay, d),
    );
  }

  /// "Lc 2:11" → "Lucas 2:11".
  static String _refLabel(String ref) {
    final r = parseReference(ref);
    return r == null ? ref : format(r);
  }

  static final _style = FilledButton.styleFrom(
    minimumSize: const Size(240, 56),
    textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
    enableFeedback: false,
  );
}
