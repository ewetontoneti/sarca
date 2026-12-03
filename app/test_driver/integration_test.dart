import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Recebe as fotos das telas do celular virtual e grava em build/telas/.
Future<void> main() => integrationDriver(
  onScreenshot: (name, bytes, [args]) async {
    File('build/telas/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes);
    return true;
  },
);
