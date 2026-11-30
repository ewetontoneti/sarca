import 'package:flutter/painting.dart';

import 'sarca_colors.dart';

/// Fundos do leitor (spec 8.2): neutros, sem cor saturada atrás do texto.
enum ReaderBackground { light, sepia, darkGray, black }

typedef ReaderPalette = ({Color background, Color text, Color verseNumber});

ReaderPalette readerPalette(ReaderBackground b) => switch (b) {
      ReaderBackground.light => (
          background: const Color(0xFFFFFFFF),
          text: const Color(0xFF1C1B1A),
          verseNumber: SarcaColors.brasaEscura,
        ),
      ReaderBackground.sepia => (
          background: const Color(0xFFF4ECD8),
          text: const Color(0xFF3B2F22),
          verseNumber: SarcaColors.brasaEscura,
        ),
      ReaderBackground.darkGray => (
          background: const Color(0xFF2B2B2B),
          text: const Color(0xFFE8E6E3),
          verseNumber: SarcaColors.chama,
        ),
      ReaderBackground.black => (
          background: const Color(0xFF000000),
          text: const Color(0xFFD9D6D2),
          verseNumber: SarcaColors.chama,
        ),
    };

bool isDarkBackground(ReaderBackground b) =>
    b == ReaderBackground.darkGray || b == ReaderBackground.black;
