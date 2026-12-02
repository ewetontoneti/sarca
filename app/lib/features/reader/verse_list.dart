import 'package:flutter/material.dart';

import '../../core/theme/reader_palette.dart';
import '../../core/theme/sarca_theme.dart';
import '../../data/content/bible_repository.dart';
import '../../data/user/user_data_repository.dart';
import '../../l10n/app_localizations.dart';
import 'highlight_colors.dart';
import 'highlight_scroll_view.dart';

/// Ação ao tocar num versículo (abre destaques, anotação, favorito, copiar).
typedef VerseTapCallback = void Function(Verse verse);

/// Um versículo: número em destaque + texto, com rótulo próprio para o
/// TalkBack ("Versículo 16: …", "…, com anotação, favorito"). Mostra o
/// destaque de cor, ✎ para anotação e ★ para favorito.
class VerseText extends StatelessWidget {
  const VerseText({
    super.key,
    required this.verse,
    required this.fontSize,
    required this.background,
    this.semanticsPrefix = '',
    this.highlightColor,
    this.hasNote = false,
    this.isFavorite = false,
    this.onTap,
  });

  final Verse verse;

  /// Ex.: "NBV, " no lado a lado, para o TalkBack dizer qual tradução lê.
  final String semanticsPrefix;
  final double fontSize;
  final ReaderBackground background;
  final Color? highlightColor;
  final bool hasNote;
  final bool isFavorite;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = readerPalette(background);
    final v = verse;
    final base = v.verseEnd == v.verse
        ? l.verseSemantics(v.verse, v.text)
        : l.verseRangeSemantics(v.verse, v.verseEnd, v.text);
    final label = [
      '$semanticsPrefix$base',
      if (hasNote) l.hasNoteSemantics,
      if (isFavorite) l.favoriteSemantics,
    ].join(', ');
    final marker = TextStyle(color: p.verseNumber, fontSize: fontSize * 0.8);

    Widget text = Text.rich(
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
          if (hasNote) TextSpan(text: ' ✎', style: marker),
          if (isFavorite) TextSpan(text: ' ★', style: marker),
        ],
      ),
      style: TextStyle(
        fontFamily: kBodyFont,
        fontSize: fontSize,
        height: 1.6,
        color: p.text,
      ),
    );
    if (highlightColor != null) {
      text = DecoratedBox(
        decoration: BoxDecoration(
          color: highlightColor,
          borderRadius: BorderRadius.circular(4),
        ),
        child: text,
      );
    }
    if (onTap != null) {
      text = InkWell(
        onTap: onTap,
        enableFeedback: false,
        borderRadius: BorderRadius.circular(4),
        child: text,
      );
    }
    return Semantics(
      label: label,
      button: onTap != null,
      excludeSemantics: true,
      onTap: onTap,
      child: text,
    );
  }
}

/// Monta o [VerseText] de [verse] com as marcas do capítulo.
VerseText markedVerseText({
  required Verse verse,
  required double fontSize,
  required ReaderBackground background,
  VerseMarks? marks,
  VerseTapCallback? onVerseTap,
  String semanticsPrefix = '',
}) {
  // Um bloco combinado (18-19) mostra a marca de qualquer versículo dele:
  // a outra tradução pode ter os versículos separados.
  final range = [for (var v = verse.verse; v <= verse.verseEnd; v++) v];
  final color = range.map((v) => marks?.colors[v]).nonNulls.firstOrNull;
  return VerseText(
    verse: verse,
    fontSize: fontSize,
    background: background,
    semanticsPrefix: semanticsPrefix,
    highlightColor: color == null ? null : highlightFill(color, background),
    hasNote: range.any((v) => marks?.notes.contains(v) ?? false),
    isFavorite: range.any((v) => marks?.favorites.contains(v) ?? false),
    onTap: onVerseTap == null ? null : () => onVerseTap(verse),
  );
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
    this.listeningVerse,
    this.marks,
    this.onVerseTap,
    this.footer,
  });

  final List<Verse> verses;
  final double fontSize;
  final ReaderBackground background;
  final int? highlightVerse;
  final VoidCallback? onHighlightDone;

  /// Versículo sendo lido em voz alta agora.
  final int? listeningVerse;
  final VerseMarks? marks;
  final VerseTapCallback? onVerseTap;

  /// Widget depois do último versículo (ex.: "Concluí este capítulo").
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final h = highlightVerse;
    return HighlightScrollView(
      itemCount: verses.length,
      itemSpacing: fontSize * 0.45,
      highlightIndex: h == null ? null : blockIndexOf(verses, h),
      onHighlightDone: onHighlightDone,
      activeIndex: listeningVerse == null
          ? null
          : blockIndexOf(verses, listeningVerse!),
      footer: footer,
      itemBuilder: (_, i) => markedVerseText(
        verse: verses[i],
        fontSize: fontSize,
        background: background,
        marks: marks,
        onVerseTap: onVerseTap,
      ),
    );
  }
}
