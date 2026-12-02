import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/bible/bible_ref.dart';
import '../../core/bible/chapter_nav.dart';
import '../../l10n/app_localizations.dart';
import '../reader/reader_providers.dart';
import '../settings/reader_settings.dart';
import '../share/share_sheet.dart';
import 'today_providers.dart';

/// Abre o leitor em [ref] destacando o versículo, com a seta de volta para
/// [returnTo].
void openVerseInReader(
  BuildContext context,
  WidgetRef ref,
  BibleRef bibleRef,
  String returnTo,
) {
  final pos = ChapterPos(bibleRef.book, bibleRef.chapter);
  ref.read(readerSettingsProvider.notifier).setLastPosition(pos);
  final verse = bibleRef.verseStart;
  if (verse != null) ref.read(pendingVerseProvider.notifier).set(pos, verse);
  ref.read(readerReturnProvider.notifier).set(returnTo);
  context.go('/biblia');
}

/// Cartão do versículo do dia: texto grande, referência e sigla.
class VerseOfDayCard extends ConsumerWidget {
  const VerseOfDayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final verse = ref.watch(verseOfDayProvider).value;
    final fontSize = ref.watch(
      readerSettingsProvider.select((s) => s.fontSize),
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: verse == null
            ? null
            : () => openVerseInReader(context, ref, verse.ref, '/hoje'),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.verseOfDay, style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              if (verse == null)
                const SizedBox(height: 48)
              else ...[
                Text(
                  verse.text,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: fontSize,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '${format(verse.ref)} · ${verse.translationShort}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 56),
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => showShareSheet(
                    context,
                    text: verse.text,
                    reference:
                        '${format(verse.ref)} · ${verse.translationShort}',
                  ),
                  icon: const Icon(Icons.share),
                  label: Text(l.share),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
