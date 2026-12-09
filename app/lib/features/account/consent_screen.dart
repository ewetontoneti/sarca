import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/cloud_config.dart';
import '../../l10n/app_localizations.dart';
import '../report/report_error.dart';
import 'account_providers.dart';
import 'auth_port.dart';

/// Antes de entrar: o que vai para a nuvem e o que não vai (LGPD).
class ConsentScreen extends ConsumerStatefulWidget {
  const ConsentScreen({
    super.key,
    this.returnTo = '/eu/conta',
    this.stayOnCancel = false,
  });

  /// Para onde ir depois de entrar ou de "Agora não".
  final String returnTo;

  /// Desistir na escolha da conta deixa a pessoa nesta tela (boas-vindas),
  /// em vez de voltar para [returnTo] (Eu → Conta, que já tem o "Entrar").
  final bool stayOnCancel;

  @override
  ConsumerState<ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends ConsumerState<ConsentScreen> {
  bool _busy = false;

  Future<void> _signIn(Future<CloudUser?> Function(AuthPort) how) async {
    setState(() => _busy = true);
    final l = AppLocalizations.of(context);
    try {
      final user = await how(ref.read(authProvider));
      if (!mounted) return;
      if (user != null) {
        await ref.read(syncProvider.notifier).signedIn();
      }
      if (user == null && widget.stayOnCancel) return;
      if (mounted) context.go(widget.returnTo);
    } on AuthOffline {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.authOffline)));
    } catch (_) {
      // Erro que não é falta de internet nem desistência: avisa em vez de
      // deixar a tela parada sem resposta.
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.authFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    const big = Size.fromHeight(56);
    return Scaffold(
      appBar: AppBar(title: Text(l.consentTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Icon(
              Icons.cloud_done_outlined,
              size: 56,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(l.accountWhatGoes, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.lock_outline),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.accountPrayerStays,
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(l.consentOtherAccount, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => ref.read(urlLauncherProvider)(
                  Uri.parse('$kSiteUrl/privacidade.html'),
                ),
                child: Text(l.consentPrivacy),
              ),
            ),
            const SizedBox(height: 16),
            // Regra da App Store: quem oferece Google oferece Apple, e antes.
            if (defaultTargetPlatform == TargetPlatform.iOS) ...[
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: big),
                onPressed: _busy
                    ? null
                    : () => _signIn((a) => a.signInWithApple()),
                icon: const Icon(Icons.apple),
                label: Text(l.consentApple),
              ),
              const SizedBox(height: 8),
            ],
            FilledButton.icon(
              key: const ValueKey('consent-google'),
              style: FilledButton.styleFrom(minimumSize: big),
              onPressed: _busy
                  ? null
                  : () => _signIn((a) => a.signInWithGoogle()),
              icon: const Icon(Icons.account_circle_outlined),
              label: Text(l.consentGoogle),
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(minimumSize: big),
              onPressed: _busy ? null : () => context.go('/eu/conta/email'),
              icon: const Icon(Icons.mail_outline),
              label: Text(l.consentEmail),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: big),
              onPressed: _busy ? null : () => context.go(widget.returnTo),
              child: Text(l.consentNotNow),
            ),
          ],
        ),
      ),
    );
  }
}
