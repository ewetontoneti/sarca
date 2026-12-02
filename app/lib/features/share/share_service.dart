import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'share_templates.dart';

/// Desenha a imagem que está dentro do [RepaintBoundary] de [key] no tamanho
/// dela (1080 × 1350), mesmo que na tela apareça reduzida.
Future<Uint8List> captureBoundary(GlobalKey key) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 1);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

abstract class ShareService {
  /// Compartilha a imagem do versículo. [render] desenha o PNG.
  Future<void> shareVerseImage({
    required String text,
    required String reference,
    required ShareTemplate template,
    required Future<Uint8List> Function() render,
  });
}

class RealShareService implements ShareService {
  @override
  Future<void> shareVerseImage({
    required String text,
    required String reference,
    required ShareTemplate template,
    required Future<Uint8List> Function() render,
  }) async {
    final png = await render();
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/sarca-versiculo.png');
    await file.writeAsBytes(png, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        text: '$reference — app Sarça',
      ),
    );
  }
}

final shareServiceProvider = Provider<ShareService>(
  (ref) => RealShareService(),
);
