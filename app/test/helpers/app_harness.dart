import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:sarca/features/about/credits_screen.dart';
import 'package:sarca/core/clock.dart';
import 'package:sarca/features/review/review_prompter.dart';
import 'package:sarca/data/content/bible_repository.dart';
import 'package:sarca/data/user/user_data_repository.dart';
import 'package:sarca/data/prayer/prayer_database.dart';
import 'package:sarca/data/user/user_database.dart';
import 'package:sarca/features/listen/read_aloud_controller.dart';
import 'package:sarca/features/listen/speaker.dart';
import 'package:sarca/features/notifications/daily_sync.dart';
import 'package:sarca/features/notifications/notifier_port.dart';
import 'package:sarca/core/app_info.dart';
import 'package:sarca/features/report/report_error.dart';
import 'package:sarca/features/settings/reader_settings.dart';
import 'package:sarca/features/share/share_service.dart';
import 'package:sarca/features/supporter/supporter_providers.dart';
import 'package:sarca/features/widget/home_widget_port.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sarca/features/account/account_providers.dart';

import 'fake_auth.dart';
import 'fake_billing.dart';
import 'fake_cloud.dart';
import 'fake_review.dart';
import 'fake_bible_repository.dart';
import 'fake_home_widget.dart';
import 'fake_notifier.dart';
import 'fake_share_service.dart';
import 'fake_speaker.dart';

/// Overrides padrão para montar o app inteiro em testes de widget.
/// [prefs] são os valores iniciais do SharedPreferences. [userDb] permite ao
/// teste inspecionar o banco do usuário (padrão: um novo, em memória).
/// O override da Bíblia é sempre o primeiro da lista.
Future<List<Override>> testOverrides({
  FakeBibleRepository? repo,
  FakeSpeaker? speaker,
  FakeNotifier? notifier,
  FakeHomeWidget? homeWidget,
  FakeShareService? share,
  FakeBilling? billing,
  Future<bool> Function(Uri)? launcher,
  Future<String> Function()? timezone,
  Set<String> withoutDevotionals = const {},
  Map<String, Object> prefs = const {},
  UserDatabase? userDb,
  PrayerDatabase? prayerDb,
  FakeAuth? auth,
  FakeCloud? cloud,
  FakeReview? review,
  bool welcomeDone = true,
}) async {
  final r = repo ?? FakeBibleRepository();
  // Por padrão os testes já passaram das boas-vindas da 1ª abertura.
  SharedPreferences.setMockInitialValues({
    if (welcomeDone) 'welcome.done': true,
    ...prefs,
  });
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
    prayerDatabaseProvider.overrideWith((ref) async {
      if (prayerDb != null) return prayerDb;
      final db = PrayerDatabase.forTesting(NativeDatabase.memory());
      ref.onDispose(db.close);
      return db;
    }),
    // Lê os arquivos reais do projeto de forma síncrona (o rootBundle real
    // não termina dentro do relógio falso dos testes de widget).
    // [withoutDevotionals] tira dias ('MM-DD') do devocionais.json, para
    // testar "dia sem devocional" mesmo com o conteúdo completo.
    assetTextLoaderProvider.overrideWithValue(
      (key) => Future.sync(() {
        final text = File(key).readAsStringSync();
        if (withoutDevotionals.isEmpty || !key.endsWith('devocionais.json')) {
          return text;
        }
        final all = (jsonDecode(text) as Map)
          ..removeWhere((k, _) => withoutDevotionals.contains(k));
        return jsonEncode(all);
      }),
    ),
    // Nada de voz de verdade nos testes.
    speakerProvider.overrideWithValue(speaker ?? FakeSpeaker()),
    audioInterruptionsProvider.overrideWithValue(const Stream.empty()),
    appLeftProvider.overrideWithValue(const Stream.empty()),
    // Notificações falsas (permissão dada por padrão) e fuso sem mudança.
    notifierProvider.overrideWithValue(notifier ?? FakeNotifier()),
    deviceTimezoneProvider.overrideWithValue(timezone ?? () async => 'UTC'),
    // Widget da tela inicial falso.
    homeWidgetProvider.overrideWithValue(homeWidget ?? FakeHomeWidget()),
    // Compartilhar falso.
    shareServiceProvider.overrideWithValue(share ?? FakeShareService()),
    // Links (e-mail) não saem do teste; versão fixa.
    urlLauncherProvider.overrideWithValue(launcher ?? (_) async => true),
    appVersionProvider.overrideWith((ref) async => '1.0.0 (1)'),
    // Loja falsa (padrão: ainda não é Apoiador).
    billingProvider.overrideWithValue(billing ?? FakeBilling()),
    authProvider.overrideWithValue(auth ?? FakeAuth()),
    cloudProvider.overrideWithValue(cloud ?? FakeCloud()),
    // Avaliação da loja falsa e sem espera (nenhum timer pendente no teste).
    reviewPrompterProvider.overrideWith(
      (ref) => ReviewPrompter(
        review ?? FakeReview(),
        ref.read(sharedPreferencesProvider),
        ref.read(clockProvider).now,
        delay: Duration.zero,
      ),
    ),
  ];
}
