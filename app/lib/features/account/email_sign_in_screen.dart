import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import 'account_providers.dart';
import 'auth_port.dart';

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Entrar com e-mail em 2 passos: o e-mail recebe um código de 6 dígitos;
/// a pessoa digita o código e entra.
class EmailSignInScreen extends ConsumerStatefulWidget {
  const EmailSignInScreen({super.key});

  @override
  ConsumerState<EmailSignInScreen> createState() => _EmailSignInScreenState();
}

class _EmailSignInScreenState extends ConsumerState<EmailSignInScreen> {
  static const _resendAfter = 60;

  final _email = TextEditingController();
  final _code = TextEditingController();
  String? _sentTo;
  String? _error;
  bool _busy = false;
  int _wait = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  void _offline() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).authOffline)),
    );
  }

  void _failed() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).authFailed)),
    );
  }

  void _startWait() {
    _timer?.cancel();
    _wait = _resendAfter;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _wait--);
      if (_wait <= 0) t.cancel();
    });
  }

  Future<void> _send(String email) async {
    final l = AppLocalizations.of(context);
    if (!_emailPattern.hasMatch(email)) {
      setState(() => _error = l.emailInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider).sendEmailCode(email);
      if (!mounted) return;
      setState(() {
        _sentTo = email;
        _code.clear();
      });
      _startWait();
    } on AuthOffline {
      if (mounted) _offline();
    } catch (_) {
      if (mounted) _failed();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    final l = AppLocalizations.of(context);
    final email = _sentTo!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final user = await ref
          .read(authProvider)
          .verifyEmailCode(email, _code.text.trim());
      if (!mounted) return;
      if (user == null) {
        setState(() => _error = l.emailWrongCode);
        return;
      }
      await ref.read(syncProvider.notifier).signedIn();
      if (mounted) context.go('/eu/conta');
    } on AuthOffline {
      if (mounted) _offline();
    } catch (_) {
      if (mounted) _failed();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    const big = Size.fromHeight(56);
    final sentTo = _sentTo;

    final List<Widget> children;
    if (sentTo == null) {
      children = [
        TextField(
          key: const ValueKey('email-field'),
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          autocorrect: false,
          textInputAction: TextInputAction.send,
          decoration: InputDecoration(
            labelText: l.emailLabel,
            errorText: _error,
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (_) => _send(_email.text.trim().toLowerCase()),
        ),
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: big),
          onPressed: _busy
              ? null
              : () => _send(_email.text.trim().toLowerCase()),
          child: Text(l.emailSend),
        ),
      ];
    } else {
      final isReview = sentTo.trim().toLowerCase() == reviewEmail;
      children = [
        Text(l.emailCodeSent(sentTo), style: theme.textTheme.bodyLarge),
        const SizedBox(height: 4),
        Text(l.emailSpamHint, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('code-field'),
          controller: _code,
          // A conta de revisão da Play entra com senha longa (não com código).
          obscureText: isReview,
          keyboardType: isReview
              ? TextInputType.visiblePassword
              : TextInputType.number,
          autofillHints: isReview
              ? const [AutofillHints.password]
              : const [AutofillHints.oneTimeCode],
          inputFormatters: isReview
              ? const []
              : [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
          style: theme.textTheme.headlineSmall?.copyWith(letterSpacing: 8),
          decoration: InputDecoration(
            labelText: l.emailCodeLabel,
            errorText: _error,
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (_) => _verify(),
        ),
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: big),
          onPressed: _busy ? null : _verify,
          child: Text(l.accountSignIn),
        ),
        const SizedBox(height: 8),
        if (_wait > 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(
              l.emailResendIn(_wait),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          )
        else
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: _busy ? null : () => _send(sentTo),
            child: Text(l.emailResend),
          ),
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: _busy
              ? null
              : () => setState(() {
                  _timer?.cancel();
                  _wait = 0;
                  _sentTo = null;
                  _error = null;
                }),
          child: Text(l.emailOther),
        ),
      ];
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.emailTitle)),
      body: SafeArea(
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: children,
          ),
        ),
      ),
    );
  }
}
