import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/supporter/offer_throttle.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fixed_clock.dart';

void main() {
  final start = DateTime(2026, 12, 1, 10);

  Future<(OfferThrottle, FixedClock)> make() async {
    SharedPreferences.setMockInitialValues({});
    final clock = FixedClock(start);
    return (OfferThrottle(await SharedPreferences.getInstance(), clock), clock);
  }

  test('nunca na 1ª semana desde o 1º uso', () async {
    final (o, clock) = await make();
    expect(o.canShowPassive(), isFalse); // grava o 1º uso
    clock.value = start.add(const Duration(days: 6));
    expect(o.canShowPassive(), isFalse);
    clock.value = start.add(const Duration(days: 7));
    expect(o.canShowPassive(), isTrue);
  });

  test('depois de exibido, só de novo 7 dias depois', () async {
    final (o, clock) = await make();
    o.canShowPassive();
    clock.value = start.add(const Duration(days: 8));
    expect(o.canShowPassive(), isTrue);
    await o.markShown();
    clock.value = start.add(const Duration(days: 14));
    expect(o.canShowPassive(), isFalse);
    clock.value = start.add(const Duration(days: 15));
    expect(o.canShowPassive(), isTrue);
  });
}
