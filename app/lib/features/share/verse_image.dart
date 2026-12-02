import 'package:flutter/material.dart';

import 'share_templates.dart';

/// Tamanho da imagem (lógico = pixels, pixelRatio 1): retrato 4:5.
const kVerseImageSize = Size(1080, 1350);
const kVerseImagePadding = 96.0;
const kVerseLineHeight = 1.35;
const kShareLogoAsset = 'assets/brand/icon_foreground.png';

/// Área do texto do versículo dentro da imagem (o resto é referência e marca).
const kVerseTextBox = Size(
  1080 - 2 * kVerseImagePadding,
  1350 - 2 * kVerseImagePadding - 260,
);

TextStyle verseImageStyle(String fontFamily, double size, [Color? color]) =>
    TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      height: kVerseLineHeight,
      color: color,
    );

/// Maior tamanho de letra (de 2 em 2, entre [min] e [max]) em que [text]
/// cabe na caixa. Se nem [min] couber, devolve [min] e o texto é cortado
/// com "…" no fim.
double fitFontSize(
  String text, {
  required double maxWidth,
  required double maxHeight,
  required String fontFamily,
  double max = 72,
  double min = 34,
}) {
  for (var size = max; size >= min; size -= 2) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: verseImageStyle(fontFamily, size)),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    final fits = painter.height <= maxHeight;
    painter.dispose();
    if (fits) return size;
  }
  return min;
}

/// O texto entre aspas, como aparece na imagem.
String quoted(String text) => '“${text.trim()}”';

/// A imagem do versículo: texto entre aspas, referência (com a sigla) e a
/// marca Sarça no rodapé.
class VerseImage extends StatelessWidget {
  const VerseImage({
    super.key,
    required this.text,
    required this.reference,
    required this.template,
  });

  final String text;

  /// Ex.: "Lucas 2:11 · BLIVRE". Nunca é cortada.
  final String reference;
  final ShareTemplate template;

  @override
  Widget build(BuildContext context) {
    final t = template;
    final cross = t.align == TextAlign.center
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;
    return MediaQuery(
      // A imagem tem sempre o mesmo tamanho de letra, seja qual for o ajuste
      // de fonte do aparelho.
      data: const MediaQueryData(textScaler: TextScaler.noScaling),
      child: Container(
        width: kVerseImageSize.width,
        height: kVerseImageSize.height,
        decoration: BoxDecoration(color: t.background, gradient: t.gradient),
        padding: const EdgeInsets.all(kVerseImagePadding),
        child: Column(
          crossAxisAlignment: cross,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final body = quoted(text);
                  final size = fitFontSize(
                    body,
                    maxWidth: box.maxWidth,
                    maxHeight: box.maxHeight,
                    fontFamily: t.fontFamily,
                  );
                  final lines = (box.maxHeight / (size * kVerseLineHeight))
                      .floor()
                      .clamp(1, 1000);
                  return Align(
                    alignment: t.align == TextAlign.center
                        ? Alignment.center
                        : Alignment.centerLeft,
                    child: Text(
                      body,
                      textAlign: t.align,
                      maxLines: lines,
                      overflow: TextOverflow.ellipsis,
                      style: verseImageStyle(t.fontFamily, size, t.text),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 40),
            Text(
              reference,
              textAlign: t.align,
              style: TextStyle(
                fontFamily: t.fontFamily,
                fontSize: 40,
                fontWeight: FontWeight.bold,
                color: t.accent,
              ),
            ),
            const SizedBox(height: 48),
            Row(
              mainAxisAlignment: t.align == TextAlign.center
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                Image.asset(
                  kShareLogoAsset,
                  width: 88,
                  height: 88,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => const SizedBox(width: 88),
                ),
                const SizedBox(width: 8),
                Text(
                  'Sarça',
                  style: TextStyle(
                    fontFamily: 'Bricolage',
                    fontSize: 44,
                    fontWeight: FontWeight.w700,
                    color: t.accent,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
