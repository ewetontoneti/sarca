import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/bible/bible_ref.dart';
import '../../core/bible/chapter_nav.dart';
import '../../core/content/topical_plan.dart';
import '../../l10n/app_localizations.dart';
import '../progress/progress_texts.dart';
import '../reader/reader_providers.dart';
import '../settings/reader_settings.dart';
import '../study/verse_study_sheet.dart';
import '../review/review_prompter.dart';
import 'plan_providers.dart';
import 'topical_plan_detail_screen.dart';

/// Um dia de plano por tema: o texto de cada passagem, a frase do dia e
/// "Concluí o dia N".
class TopicalPlanDayScreen extends ConsumerWidget {
  const TopicalPlanDayScreen({
    super.key,
    required this.planId,
    required this.day,
  });
  final String planId;
  final int day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(topicalPlanProvider(planId));
    final plan = async.value;
    if (plan == null || day < 1 || day > plan.days.length) {
      return async.isLoading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : topicalNotFound(context);
    }
    return _Day(plan: plan, day: day);
  }
}

class _Day extends ConsumerStatefulWidget {
  const _Day({required this.plan, required this.day});
  final TopicalPlan plan;
  final int day;

  @override
  ConsumerState<_Day> createState() => _DayState();
}

class _DayState extends ConsumerState<_Day> {
  bool _busy = false;

  String get _route => '/planos/tema/${widget.plan.id}/dia/${widget.day}';

  Future<void> _toggle(String enrollmentId, bool done) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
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
      final unlocked = await service.completeTopicalDay(
        enrollmentId,
        widget.day,
      );
      for (final a in unlocked) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(l.achievementUnlocked(achievementTitle(l, a))),
          ),
        );
      }
      final finished = await service.isTopicalFinished(
        enrollmentId,
        widget.plan.days.length,
      );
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

  void _open(BibleRef r) {
    final pos = ChapterPos(r.book, r.chapter);
    ref.read(readerSettingsProvider.notifier).setLastPosition(pos);
    final v = r.verseStart;
    if (v != null) ref.read(pendingVerseProvider.notifier).set(pos, v);
    ref.read(readerReturnProvider.notifier).set(_route);
    context.go('/biblia');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final d = widget.plan.days[widget.day - 1];
    final translation = ref.watch(
      readerSettingsProvider.select((s) => s.translationId),
    );
    final fontSize = ref.watch(
      readerSettingsProvider.select((s) => s.fontSize),
    );
    final body = theme.textTheme.bodyLarge?.copyWith(
      fontSize: fontSize,
      height: 1.5,
    );
    final enrollment = activeTopicalEnrollment(ref, widget.plan.id);
    final done =
        enrollment != null &&
        (ref.watch(planDaysDoneProvider(enrollment.id)).value ?? const {})
            .contains(widget.day);
    return Scaffold(
      appBar: AppBar(title: Text(l.dayN(widget.day))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Text(widget.plan.title, style: theme.textTheme.titleMedium),
          ),
          for (final raw in d.refs)
            if (parseReference(raw) case final r?)
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        format(r),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        ref.watch(refTextProvider((translation, r))).value ??
                            '…',
                        style: body,
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 56),
                          ),
                          onPressed: () => _open(r),
                          icon: const Icon(Icons.menu_book_outlined),
                          label: Text(l.openInReader),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          if (d.thought case final thought?) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                thought,
                style: body?.copyWith(fontStyle: FontStyle.italic),
              ),
            ),
          ],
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
