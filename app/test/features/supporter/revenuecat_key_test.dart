import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/supporter/supporter_providers.dart';

void main() {
  test('iPhone usa a chave da Apple', () {
    expect(
      revenueCatKeyFor(TargetPlatform.iOS, android: 'goog_x', ios: 'appl_y'),
      'appl_y',
    );
  });

  test('Android usa a chave da Play', () {
    expect(
      revenueCatKeyFor(
        TargetPlatform.android,
        android: 'goog_x',
        ios: 'appl_y',
      ),
      'goog_x',
    );
  });
}
