import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// O Backup automático do Android leva o banco do usuário e as preferências.
/// Fica de fora a Bíblia (vem dentro do app) e, da nuvem, o diário de oração
/// (LGPD: nunca vai para a nuvem; pode ir de um celular a outro direto).
const xmlDir = 'android/app/src/main/res/xml';

void main() {
  const allowedExcludes = {
    'biblia.sqlite',
    'biblia.sqlite.tmp',
    'biblia.version',
    'oracao.sqlite',
    'oracao.sqlite-journal',
  };
  const prayerFiles = ['oracao.sqlite', 'oracao.sqlite-journal'];

  String section(String xml, String tag) =>
      RegExp('<$tag>(.*?)</$tag>', dotAll: true).firstMatch(xml)!.group(1)!;

  test('diário de oração fora do backup na nuvem', () {
    final old = File('$xmlDir/backup_rules.xml').readAsStringSync();
    final rules = File('$xmlDir/data_extraction_rules.xml').readAsStringSync();
    for (final f in prayerFiles) {
      expect(old, contains('path="$f"'), reason: 'Android 11-: $f');
      expect(
        section(rules, 'cloud-backup'),
        contains('path="$f"'),
        reason: 'nuvem: $f',
      );
      expect(
        section(rules, 'device-transfer'),
        isNot(contains('path="$f"')),
        reason: 'celular a celular pode levar',
      );
    }
  });

  test('oracao.sqlite fica na pasta de suporte (domínio file)', () {
    final src = File('lib/data/prayer/prayer_database.dart').readAsStringSync();
    expect(src, contains("getApplicationSupportDirectory()"));
    expect(src, contains("'\${dir.path}/oracao.sqlite'"));
  });

  for (final name in ['backup_rules.xml', 'data_extraction_rules.xml']) {
    test('$name exclui só a Bíblia e o diário', () {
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
