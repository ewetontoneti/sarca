import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../data/prayer/prayer_database.dart';
import '../../core/theme/sarca_theme.dart';
import '../../l10n/app_localizations.dart';
import '../notifications/notifier_port.dart';
import '../supporter/supporter_gate.dart';
import '../supporter/supporter_providers.dart';
import 'prayer_settings.dart';

/// Pedidos do diário (não apagados), o mais recente primeiro.
final prayersProvider = StreamProvider.autoDispose<List<PrayerRow>>((
  ref,
) async* {
  final repo = await ref.watch(prayerRepositoryProvider.future);
  yield* repo.watchPrayers();
});

/// Aba Eu → "Diário de oração". Quem apoia escreve; sem Apoiador, só abre a
/// oferta (ou, se já tem pedidos, mostra a lista só para leitura).
Future<void> openPrayerJournal(BuildContext context, WidgetRef ref) async {
  if (!ref.read(isSupporterProvider)) {
    final repo = await ref.read(prayerRepositoryProvider.future);
    final hasAny = (await repo.watchPrayers().first).isNotEmpty;
    if (!context.mounted) return;
    if (!hasAny &&
        !await ensureSupporter(context, ref, SupporterExtra.prayerJournal)) {
      return;
    }
    if (!context.mounted) return;
  }
  context.go('/eu/oracao');
}

String _date(int ms) => DateFormat(
  'dd/MM/yyyy',
).format(DateTime.fromMillisecondsSinceEpoch(ms).toLocal());

/// Diário de oração: abas "Orando" e "Respondidos".
class PrayerListScreen extends ConsumerWidget {
  const PrayerListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final canEdit = ref.watch(isSupporterProvider);
    final all = ref.watch(prayersProvider).value ?? const <PrayerRow>[];
    final praying = [
      for (final p in all)
        if (p.answeredAt == null) p,
    ];
    final answered = [
      for (final p in all)
        if (p.answeredAt != null) p,
    ]..sort((a, b) => b.answeredAt!.compareTo(a.answeredAt!));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.extraPrayerJournal),
          actions: [
            if (canEdit)
              IconButton(
                tooltip: l.prayerReminder,
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  showDragHandle: true,
                  builder: (_) => const _ReminderSheet(),
                ),
              ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: l.prayerPraying),
              Tab(text: l.prayerAnswered),
            ],
          ),
        ),
        floatingActionButton: canEdit
            ? FloatingActionButton.extended(
                onPressed: () => context.go('/eu/oracao/novo'),
                icon: const Icon(Icons.add),
                label: Text(l.prayerNew),
              )
            : null,
        body: Column(
          children: [
            if (!canEdit) const _LockedBanner(),
            Expanded(
              child: TabBarView(
                children: [
                  _PrayerList(
                    items: praying,
                    empty: l.prayerEmptyPraying,
                    canEdit: canEdit,
                  ),
                  _PrayerList(
                    items: answered,
                    empty: l.prayerEmptyAnswered,
                    canEdit: canEdit,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LockedBanner extends StatelessWidget {
  const _LockedBanner();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.prayerLocked),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: () => context.push(
                '/apoiador?extra=${SupporterExtra.prayerJournal.name}',
              ),
              child: Text(l.prayerBeSupporterAgain),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrayerList extends StatelessWidget {
  const _PrayerList({
    required this.items,
    required this.empty,
    required this.canEdit,
  });
  final List<PrayerRow> items;
  final String empty;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 96),
      children: [
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(empty, style: theme.textTheme.bodyLarge),
          ),
        for (final p in items)
          ListTile(
            title: Text(p.title, style: theme.textTheme.titleMedium),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (p.body.isNotEmpty)
                  Text(p.body, maxLines: 2, overflow: TextOverflow.ellipsis),
                if (p.answeredAt case final at?)
                  Text(
                    l.prayerAnsweredOn(_date(at)),
                    style: TextStyle(color: theme.colorScheme.primary),
                  ),
                if (p.answerNote case final note? when note.isNotEmpty)
                  Text(note),
              ],
            ),
            onTap: canEdit ? () => context.go('/eu/oracao/${p.id}') : null,
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                Icons.phone_android,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(l.prayerOnlyHere, style: theme.textTheme.bodySmall),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Ligar/desligar o lembrete e escolher a hora.
class _ReminderSheet extends ConsumerWidget {
  const _ReminderSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final r = ref.watch(prayerReminderProvider);
    final n = ref.read(prayerReminderProvider.notifier);
    final time =
        '${r.hour.toString().padLeft(2, '0')}:'
        '${r.minute.toString().padLeft(2, '0')}';
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
            title: Text(l.prayerReminder),
            value: r.enabled,
            onChanged: (on) async {
              n.setEnabled(on);
              final port = ref.read(notifierProvider);
              if (on && !await port.permissionGranted()) {
                await port.requestPermission();
                ref.invalidate(notificationPermissionProvider);
              }
            },
          ),
          ListTile(
            enabled: r.enabled,
            leading: const Icon(Icons.schedule),
            title: Text(l.atTime(time)),
            subtitle: Text(l.changeTime),
            onTap: () async {
              final t = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(hour: r.hour, minute: r.minute),
                builder: (context, child) => Theme(
                  data: withDefaultSmallText(Theme.of(context)),
                  child: MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(alwaysUse24HourFormat: true),
                    child: child!,
                  ),
                ),
              );
              if (t != null) n.setTime(t.hour, t.minute);
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
