import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_info.dart';
import '../../l10n/app_localizations.dart';

/// Para onde vão os avisos de erro no texto.
const kSupportEmail = 'contato@tonetisistemas.com.br';

/// E-mail pronto: assunto "Sarça — erro em [where]" e corpo com o lugar, o
/// texto e a versão. Espaços viram %20 (e não "+"), que todo app de e-mail
/// entende; acentos e quebras de linha vão codificados.
Uri reportErrorUri({
  required String where,
  required String quoted,
  required String appVersion,
}) {
  final fields = {
    'subject': 'Sarça — erro em $where',
    'body':
        'Onde: $where\nTexto: $quoted\n\nO que está errado?\n\n\n'
        '— Sarça $appVersion',
  };
  return Uri(
    scheme: 'mailto',
    path: kSupportEmail,
    query: fields.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&'),
  );
}

/// Abre um link fora do app; devolve se algum app abriu.
final urlLauncherProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri),
);

/// Abre o app de e-mail com o aviso pronto. Se nenhum abrir, mostra o
/// endereço com o botão "Copiar e-mail".
Future<void> reportError(
  BuildContext context,
  WidgetRef ref, {
  required String where,
  required String quoted,
}) async {
  final l = AppLocalizations.of(context);
  final launch = ref.read(urlLauncherProvider);
  String version;
  try {
    version = await ref.read(appVersionProvider.future);
  } catch (_) {
    version = '?';
  }
  bool opened;
  try {
    opened = await launch(
      reportErrorUri(where: where, quoted: quoted, appVersion: version),
    );
  } catch (_) {
    opened = false;
  }
  if (opened || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  await showDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(l.reportError),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.noEmailApp),
          const SizedBox(height: 12),
          SelectableText(
            kSupportEmail,
            style: Theme.of(dialog).textTheme.titleMedium,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(),
          child: Text(l.close),
        ),
        FilledButton(
          onPressed: () async {
            await Clipboard.setData(const ClipboardData(text: kSupportEmail));
            if (dialog.mounted) Navigator.of(dialog).pop();
            messenger.showSnackBar(SnackBar(content: Text(l.emailCopied)));
          },
          child: Text(l.copyEmail),
        ),
      ],
    ),
  );
}
