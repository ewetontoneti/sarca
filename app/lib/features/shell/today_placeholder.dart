import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// Aba Hoje — conteúdo chega no Plano 3.
class TodayPlaceholder extends StatelessWidget {
  const TodayPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.tabToday)),
      body: Center(child: Text(l.comingSoon)),
    );
  }
}
