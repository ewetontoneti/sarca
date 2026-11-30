import 'package:flutter/material.dart';

import '../../core/theme/reader_palette.dart';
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

/// Lista de versículos de um capítulo, um bloco por versículo.
class VerseList extends StatelessWidget {
  const VerseList({
    super.key,
    required this.verses,
    required this.fontSize,
    required this.background,
    this.controller,
  });

  final List<Verse> verses;
  final double fontSize;
  final ReaderBackground background;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
      itemCount: verses.length,
      itemBuilder: (context, i) => Padding(
        padding: EdgeInsets.only(bottom: fontSize * 0.45),
        child: VerseText(
          verse: verses[i],
          fontSize: fontSize,
          background: background,
        ),
      ),
    );
  }
}
