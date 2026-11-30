import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:sarca/data/content/bible_repository.dart';

import 'fake_bible_repository.dart';

/// Overrides padrão para montar o app inteiro em testes de widget.
Future<List<Override>> testOverrides({FakeBibleRepository? repo}) async {
  final r = repo ?? FakeBibleRepository();
  return [
    bibleRepositoryProvider.overrideWith((ref) async => r),
  ];
}
