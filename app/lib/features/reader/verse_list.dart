import 'package:flutter/material.dart';

import '../../core/theme/reader_palette.dart';
import '../../core/theme/sarca_theme.dart';
import '../../data/content/bible_repository.dart';
import '../../l10n/app_localizations.dart';

/// Lista de versículos, um bloco por versículo, com o número em destaque.
/// Cada bloco tem um rótulo próprio para o TalkBack ("Versículo 16: …").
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
    final l = AppLocalizations.of(context);
    final p = readerPalette(background);
    final textStyle = TextStyle(
      fontFamily: kBodyFont,
      fontSize: fontSize,
      height: 1.6,
      color: p.text,
    );
    final numberStyle = TextStyle(
      fontSize: fontSize * 0.62,
      fontWeight: FontWeight.w700,
      color: p.verseNumber,
    );

    return ListView.builder(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 48),
      itemCount: verses.length,
      itemBuilder: (context, i) {
        final v = verses[i];
        final semantics = v.verseEnd == v.verse
            ? l.verseSemantics(v.verse, v.text)
            : l.verseRangeSemantics(v.verse, v.verseEnd, v.text);
        return Padding(
          padding: EdgeInsets.only(bottom: fontSize * 0.45),
          child: Semantics(
            label: semantics,
            excludeSemantics: true,
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: '${v.label} ', style: numberStyle),
                TextSpan(text: v.text),
              ]),
              style: textStyle,
            ),
          ),
        );
      },
    );
  }
}
