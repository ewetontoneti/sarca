import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('relatório de falhas começa desligado (só a versão da loja liga)', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(
      RegExp(
        r'android:name="firebase_crashlytics_collection_enabled"\s+'
        r'android:value="false"',
      ).hasMatch(manifest),
      isTrue,
    );
  });
}
