import 'dart:typed_data';

import 'package:sarca/features/share/share_service.dart';
import 'package:sarca/features/share/share_templates.dart';

typedef SharedImage = ({String text, String reference, ShareTemplate template});

/// Compartilhar falso: guarda os pedidos e não desenha a imagem.
class FakeShareService implements ShareService {
  final calls = <SharedImage>[];

  @override
  Future<void> shareVerseImage({
    required String text,
    required String reference,
    required ShareTemplate template,
    required Future<Uint8List> Function() render,
  }) async {
    calls.add((text: text, reference: reference, template: template));
  }
}
