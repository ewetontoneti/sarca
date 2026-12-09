import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/sarca_theme.dart';
import '../../l10n/app_localizations.dart';
import '../listen/system_settings.dart';
import 'notification_settings.dart';
import 'notifier_port.dart';

/// "07:00".
String hhmm(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
    '${(minutes % 60).toString().padLeft(2, '0')}';

/// Eu → Notificações: versículo do dia e lembrete do devocional, cada um
/// com seu horário. Mostra o aviso se o Android bloqueou as notificações.
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  Future<void> _pickTime(
    BuildContext context,
    int current,
    void Function(int) save,
  ) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
      builder: (context, child) => Theme(
        data: withDefaultSmallText(Theme.of(context)),
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        ),
      ),
    );
    if (t != null) save(t.hour * 60 + t.minute);
  }

  /// Ligar um aviso pede a permissão se ela ainda não foi dada.
  Future<void> _turnOn(WidgetRef ref, void Function() save) async {
    save();
    if (!await ref.read(notifierProvider).permissionGranted()) {
      await ref.read(notifierProvider).requestPermission();
      ref.invalidate(notificationPermissionProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(notificationSettingsProvider);
    final n = ref.read(notificationSettingsProvider.notifier);
    final granted = ref.watch(notificationPermissionProvider).value ?? true;

    List<Widget> item({
      required String title,
      required bool on,
      required int minutes,
      required void Function(bool) setOn,
      required void Function(int) setMinutes,
    }) => [
      SwitchListTile(
        title: Text(title),
        value: on,
        minTileHeight: 56,
        onChanged: (v) => v ? _turnOn(ref, () => setOn(true)) : setOn(false),
      ),
      ListTile(
        enabled: on,
        minTileHeight: 56,
        leading: const Icon(Icons.schedule),
        title: Text(l.atTime(hhmm(minutes))),
        subtitle: Text(l.changeTime),
        onTap: () => _pickTime(context, minutes, setMinutes),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l.notifications)),
      body: ListView(
        children: [
          if (!granted && (s.verseOn || s.devotionalOn))
            Card(
              margin: const EdgeInsets.all(16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.notificationsBlocked,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(160, 56),
                      ),
                      onPressed: () => ref
                          .read(systemSettingsProvider)
                          .openNotificationSettings(),
                      child: Text(l.openSettings),
                    ),
                  ],
                ),
              ),
            ),
          ...item(
            title: l.verseOfDay,
            on: s.verseOn,
            minutes: s.verseMinutes,
            setOn: n.setVerseOn,
            setMinutes: n.setVerseMinutes,
          ),
          const Divider(),
          ...item(
            title: l.devotionalChannel,
            on: s.devotionalOn,
            minutes: s.devotionalMinutes,
            setOn: n.setDevotionalOn,
            setMinutes: n.setDevotionalMinutes,
          ),
        ],
      ),
    );
  }
}

/// Convite discreto na aba Hoje, uma vez só, depois que a pessoa já está
/// vendo o app: "Receber o versículo do dia às 7h?".
class NotificationInviteCard extends ConsumerWidget {
  const NotificationInviteCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final asked = ref.watch(
      notificationSettingsProvider.select((s) => s.asked),
    );
    final granted = ref.watch(notificationPermissionProvider).value;
    if (asked || granted != false) return const SizedBox.shrink();
    final n = ref.read(notificationSettingsProvider.notifier);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.inviteVerseNotif,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(96, 56),
                    ),
                    onPressed: () async {
                      n.answerInvite(accepted: true);
                      await ref.read(notifierProvider).requestPermission();
                      ref.invalidate(notificationPermissionProvider);
                    },
                    child: Text(l.yes),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(96, 56),
                    ),
                    onPressed: () => n.answerInvite(accepted: false),
                    child: Text(l.notNow),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
