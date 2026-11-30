import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/reader_palette.dart';
import '../../core/theme/sarca_colors.dart';
import '../../core/theme/sarca_theme.dart';
import '../../data/content/bible_repository.dart';
import '../../l10n/app_localizations.dart';

/// Um versículo: número em destaque + texto, com rótulo próprio para o
/// TalkBack ("Versículo 16: …" ou "Versículos 18 a 19: …").
class VerseText extends StatelessWidget {
  const VerseText({
    super.key,
    required this.verse,
    required this.fontSize,
    required this.background,
  });

  final Verse verse;
  final double fontSize;
  final ReaderBackground background;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = readerPalette(background);
    final v = verse;
    final semantics = v.verseEnd == v.verse
        ? l.verseSemantics(v.verse, v.text)
        : l.verseRangeSemantics(v.verse, v.verseEnd, v.text);
    return Semantics(
      label: semantics,
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '${v.label} ',
              style: TextStyle(
                fontSize: fontSize * 0.62,
                fontWeight: FontWeight.w700,
                color: p.verseNumber,
              ),
            ),
            TextSpan(text: v.text),
          ],
        ),
        style: TextStyle(
          fontFamily: kBodyFont,
          fontSize: fontSize,
          height: 1.6,
          color: p.text,
        ),
      ),
    );
  }
}

/// Capítulo inteiro, um bloco por versículo. O capítulo todo é montado de uma
/// vez (o maior, Salmo 119, tem 176 versículos), o que permite rolar até
/// [highlightVerse] e destacá-lo por 2 segundos.
class VerseList extends StatefulWidget {
  const VerseList({
    super.key,
    required this.verses,
    required this.fontSize,
    required this.background,
    this.highlightVerse,
    this.onHighlightDone,
  });

  final List<Verse> verses;
  final double fontSize;
  final ReaderBackground background;
  final int? highlightVerse;
  final VoidCallback? onHighlightDone;

  static const highlightDuration = Duration(seconds: 2);

  @override
  State<VerseList> createState() => _VerseListState();
}

class _VerseListState extends State<VerseList> {
  final _keys = <int, GlobalKey>{};
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _scheduleHighlight();
  }

  @override
  void didUpdateWidget(VerseList old) {
    super.didUpdateWidget(old);
    if (widget.highlightVerse != old.highlightVerse) _scheduleHighlight();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int? _indexOf(int verse) {
    final i = widget.verses.indexWhere(
      (v) => v.verse <= verse && verse <= v.verseEnd,
    );
    return i < 0 ? null : i;
  }

  void _scheduleHighlight() {
    final h = widget.highlightVerse;
    _timer?.cancel();
    if (h == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final i = _indexOf(h);
      final ctx = i == null ? null : _keys[i]?.currentContext;
      if (ctx != null && ctx.mounted) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.15,
          duration: const Duration(milliseconds: 300),
        );
      }
    });
    _timer = Timer(
      VerseList.highlightDuration,
      () => widget.onHighlightDone?.call(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.highlightVerse;
    final hi = h == null ? null : _indexOf(h);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < widget.verses.length; i++)
            AnimatedContainer(
              key: _keys.putIfAbsent(i, GlobalKey.new),
              duration: const Duration(milliseconds: 400),
              margin: EdgeInsets.only(bottom: widget.fontSize * 0.45),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: i == hi
                    ? SarcaColors.chama.withValues(alpha: 0.3)
                    : null,
                borderRadius: BorderRadius.circular(6),
              ),
              child: VerseText(
                verse: widget.verses[i],
                fontSize: widget.fontSize,
                background: widget.background,
              ),
            ),
        ],
      ),
    );
  }
}
