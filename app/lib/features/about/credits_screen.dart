import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/cloud_config.dart';
import '../../data/content/bible_repository.dart';
import '../../l10n/app_localizations.dart';
import '../reader/reader_providers.dart';
import '../report/report_error.dart';

/// Lê um arquivo de texto do app (substituível nos testes).
final assetTextLoaderProvider = Provider<Future<String> Function(String key)>(
  (ref) => rootBundle.loadString,
);

/// Itens da lista de alterações de uma tradução (`assets/legal/changes_<id>.md`),
/// ou lista vazia se o arquivo não existir.
final translationChangesProvider = FutureProvider.family<List<String>, String>((
  ref,
  id,
) async {
  final load = ref.watch(assetTextLoaderProvider);
  try {
    final md = await load('assets/legal/changes_$id.md');
    return [
      for (final line in md.split('\n'))
        if (line.trimLeft().startsWith('- '))
          line.trimLeft().substring(2).trim(),
    ];
  } catch (_) {
    return const [];
  }
});

/// Fontes embutidas no app (todas SIL Open Font License 1.1).
const _fonts = [
  (
    'Atkinson Hyperlegible',
    'Copyright 2020 Braille Institute of America, Inc.',
  ),
  (
    'Bricolage Grotesque',
    'Copyright 2022 The Bricolage Grotesque Project Authors',
  ),
];

/// Créditos e licenças: atribuição exigida por cada tradução, alterações
/// feitas no texto (CC BY-SA), fontes e licenças dos componentes.
class CreditsScreen extends ConsumerWidget {
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final translations = ref.watch(translationsProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(title: Text(l.creditsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(l.bibleTranslations, style: text.titleLarge),
          const SizedBox(height: 12),
          for (final t in translations) _TranslationCredit(t),
          Text(l.crossRefsTitle, style: text.titleLarge),
          const SizedBox(height: 8),
          Text(l.crossRefsCredit),
          const SizedBox(height: 24),
          Text(l.fontsTitle, style: text.titleLarge),
          const SizedBox(height: 8),
          for (final (name, copyright) in _fonts)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('$name — $copyright. ${l.fontLicense}'),
            ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () =>
                showLicensePage(context: context, applicationName: l.appTitle),
            child: Text(l.packageLicenses),
          ),
          const SizedBox(height: 8),
          for (final (label, page) in [
            (l.consentPrivacy, 'privacidade.html'),
            (l.termsOfUse, 'termos.html'),
          ])
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () =>
                    ref.read(urlLauncherProvider)(Uri.parse('$kSiteUrl/$page')),
                child: Text(label),
              ),
            ),
        ],
      ),
    );
  }
}

class _TranslationCredit extends ConsumerWidget {
  const _TranslationCredit(this.t);
  final Translation t;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final changes = ref.watch(translationChangesProvider(t.id)).value;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.name, style: text.titleMedium),
          const SizedBox(height: 4),
          Text(t.attribution),
          const SizedBox(height: 4),
          Text(l.licenseLabel(t.license)),
          SelectableText(l.sourceLabel(t.sourceUrl)),
          const SizedBox(height: 8),
          Text(l.textChanges, style: text.titleSmall),
          if (changes != null && changes.isEmpty) Text(l.noChanges),
          for (final c in changes ?? const <String>[])
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('• $c'),
            ),
        ],
      ),
    );
  }
}
