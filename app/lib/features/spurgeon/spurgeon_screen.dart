import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/bible/bible_ref.dart';
import '../../core/clock.dart';
import '../../core/content/spurgeon_reading.dart';
import '../../core/current_day.dart';
import '../../l10n/app_localizations.dart';
import '../report/report_error.dart';
import '../settings/reader_settings.dart';
import '../share/share_sheet.dart';
import '../supporter/supporter_gate.dart';
import '../today/today_providers.dart';

/// Leituras de Spurgeon de um dia ('AAAA-MM-DD').
final spurgeonForDayProvider = FutureProvider.family<SpurgeonDay?, String>(
  (ref, day) => ref.watch(contentRepositoryProvider).spurgeon(day),
);

/// A partir desta hora a tela abre na leitura da noite.
const kEveningHour = 17;

/// "Manhã e Noite com Spurgeon" (extra do Apoiador). O dia fica preso ao da
/// abertura, como no devocional.
class SpurgeonScreen extends ConsumerStatefulWidget {
  const SpurgeonScreen({super.key});

  @override
  ConsumerState<SpurgeonScreen> createState() => _SpurgeonScreenState();
}

class _SpurgeonScreenState extends ConsumerState<SpurgeonScreen> {
  late final String _dayKey = ref.read(currentDayProvider);
  late final int _initialTab =
      ref.read(clockProvider).now().hour >= kEveningHour ? 1 : 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final day = ref.watch(spurgeonForDayProvider(_dayKey));
    final d = day.value;
    return DefaultTabController(
      length: 2,
      initialIndex: _initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.extraSpurgeon),
          bottom: TabBar(
            tabs: [
              Tab(text: l.spurgeonMorning),
              Tab(text: l.spurgeonEvening),
            ],
          ),
        ),
        body: d == null
            ? Center(
                child: day.isLoading
                    ? const CircularProgressIndicator()
                    : Text(l.devotionalComingSoon),
              )
            : TabBarView(
                children: [
                  _Reading(
                    dayKey: _dayKey,
                    reading: d.morning,
                    label: l.spurgeonMorning,
                  ),
                  _Reading(
                    dayKey: _dayKey,
                    reading: d.evening,
                    label: l.spurgeonEvening,
                  ),
                ],
              ),
      ),
    );
  }
}

class _Reading extends ConsumerWidget {
  const _Reading({
    required this.dayKey,
    required this.reading,
    required this.label,
  });
  final String dayKey;
  final SpurgeonReading reading;
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final fontSize = ref.watch(
      readerSettingsProvider.select((s) => s.fontSize),
    );
    final body = theme.textTheme.bodyLarge?.copyWith(
      fontSize: fontSize,
      height: 1.5,
    );
    final locale = Localizations.localeOf(context).toString();
    final parsed = parseReference(reading.ref);
    final refLabel =
        '${parsed == null ? reading.ref : format(parsed)} · '
        '${reading.translation.toUpperCase()}';
    final date = DateFormat(
      "d 'de' MMMM",
      locale,
    ).format(DateTime.parse(dayKey));
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Text(
          '$date · $label',
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '“${reading.verseText}”',
                  style: body?.copyWith(fontStyle: FontStyle.italic),
                ),
                const SizedBox(height: 8),
                Text(
                  refLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        for (final p in reading.body) ...[
          Text(p, style: body),
          const SizedBox(height: 14),
        ],
        if (reading.notes.isNotEmpty) ...[
          const Divider(height: 32),
          Text(l.spurgeonNotes, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final n in reading.notes)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '[${n.mark}] ${n.text}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: fontSize * 0.85,
                ),
              ),
            ),
        ],
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(0, 56)),
              onPressed: () => showShareSheet(
                context,
                text: reading.verseText,
                reference: refLabel,
              ),
              icon: const Icon(Icons.share_outlined),
              label: Text(l.shareVerse),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(0, 56)),
              onPressed: () => reportError(
                context,
                ref,
                where:
                    'Spurgeon ${dayKey.substring(8)}/${dayKey.substring(5, 7)}'
                    ' — $label (${reading.ref})',
                quoted: reading.verseText,
              ),
              icon: const Icon(Icons.flag_outlined),
              label: Text(l.reportError),
            ),
          ],
        ),
      ],
    );
  }
}

/// Cartão na aba Hoje. Para quem não apoia, mostra o cadeado e abre a oferta.
class SpurgeonCard extends ConsumerWidget {
  const SpurgeonCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Card(
      key: const ValueKey('spurgeon-card'),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: const Icon(Icons.wb_twilight),
        title: Text(l.extraSpurgeon),
        subtitle: Text(l.spurgeonCardHint),
        trailing: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [SupporterLock(), Icon(Icons.chevron_right)],
        ),
        onTap: () async {
          if (await ensureSupporter(context, ref, SupporterExtra.spurgeon) &&
              context.mounted) {
            context.go('/hoje/spurgeon');
          }
        },
      ),
    );
  }
}
