import 'package:flutter/material.dart';

import '../../core/theme/sarca_colors.dart';

/// Um modelo de imagem para compartilhar o versículo.
class ShareTemplate {
  const ShareTemplate({
    required this.id,
    required this.name,
    required this.background,
    required this.text,
    required this.accent,
    this.gradient,
    this.fontFamily = 'Atkinson',
    this.align = TextAlign.center,
  });

  final String id;
  final String name;
  final Color background;
  final Gradient? gradient;
  final Color text;

  /// Cor da referência e da marca.
  final Color accent;
  final String fontFamily;
  final TextAlign align;
}

/// Os 6 modelos, nesta ordem.
const kShareTemplates = <ShareTemplate>[
  ShareTemplate(
    id: 'brasa',
    name: 'Brasa',
    background: SarcaColors.vinho,
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [SarcaColors.vinho, Color(0xFF5A1A22)],
    ),
    text: SarcaColors.cinzaClara,
    accent: SarcaColors.chama,
  ),
  ShareTemplate(
    id: 'areia',
    name: 'Areia',
    background: SarcaColors.cinzaClara,
    text: SarcaColors.vinho,
    // Brasa escura: a Brasa pura some sobre o fundo claro.
    accent: SarcaColors.brasaEscura,
  ),
  ShareTemplate(
    id: 'sepia',
    name: 'Sépia',
    background: Color(0xFFF4ECD8),
    text: Color(0xFF3B2F22),
    accent: SarcaColors.brasaEscura,
  ),
  ShareTemplate(
    id: 'noite',
    name: 'Noite',
    background: Color(0xFF121212),
    text: SarcaColors.cinzaClara,
    accent: SarcaColors.chama,
  ),
  ShareTemplate(
    id: 'chama',
    name: 'Chama',
    background: SarcaColors.brasa,
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [SarcaColors.brasa, SarcaColors.chama],
    ),
    text: SarcaColors.vinho,
    accent: SarcaColors.vinho,
  ),
  ShareTemplate(
    id: 'simples',
    name: 'Simples',
    background: Color(0xFFFFFFFF),
    text: Color(0xFF222222),
    accent: SarcaColors.vinho,
    align: TextAlign.start,
  ),
];

ShareTemplate shareTemplateById(String? id) => kShareTemplates.firstWhere(
  (t) => t.id == id,
  orElse: () => kShareTemplates.first,
);
