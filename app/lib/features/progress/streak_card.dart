import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/progress/reading_progress.dart';
import '../../core/theme/sarca_colors.dart';
import '../../l10n/app_localizations.dart';
import 'progress_providers.dart';
import 'progress_texts.dart';

/// Barra de % lida: com qualquer leitura, mostra pelo menos uma brasa
/// visível (0,1% sozinho não aparece na tela).
double visibleFraction(double fraction) =>
    fraction <= 0 ? 0 : fraction.clamp(0.02, 1.0);

/// Cartão vinho com a chama: dias seguidos e % da Bíblia lida.
/// É o elemento de destaque do app; o resto da interface fica calmo.
class StreakCard extends ConsumerWidget {
  const StreakCard({super.key, this.onTap, this.detailed = false});

  /// Toque no cartão (na aba Eu, abre Meu progresso).
  final VoidCallback? onTap;

  /// Mostra também a melhor sequência e o dia de graça.
  final bool detailed;

  static const _onCard = SarcaColors.cinzaClara;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final streak = ref.watch(streakProvider).value;
    final read = ref.watch(readChaptersProvider).value ?? const <int>{};
    final fraction = percentRead(read);
    final current = streak?.current ?? 0;

    return Material(
      color: dark ? SarcaColors.vinhoClaro : SarcaColors.vinho,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.local_fire_department,
                    size: 36,
                    color: current > 0
                        ? SarcaColors.brasa
                        : _onCard.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l.streakDays(current),
                      style: text.headlineSmall?.copyWith(color: _onCard),
                    ),
                  ),
                  if (onTap != null)
                    const Icon(Icons.chevron_right, color: _onCard),
                ],
              ),
              if (detailed) ...[
                const SizedBox(height: 6),
                Text(
                  l.bestStreak(streak?.best ?? 0),
                  style: text.bodyLarge?.copyWith(color: _onCard),
                ),
                if (streak?.graceUsedThisWeek ?? false) ...[
                  const SizedBox(height: 4),
                  Text(
                    l.graceUsed,
                    style: text.titleSmall?.copyWith(color: SarcaColors.chama),
                  ),
                ],
              ],
              const SizedBox(height: 16),
              Text(
                percentReadLabel(context, fraction),
                style: text.titleMedium?.copyWith(color: SarcaColors.chama),
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: visibleFraction(fraction),
                minHeight: 10,
                borderRadius: BorderRadius.circular(5),
                color: SarcaColors.brasa,
                backgroundColor: const Color(0xFF5A2A30),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
