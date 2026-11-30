import 'package:flutter/material.dart';

import '../../core/theme/reader_palette.dart';
import '../../data/content/bible_repository.dart';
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
class ParallelView extends StatelessWidget {
  const ParallelView({
    super.key,
    required this.rows,
    required this.leftLabel,
    required this.rightLabel,
    required this.fontSize,
    required this.background,
  });

  final List<AlignedRow> rows;
  final String leftLabel, rightLabel;
  final double fontSize;
  final ReaderBackground background;

  static const wideBreakpoint = 600.0;

  @override
  Widget build(BuildContext context) {
    final p = readerPalette(background);
    final labelStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
      color: p.verseNumber,
      fontWeight: FontWeight.w700,
    );
    Widget cell(Verse? v) => v == null
        ? const SizedBox.shrink()
        : VerseText(verse: v, fontSize: fontSize, background: background);

    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= wideBreakpoint;
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 48),
          itemCount: rows.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: wide
                    ? Row(
                        children: [
                          Expanded(child: Text(leftLabel, style: labelStyle)),
                          const SizedBox(width: 24),
                          Expanded(child: Text(rightLabel, style: labelStyle)),
                        ],
                      )
                    : Text('$leftLabel  ·  $rightLabel', style: labelStyle),
              );
            }
            final row = rows[i - 1];
            final gap = fontSize * 0.45;
            if (wide) {
              return Padding(
                padding: EdgeInsets.only(bottom: gap),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: cell(row.left)),
                    const SizedBox(width: 24),
                    Expanded(child: cell(row.right)),
                  ],
                ),
              );
            }
            return Padding(
              padding: EdgeInsets.only(bottom: gap * 1.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  cell(row.left),
                  if (row.right != null)
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.only(left: 12),
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(color: p.verseNumber, width: 3),
                        ),
                      ),
                      child: cell(row.right),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
