import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// Aba Planos — conteúdo chega no Plano 3.
class PlansPlaceholder extends StatelessWidget {
  const PlansPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.tabPlans)),
      body: Center(child: Text(l.comingSoon)),
    );
  }
}
