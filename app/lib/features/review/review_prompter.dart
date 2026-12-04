import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/clock.dart';
import '../../core/progress/achievements.dart';
import '../settings/reader_settings.dart';

/// A janela de avaliação da própria Play Store.
abstract class ReviewPort {
  Future<bool> isAvailable();
  Future<void> requestReview();
}

class InAppReviewPort implements ReviewPort {
  @override
  Future<bool> isAvailable() async {
    try {
      return await InAppReview.instance.isAvailable();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> requestReview() async {
    try {
      await InAppReview.instance.requestReview();
    } catch (_) {
      // A loja decide se mostra; falha aqui não atrapalha a pessoa.
    }
  }
}

final reviewPortProvider = Provider<ReviewPort>((ref) => InAppReviewPort());

/// Pede a nota na loja no momento certo (spec 8.7): ao completar 7 dias de
/// sequência ou terminar um plano. Nunca na abertura e uma vez só.
class ReviewPrompter {
  ReviewPrompter(
    this._port,
    this._prefs,
    this._now, {
    this.delay = const Duration(seconds: 2),
  });

  static const key = 'review.askedAt';

  final ReviewPort _port;
  final SharedPreferences _prefs;
  final DateTime Function() _now;

  /// Espera o aviso da conquista aparecer antes de abrir a janela da loja.
  final Duration delay;
  bool _asking = false;

  /// Chamado logo depois de gravar um progresso: [unlocked] são as conquistas
  /// que acabaram de ser liberadas; [planFinished], se o plano terminou agora.
  Future<void> after({
    Iterable<AchievementCode> unlocked = const [],
    bool planFinished = false,
  }) async {
    if (!planFinished && !unlocked.contains(AchievementCode.streak7)) return;
    if (_asking || _prefs.getString(key) != null) return;
    _asking = true;
    try {
      if (!await _port.isAvailable()) return;
      await _prefs.setString(key, _now().toIso8601String());
      await Future<void>.delayed(delay);
      await _port.requestReview();
    } finally {
      _asking = false;
    }
  }
}

final reviewPrompterProvider = Provider<ReviewPrompter>(
  (ref) => ReviewPrompter(
    ref.read(reviewPortProvider),
    ref.read(sharedPreferencesProvider),
    ref.read(clockProvider).now,
  ),
);
