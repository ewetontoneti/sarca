import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';

/// Aba Eu: ajustes e informações.
class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.tabMe)),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.text_fields),
            title: Text(l.readingSettings),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/eu/leitura'),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(l.creditsTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go('/eu/creditos'),
          ),
        ],
      ),
    );
  }
}
