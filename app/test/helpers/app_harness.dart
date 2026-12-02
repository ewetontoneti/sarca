import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:sarca/features/about/credits_screen.dart';
import 'package:sarca/data/content/bible_repository.dart';
import 'package:sarca/data/user/user_data_repository.dart';
import 'package:sarca/data/user/user_database.dart';
import 'package:sarca/features/listen/read_aloud_controller.dart';
import 'package:sarca/features/listen/speaker.dart';
import 'package:sarca/features/settings/reader_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_bible_repository.dart';
import 'fake_speaker.dart';

/// Overrides padrão para montar o app inteiro em testes de widget.
/// [prefs] são os valores iniciais do SharedPreferences. [userDb] permite ao
/// teste inspecionar o banco do usuário (padrão: um novo, em memória).
/// O override da Bíblia é sempre o primeiro da lista.
Future<List<Override>> testOverrides({
  FakeBibleRepository? repo,
  FakeSpeaker? speaker,
  Map<String, Object> prefs = const {},
  UserDatabase? userDb,
}) async {
  final r = repo ?? FakeBibleRepository();
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  return [
    bibleRepositoryProvider.overrideWith((ref) async => r),
    sharedPreferencesProvider.overrideWithValue(sp),
    userDatabaseProvider.overrideWith((ref) async {
      if (userDb != null) return userDb;
      final db = UserDatabase.forTesting(NativeDatabase.memory());
      ref.onDispose(db.close);
      return db;
    }),
    // Lê os arquivos reais do projeto de forma síncrona (o rootBundle real
    // não termina dentro do relógio falso dos testes de widget).
    assetTextLoaderProvider.overrideWithValue(
      (key) => Future.sync(() => File(key).readAsStringSync()),
    ),
    // Nada de voz de verdade nos testes.
    speakerProvider.overrideWithValue(speaker ?? FakeSpeaker()),
    audioInterruptionsProvider.overrideWithValue(const Stream.empty()),
  ];
}
