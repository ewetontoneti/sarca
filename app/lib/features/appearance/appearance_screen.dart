import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/sarca_colors.dart';
import '../../l10n/app_localizations.dart';
import '../supporter/supporter_gate.dart';
import '../supporter/supporter_providers.dart';
import 'appearance_settings.dart';

/// Eu → Aparência: cores do app e do widget. As que não são a padrão são
/// do Apoiador (com cadeado para quem não apoia).
class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final supporter = ref.watch(isSupporterProvider);
    final current = ref.watch(effectiveAppearanceProvider);
    final n = ref.read(appearanceProvider.notifier);

    Future<void> pick(bool premium, void Function() save) async {
      if (premium &&
          !await ensureSupporter(context, ref, SupporterExtra.themes)) {
        return;
      }
      save();
    }

    Widget option({
      required String key,
      required String name,
      required Widget swatch,
      required bool selected,
      required bool premium,
      required VoidCallback onTap,
    }) {
      final locked = premium && !supporter;
      return ListTile(
        key: ValueKey(key),
        minTileHeight: 56,
        leading: swatch,
        title: Text(name),
        selected: selected,
        trailing: selected
            ? Icon(Icons.check_circle, color: theme.colorScheme.primary)
            : locked
            ? const SupporterLock()
            : null,
        onTap: onTap,
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.appearanceTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              l.appearanceAppColors,
              style: theme.textTheme.titleMedium,
            ),
          ),
          for (final a in AppAccent.values)
            option(
              key: 'accent-${a.name}',
              name: kAccentNames[a]!,
              swatch: _Swatch(colors: [kAccentSeeds[a] ?? SarcaColors.brasa]),
              selected: current.accent == a,
              premium: a != AppAccent.sarca,
              onTap: () => pick(a != AppAccent.sarca, () => n.setAccent(a)),
            ),
          // O iPhone não tem o widget da tela inicial.
          if (defaultTargetPlatform != TargetPlatform.iOS) ...[
            const Divider(height: 32),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(
                l.appearanceWidget,
                style: theme.textTheme.titleMedium,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(l.appearanceWidgetHint),
            ),
            for (final w in WidgetTheme.values)
              option(
                key: 'widget-${w.name}',
                name: kWidgetThemeNames[w]!,
                swatch: _Swatch(
                  colors: [
                    widgetColors(w).background,
                    widgetColors(w).reference,
                  ],
                ),
                selected: current.widget == w,
                premium: w != WidgetTheme.brasa,
                onTap: () => pick(w != WidgetTheme.brasa, () => n.setWidget(w)),
              ),
          ],
        ],
      ),
    );
  }
}

/// Bolinha com a cor (ou fundo + destaque, no caso do widget).
class _Swatch extends StatelessWidget {
  const _Swatch({required this.colors});
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: colors.first,
      border: Border.all(color: Theme.of(context).colorScheme.outline),
    ),
    alignment: Alignment.center,
    child: colors.length > 1
        ? Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(shape: BoxShape.circle, color: colors[1]),
          )
        : null,
  );
}
