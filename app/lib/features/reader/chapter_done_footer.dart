import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bible/chapter_nav.dart';
import '../../l10n/app_localizations.dart';
import '../progress/progress_texts.dart';
import '../progress/progress_providers.dart';
import '../review/review_prompter.dart';

/// Rodapé do capítulo: "Concluí este capítulo" ↔ "Capítulo lido" (desmarca).
/// Conquista nova aparece num SnackBar, sem som.
class ChapterDoneFooter extends ConsumerStatefulWidget {
  const ChapterDoneFooter({super.key, required this.pos});
  final ChapterPos pos;

  @override
  ConsumerState<ChapterDoneFooter> createState() => _ChapterDoneFooterState();
}

class _ChapterDoneFooterState extends ConsumerState<ChapterDoneFooter> {
  bool _busy = false;

  Future<void> _toggle(bool done) async {
    if (_busy) return;
    setState(() => _busy = true);
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final service = await ref.read(progressServiceProvider.future);
      if (done) {
        await service.uncompleteChapter(widget.pos);
      } else {
        final unlocked = await service.completeChapter(widget.pos);
        for (final a in unlocked) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(l.achievementUnlocked(achievementTitle(l, a))),
            ),
          );
        }
        unawaited(ref.read(reviewPrompterProvider).after(unlocked: unlocked));
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l.saveError)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final read = ref.watch(readChaptersOfBookProvider(widget.pos.book)).value;
    if (read == null) return const SizedBox(height: 72);
    final done = read.contains(widget.pos.chapter);
    final onPressed = _busy ? null : () => _toggle(done);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Center(
        child: done
            ? FilledButton.tonalIcon(
                onPressed: onPressed,
                style: _style,
                icon: const Icon(Icons.check),
                label: Text(l.chapterDone),
              )
            : FilledButton(
                onPressed: onPressed,
                style: _style,
                child: Text(l.markChapterDone),
              ),
      ),
    );
  }

  static final _style = FilledButton.styleFrom(
    minimumSize: const Size(240, 56),
    textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
    enableFeedback: false,
  );
}
