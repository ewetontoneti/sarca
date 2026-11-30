import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Copia o banco da Bíblia (asset) para a pasta do app de forma atômica:
/// escreve num arquivo temporário, renomeia por cima e só então grava a versão.
/// Uma cópia interrompida nunca deixa um banco pela metade com versão válida.
class ContentDbInstaller {
  ContentDbInstaller({required this.loadAsset, required this.targetDir});

  static const dbAsset = 'assets/db/biblia.sqlite';
  static const versionAsset = 'assets/db/biblia.version';

  final Future<ByteData> Function(String key) loadAsset;
  final Directory targetDir;

  File get _db => File('${targetDir.path}/biblia.sqlite');
  File get _tmp => File('${targetDir.path}/biblia.sqlite.tmp');
  File get _version => File('${targetDir.path}/biblia.version');

  Future<File> ensureInstalled() async {
    final assetVersion = utf8
        .decode(_bytes(await loadAsset(versionAsset)))
        .trim();
    final installed = _version.existsSync()
        ? _version.readAsStringSync().trim()
        : null;
    if (installed == assetVersion && _db.existsSync()) return _db;

    targetDir.createSync(recursive: true);
    try {
      final data = await loadAsset(dbAsset);
      await _tmp.writeAsBytes(_bytes(data), flush: true);
      if (_db.existsSync()) _db.deleteSync();
      // Journal/WAL do banco anterior não pode ser aplicado ao novo.
      for (final suffix in ['-journal', '-wal', '-shm']) {
        final f = File('${_db.path}$suffix');
        if (f.existsSync()) f.deleteSync();
      }
      await _tmp.rename(_db.path);
      await _version.writeAsString(assetVersion, flush: true);
    } catch (_) {
      if (_tmp.existsSync()) _tmp.deleteSync();
      rethrow;
    }
    return _db;
  }

  static Uint8List _bytes(ByteData d) =>
      d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes);
}
