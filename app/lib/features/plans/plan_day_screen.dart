import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/bible/books.dart';
import '../../core/bible/chapter_nav.dart';
import '../../core/plans/basic_plans.dart';
import '../../l10n/app_localizations.dart';
import '../progress/progress_providers.dart';
import '../progress/progress_texts.dart';
import '../reader/reader_providers.dart';
import '../settings/reader_settings.dart';
import '../review/review_prompter.dart';
import 'plan_providers.dart';
import 'plan_texts.dart';

/// Um dia do plano: as passagens (com ✓ das já lidas; toque abre o leitor,
/// com volta para cá) e "Concluí o dia N".
class PlanDayScreen extends ConsumerStatefulWidget {
  const PlanDayScreen({super.key, required this.plan, required this.day});
  final BasicPlanId plan;
  final int day;

  @override
  ConsumerState<PlanDayScreen> createState() => _PlanDayScreenState();
}

class _PlanDayScreenState extends ConsumerState<PlanDayScreen> {
  bool _busy = false;

  String get _route => '/planos/${widget.plan.name}/dia/${widget.day}';

  Future<void> _toggle(String enrollmentId, bool done) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    // Desfazer pede confirmação: um toque sem querer não desmarca o dia.
    if (done && !await _confirmUndo(l)) return;
    if (!mounted) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final service = await ref.read(planServiceProvider.future);
      if (done) {
        await service.uncompleteDay(enrollmentId, widget.day);
        return;
      }
      final unlocked = await service.completeDay(
        enrollmentId,
        widget.plan,
        widget.day,
      );
      for (final a in unlocked) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(l.achievementUnlocked(achievementTitle(l, a))),
          ),
        );
      }
      final finished = await service.isFinished(enrollmentId, widget.plan);
      if (finished) {
        messenger.showSnackBar(SnackBar(content: Text(l.planFinished)));
      }
      unawaited(
        ref
            .read(reviewPrompterProvider)
            .after(unlocked: unlocked, planFinished: finished),
      );
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l.saveError)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirmUndo(AppLocalizations l) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.undoPlanDayConfirm),
        content: Text(l.undoPlanDayKeeps),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(l.undo),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  void _openChapter(ChapterPos pos) {
    ref.read(readerSettingsProvider.notifier).setLastPosition(pos);
    ref.read(readerReturnProvider.notifier).set(_route);
    context.go('/biblia');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final chapters = planDays(widget.plan)[widget.day - 1];
    final read = ref.watch(readChaptersProvider).value ?? const <int>{};
    final enrollment = ref
        .watch(activeEnrollmentsProvider)
        .value
        ?.where((e) => e.planId == widget.plan.name)
        .firstOrNull;
    final done = enrollment == null
        ? false
        : (ref.watch(planDaysDoneProvider(enrollment.id)).value ?? const {})
              .contains(widget.day);

    return Scaffold(
      appBar: AppBar(title: Text(l.dayN(widget.day))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Text(
              planTitle(l, widget.plan),
              style: theme.textTheme.titleMedium,
            ),
          ),
          for (final pos in chapters)
            Semantics(
              label: read.contains(chapterIndex(pos))
                  ? '${bookByNumber(pos.book).name} ${pos.chapter}, '
                        '${l.readSemantics}'
                  : null,
              excludeSemantics: read.contains(chapterIndex(pos)),
              button: true,
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  minTileHeight: 56,
                  leading: Icon(
                    read.contains(chapterIndex(pos))
                        ? Icons.check_circle
                        : Icons.menu_book_outlined,
                    color: read.contains(chapterIndex(pos))
                        ? theme.colorScheme.primary
                        : null,
                  ),
                  title: Text('${bookByNumber(pos.book).name} ${pos.chapter}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openChapter(pos),
                ),
              ),
            ),
          const SizedBox(height: 24),
          if (enrollment != null)
            Center(
              child: done
                  ? FilledButton.tonalIcon(
                      onPressed: _busy
                          ? null
                          : () => _toggle(enrollment.id, true),
                      style: _style,
                      icon: const Icon(Icons.check),
                      label: Text(l.planDayDone),
                    )
                  : FilledButton(
                      onPressed: _busy
                          ? null
                          : () => _toggle(enrollment.id, false),
                      style: _style,
                      child: Text(l.markPlanDayDone(widget.day)),
                    ),
            ),
        ],
      ),
    );
  }

  static final _style = FilledButton.styleFrom(
    minimumSize: const Size(240, 56),
    textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
    enableFeedback: false,
  );
}
