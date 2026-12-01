import 'package:flutter/painting.dart';

/// Paleta da marca Sarça (spec 8.6).
abstract final class SarcaColors {
  static const vinho = Color(0xFF2A0D12);
  static const brasa = Color(0xFFFF6A2A);
  static const chama = Color(0xFFFFD27A);
  static const cinzaClara = Color(0xFFFBEEE3);

  /// Brasa escurecida para texto e botões no tema claro (contraste ≥ 4.5).
  static const brasaEscura = Color(0xFFB3400F);

  /// Vinho um pouco mais claro: cartão de destaque sobre o fundo vinho
  /// do tema escuro.
  static const vinhoClaro = Color(0xFF431820);

  /// Texto secundário no tema claro (contraste ≥ 7 sobre [cinzaClara]).
  static const terra = Color(0xFF5A3A30);
}
