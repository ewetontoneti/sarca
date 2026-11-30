import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:sarca/features/about/credits_screen.dart';
import 'package:sarca/data/content/bible_repository.dart';
import 'package:sarca/features/settings/reader_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_bible_repository.dart';

/// Overrides padrão para montar o app inteiro em testes de widget.
/// [prefs] são os valores iniciais do SharedPreferences.
Future<List<Override>> testOverrides({
  FakeBibleRepository? repo,
  Map<String, Object> prefs = const {},
}) async {
  final r = repo ?? FakeBibleRepository();
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  return [
    bibleRepositoryProvider.overrideWith((ref) async => r),
    sharedPreferencesProvider.overrideWithValue(sp),
    // Lê os arquivos reais do projeto de forma síncrona (o rootBundle real
    // não termina dentro do relógio falso dos testes de widget).
    assetTextLoaderProvider.overrideWithValue(
      (key) => Future.sync(() => File(key).readAsStringSync()),
    ),
  ];
}
