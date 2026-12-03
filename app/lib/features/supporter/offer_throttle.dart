import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/clock.dart';
import '../settings/reader_settings.dart';

/// Regra da oferta fora dos extras: nunca na 1ª semana de uso e, depois,
/// no máximo 1 vez a cada 7 dias.
class OfferThrottle {
  OfferThrottle(this._prefs, this._clock);
  final SharedPreferences _prefs;
  final Clock _clock;

  static const _firstSeen = 'offer.firstSeenAt';
  static const _lastShown = 'offer.lastShownAt';
  static const interval = Duration(days: 7);

  DateTime? _read(String k) {
    final v = _prefs.getInt(k);
    return v == null ? null : DateTime.fromMillisecondsSinceEpoch(v);
  }

  bool canShowPassive() {
    final now = _clock.now();
    final first = _read(_firstSeen);
    if (first == null) {
      _prefs.setInt(_firstSeen, now.millisecondsSinceEpoch);
      return false;
    }
    if (now.difference(first) < interval) return false;
    final last = _read(_lastShown);
    return last == null || now.difference(last) >= interval;
  }

  Future<void> markShown() =>
      _prefs.setInt(_lastShown, _clock.now().millisecondsSinceEpoch);
}

final offerThrottleProvider = Provider<OfferThrottle>(
  (ref) => OfferThrottle(
    ref.watch(sharedPreferencesProvider),
    ref.watch(clockProvider),
  ),
);
