import 'package:flutter/painting.dart';

import '../../core/theme/reader_palette.dart';

/// As 6 cores de destaque, na ordem gravada no banco (0..5):
/// amarelo, verde, azul, rosa, laranja, lilás.
const kHighlightBase = <Color>[
  Color(0xFFFFD54F),
  Color(0xFF81C784),
  Color(0xFF64B5F6),
  Color(0xFFF48FB1),
  Color(0xFFFFB74D),
  Color(0xFFB39DDB),
];

/// Cor de fundo do versículo destacado, já misturada ao fundo do leitor
/// (mais suave nos fundos escuros, para o texto claro continuar legível).
Color highlightFill(int color, ReaderBackground bg) {
  final alpha = isDarkBackground(bg) ? 0.30 : 0.45;
  return Color.alphaBlend(
    kHighlightBase[color].withValues(alpha: alpha),
    readerPalette(bg).background,
  );
}
