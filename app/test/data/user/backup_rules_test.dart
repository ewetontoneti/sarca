import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// O Backup automático do Android leva o banco do usuário e as preferências.
/// Só a Bíblia (que vem dentro do app) fica de fora.
void main() {
  const allowedExcludes = {
    'biblia.sqlite',
    'biblia.sqlite.tmp',
    'biblia.version',
  };
  const xmlDir = 'android/app/src/main/res/xml';

  for (final name in ['backup_rules.xml', 'data_extraction_rules.xml']) {
    test('$name exclui só os arquivos da Bíblia', () {
      final xml = File('$xmlDir/$name').readAsStringSync();
      final excludes = RegExp(
        r'<exclude\s+domain="([^"]+)"\s+path="([^"]+)"',
      ).allMatches(xml).toList();
      expect(excludes, isNotEmpty);
      for (final m in excludes) {
        expect(m.group(1), 'file', reason: 'domínio inesperado em $name');
        expect(allowedExcludes, contains(m.group(2)), reason: m.group(0));
      }
      expect(xml, isNot(contains('<include')), reason: 'include restringe');
      expect(xml, isNot(contains('sharedpref')));
      expect(xml, isNot(contains('user.sqlite')));
    });
  }

  test('manifesto liga as duas regras de backup', () {
    final m = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(m, contains('android:fullBackupContent="@xml/backup_rules"'));
    expect(
      m,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
    expect(m, isNot(contains('android:allowBackup="false"')));
  });

  test('user.sqlite fica na pasta de suporte (domínio file do backup)', () {
    final src = File(
      'lib/data/user/user_data_repository.dart',
    ).readAsStringSync();
    expect(
      src,
      matches(
        RegExp(
          r"getApplicationSupportDirectory\(\);\s*final db = UserDatabase\.open\(File\('\$\{dir\.path\}/user\.sqlite'\)\)",
        ),
      ),
    );
  });
}
