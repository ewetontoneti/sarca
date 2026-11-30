import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/data/content/content_db_installer.dart';

class _FakeAssets {
  _FakeAssets(this.version, this.db);
  String version;
  List<int> db;
  bool failDb = false;
  int dbLoads = 0;

  Future<ByteData> load(String key) async {
    if (key == ContentDbInstaller.versionAsset) {
      return ByteData.sublistView(
        Uint8List.fromList(utf8.encode('$version\n')),
      );
    }
    if (key == ContentDbInstaller.dbAsset) {
      dbLoads++;
      if (failDb) throw const FileSystemException('falha simulada');
      return ByteData.sublistView(Uint8List.fromList(db));
    }
    throw ArgumentError(key);
  }
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('sarca_inst'));
  tearDown(() => dir.deleteSync(recursive: true));

  ContentDbInstaller installer(_FakeAssets a) =>
      ContentDbInstaller(loadAsset: a.load, targetDir: dir);

  test('instala na primeira vez e não recopia na mesma versão', () async {
    final a = _FakeAssets('1', [1, 2, 3]);
    final f = await installer(a).ensureInstalled();
    expect(f.readAsBytesSync(), [1, 2, 3]);
    await installer(a).ensureInstalled();
    expect(a.dbLoads, 1);
  });

  test('recopia quando a versão do asset muda', () async {
    final a = _FakeAssets('1', [1]);
    await installer(a).ensureInstalled();
    a
      ..version = '2'
      ..db = [9, 9];
    final f = await installer(a).ensureInstalled();
    expect(f.readAsBytesSync(), [9, 9]);
    expect(File('${dir.path}/biblia.version').readAsStringSync(), '2');
  });

  test('falha na cópia mantém o banco anterior e a versão anterior', () async {
    final a = _FakeAssets('1', [1]);
    await installer(a).ensureInstalled();
    a
      ..version = '2'
      ..db = [2]
      ..failDb = true;
    await expectLater(
      installer(a).ensureInstalled(),
      throwsA(isA<FileSystemException>()),
    );
    expect(File('${dir.path}/biblia.sqlite').readAsBytesSync(), [1]);
    expect(File('${dir.path}/biblia.version').readAsStringSync(), '1');
    a.failDb = false;
    final f = await installer(a).ensureInstalled();
    expect(f.readAsBytesSync(), [2]);
  });

  test('falha na cópia não deixa arquivo temporário ocupando espaço', () async {
    File('${dir.path}/biblia.sqlite.tmp').writeAsBytesSync(List.filled(64, 1));
    final a = _FakeAssets('1', [1])..failDb = true;
    await expectLater(
      installer(a).ensureInstalled(),
      throwsA(isA<FileSystemException>()),
    );
    expect(File('${dir.path}/biblia.sqlite.tmp').existsSync(), isFalse);
  });

  test('banco sem arquivo de versão (cópia interrompida) é refeito', () async {
    File('${dir.path}/biblia.sqlite').writeAsBytesSync([7]);
    File('${dir.path}/biblia.sqlite.tmp').writeAsBytesSync([7, 7]);
    final a = _FakeAssets('1', [1, 2]);
    final f = await installer(a).ensureInstalled();
    expect(f.readAsBytesSync(), [1, 2]);
    expect(File('${dir.path}/biblia.sqlite.tmp').existsSync(), isFalse);
  });
}
