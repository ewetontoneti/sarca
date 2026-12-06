import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import 'supporter_providers.dart';

/// Os 6 extras do Apoiador. O [Enum.name] vai no `?extra=` da rota.
enum SupporterExtra {
  spurgeon,
  study,
  topicalPlans,
  prayerJournal,
  premiumImages,
  themes,
}

SupporterExtra? supporterExtraFromName(String? name) =>
    SupporterExtra.values.where((e) => e.name == name).firstOrNull;

/// Título e descrição de cada extra.
(String, String) extraTexts(AppLocalizations l, SupporterExtra e) =>
    switch (e) {
      SupporterExtra.spurgeon => (l.extraSpurgeon, l.extraSpurgeonHint),
      SupporterExtra.study => (l.extraStudy, l.extraStudyHint),
      SupporterExtra.topicalPlans => (
        l.extraTopicalPlans,
        l.extraTopicalPlansHint,
      ),
      SupporterExtra.prayerJournal => (
        l.extraPrayerJournal,
        l.extraPrayerJournalHint,
      ),
      // O iPhone não tem o widget da tela inicial.
      SupporterExtra.premiumImages =>
        defaultTargetPlatform == TargetPlatform.iOS
            ? (l.extraPremiumImagesIos, l.extraPremiumImagesIosHint)
            : (l.extraPremiumImages, l.extraPremiumImagesHint),
      SupporterExtra.themes => (l.extraThemes, l.extraThemesHint),
    };

IconData extraIcon(SupporterExtra e) => switch (e) {
  SupporterExtra.spurgeon => Icons.wb_twilight,
  SupporterExtra.study => Icons.menu_book,
  SupporterExtra.topicalPlans => Icons.event_note,
  SupporterExtra.prayerJournal => Icons.volunteer_activism,
  SupporterExtra.premiumImages => Icons.image,
  SupporterExtra.themes => Icons.palette,
};

/// Portão dos extras: true se já apoia; senão abre a tela do Apoiador e
/// devolve true só se a pessoa voltou de lá apoiando.
Future<bool> ensureSupporter(
  BuildContext context,
  WidgetRef ref,
  SupporterExtra extra,
) async {
  if (ref.read(isSupporterProvider)) return true;
  await context.push('/apoiador?extra=${extra.name}');
  return ref.read(isSupporterProvider);
}

/// Cadeado pequeno ao lado de um extra, para quem ainda não apoia.
class SupporterLock extends ConsumerWidget {
  const SupporterLock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(isSupporterProvider)) return const SizedBox.shrink();
    return Icon(
      Icons.lock_outline,
      size: 20,
      semanticLabel: AppLocalizations.of(context).supporterOnly,
    );
  }
}
