import 'package:flutter/material.dart';

import '../../core/theme/reader_palette.dart';
import '../../core/theme/sarca_theme.dart';
import '../../data/content/bible_repository.dart';
import '../../l10n/app_localizations.dart';
import 'highlight_scroll_view.dart';

/// Um versículo: número em destaque + texto, com rótulo próprio para o
/// TalkBack ("Versículo 16: …" ou "Versículos 18 a 19: …").
class VerseText extends StatelessWidget {
  const VerseText({
    super.key,
    required this.verse,
    required this.fontSize,
    required this.background,
    this.semanticsPrefix = '',
  });

  final Verse verse;

  /// Ex.: "NBV, " no lado a lado, para o TalkBack dizer qual tradução lê.
  final String semanticsPrefix;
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
      label: '$semanticsPrefix$semantics',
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

/// Índice do bloco que contém [verse] (inclusive dentro de um combinado).
int? blockIndexOf(List<Verse> verses, int verse) {
  final i = verses.indexWhere((v) => v.verse <= verse && verse <= v.verseEnd);
  return i < 0 ? null : i;
}

/// Capítulo inteiro, um bloco por versículo. O capítulo todo é montado de uma
/// vez (o maior, Salmo 119, tem 176 versículos), o que permite rolar até
/// [highlightVerse] e destacá-lo por 2 segundos.
class VerseList extends StatelessWidget {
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

  @override
  Widget build(BuildContext context) {
    final h = highlightVerse;
    return HighlightScrollView(
      itemCount: verses.length,
      itemSpacing: fontSize * 0.45,
      highlightIndex: h == null ? null : blockIndexOf(verses, h),
      onHighlightDone: onHighlightDone,
      itemBuilder: (_, i) => VerseText(
        verse: verses[i],
        fontSize: fontSize,
        background: background,
      ),
    );
  }
}
