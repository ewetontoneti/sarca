import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/clock.dart';
import '../../core/cloud_config.dart';
import '../../l10n/app_localizations.dart';
import '../report/report_error.dart';
import '../settings/reader_settings.dart';
import 'consent.dart';
import 'account_providers.dart';

/// Eu → Conta: entrar, ver a sincronização, sair e excluir a conta.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final user = ref.watch(cloudUserProvider).value;
    const big = Size.fromHeight(56);
    final privacy = TextButton(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      onPressed: () => ref.read(urlLauncherProvider)(
        Uri.parse('$kSiteUrl/privacidade.html'),
      ),
      child: Text(l.consentPrivacy),
    );

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l.accountTitle)),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(l.accountSubtitleOut, style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            Text(l.accountWhatGoes, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 8),
            Text(l.accountPrayerStays, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: big),
              onPressed: () => context.go('/eu/conta/consentimento'),
              child: Text(l.accountSignIn),
            ),
            Align(alignment: Alignment.centerLeft, child: privacy),
          ],
        ),
      );
    }

    final status = ref.watch(syncProvider);
    final now = ref.read(clockProvider).now();
    final statusText = switch (status.state) {
      SyncState.syncing => l.accountSyncing,
      SyncState.error => l.accountSyncError,
      SyncState.ok when now.difference(status.at!).inMinutes < 2 =>
        l.accountSyncedNow,
      SyncState.ok => l.accountSyncedAt(
        MaterialLocalizations.of(
          context,
        ).formatTimeOfDay(TimeOfDay.fromDateTime(status.at!)),
      ),
      SyncState.idle => '',
    };
    final sync = ref.read(syncProvider.notifier);

    Future<void> delete() async {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(l.accountDelete),
          content: Text(l.accountDeleteBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(l.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(l.accountDelete),
            ),
          ],
        ),
      );
      if (ok != true) return;
      final done = await sync.deleteAccount();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(done ? l.accountDeleted : l.accountDeleteFailed),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.accountTitle)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.account_circle_outlined, size: 40),
            title: Text(user.name ?? user.email),
            subtitle: user.name == null ? null : Text(user.email),
          ),
          if (!hasConsent(ref.read(sharedPreferencesProvider))) ...[
            Text(l.accountConsentNeeded, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 8),
            Text(l.accountWhatGoes, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: big),
              onPressed: sync.signedIn,
              child: Text(l.accountConsentAgree),
            ),
            const SizedBox(height: 16),
          ],
          if (statusText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Icon(
                    status.state == SyncState.error
                        ? Icons.cloud_off_outlined
                        : Icons.cloud_done_outlined,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(statusText)),
                ],
              ),
            ),
          const SizedBox(height: 8),
          FilledButton.tonal(
            style: FilledButton.styleFrom(minimumSize: big),
            onPressed: status.state == SyncState.syncing ? null : sync.sync,
            child: Text(l.accountSyncNow),
          ),
          const SizedBox(height: 8),
          Text(l.accountPrayerStays, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: big),
            onPressed: () async {
              await sync.signOut();
              if (!context.mounted) return;
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(l.accountSignedOut)));
            },
            child: Text(l.accountSignOut),
          ),
          const SizedBox(height: 8),
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: big,
              foregroundColor: theme.colorScheme.error,
            ),
            onPressed: delete,
            child: Text(l.accountDelete),
          ),
          Align(alignment: Alignment.centerLeft, child: privacy),
        ],
      ),
    );
  }
}
