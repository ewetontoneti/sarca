import 'package:flutter/material.dart';

import '../../core/theme/reader_palette.dart';
import '../../data/content/bible_repository.dart';
import 'highlight_scroll_view.dart';
import '../../data/user/user_data_repository.dart';
import 'verse_list.dart';

typedef AlignedRow = ({int verse, Verse? left, Verse? right});

/// Alinha dois capítulos pelo número inicial de cada versículo.
/// Um combinado "1-2" ocupa a linha 1; a linha 2 do mesmo lado fica vazia.
List<AlignedRow> alignVerses(List<Verse> left, List<Verse> right) {
  final l = {for (final v in left) v.verse: v};
  final r = {for (final v in right) v.verse: v};
  final numbers = {...l.keys, ...r.keys}.toList()..sort();
  return [for (final n in numbers) (verse: n, left: l[n], right: r[n])];
}

/// Duas traduções lado a lado. Abaixo de 600 dp, empilha (esquerda em cima).
/// Com [highlightVerse], rola até a linha desse versículo e a destaca.
class ParallelView extends StatelessWidget {
  const ParallelView({
    super.key,
    required this.rows,
    required this.leftLabel,
    required this.rightLabel,
    required this.fontSize,
    required this.background,
    this.highlightVerse,
    this.onHighlightDone,
    this.marks,
    this.onLeftTap,
    this.onRightTap,
    this.footer,
  });

  final List<AlignedRow> rows;
  final String leftLabel, rightLabel;
  final double fontSize;
  final ReaderBackground background;
  final int? highlightVerse;
  final VoidCallback? onHighlightDone;

  /// Marcas do capítulo (valem para as duas colunas: mesma numeração).
  final VerseMarks? marks;
  final VerseTapCallback? onLeftTap, onRightTap;

  /// Depois da última linha (ex.: "Concluí este capítulo").
  final Widget? footer;

  static const wideBreakpoint = 600.0;

  /// Linha (contando o cabeçalho como 0) que contém [verse].
  int? _rowIndexOf(int verse) {
    final i = rows.indexWhere((r) {
      bool covers(Verse? v) =>
          v != null && v.verse <= verse && verse <= v.verseEnd;
      return covers(r.left) || covers(r.right);
    });
    return i < 0 ? null : i + 1;
  }

  @override
  Widget build(BuildContext context) {
    final p = readerPalette(background);
    final labelStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
      color: p.verseNumber,
      fontWeight: FontWeight.w700,
    );
    Widget cell(Verse? v, String label, VerseTapCallback? onTap) => v == null
        ? const SizedBox.shrink()
        : markedVerseText(
            verse: v,
            fontSize: fontSize,
            background: background,
            marks: marks,
            onVerseTap: onTap,
            semanticsPrefix: '$label, ',
          );
    final h = highlightVerse;

    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= wideBreakpoint;
        return HighlightScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 48),
          itemCount: rows.length + 1,
          itemSpacing: fontSize * (wide ? 0.45 : 0.7),
          highlightIndex: h == null ? null : _rowIndexOf(h),
          onHighlightDone: onHighlightDone,
          footer: footer,
          itemBuilder: (context, i) {
            if (i == 0) {
              return wide
                  ? Row(
                      children: [
                        Expanded(child: Text(leftLabel, style: labelStyle)),
                        const SizedBox(width: 24),
                        Expanded(child: Text(rightLabel, style: labelStyle)),
                      ],
                    )
                  : Text('$leftLabel  ·  $rightLabel', style: labelStyle);
            }
            final row = rows[i - 1];
            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: cell(row.left, leftLabel, onLeftTap)),
                  const SizedBox(width: 24),
                  Expanded(child: cell(row.right, rightLabel, onRightTap)),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                cell(row.left, leftLabel, onLeftTap),
                if (row.right != null)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.only(left: 12),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(color: p.verseNumber, width: 3),
                      ),
                    ),
                    child: cell(row.right, rightLabel, onRightTap),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
