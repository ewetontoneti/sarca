import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/bible/chapter_nav.dart';
import 'package:sarca/core/clock.dart';
import 'package:sarca/data/content/bible_repository.dart';
import 'package:sarca/features/about/credits_screen.dart';
import 'package:sarca/features/settings/reader_settings.dart';
import 'package:sarca/features/today/today_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_bible_repository.dart';
import '../../helpers/fixed_clock.dart';

Map<String, Object?> devo(String title) => {
  'title': title,
  'verse': {'ref': 'Jo 3:16', 'translation': 'nbv', 'text': 'x'},
  'body': ['corpo'],
  'application': 'a',
  'prayer': 'p',
};

final _files = {
  'assets/content/pt/devocionais.json': jsonEncode({
    '12-31': devo('Fim do ano'),
    '01-01': devo('Ano novo'),
    '02-29': devo('Dia extra'),
  }),
  'assets/content/pt/versiculos_do_dia.json': jsonEncode({
    '12-31': 'Lm 3:22-23',
    '01-01': 'Jo 3:16',
    '12-01': 'Mc 5:19',
    '12-02': 'Jo 3:16',
  }),
};

Future<ProviderContainer> container(
  DateTime now, {
  FakeBibleRepository? repo,
  String translation = 'blivre',
}) async {
  SharedPreferences.setMockInitialValues({'reader.translation': translation});
  final sp = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [
      bibleRepositoryProvider.overrideWith(
        (ref) async => repo ?? FakeBibleRepository(versesPerChapter: 30),
      ),
      sharedPreferencesProvider.overrideWithValue(sp),
      clockProvider.overrideWithValue(FixedClock(now)),
      assetTextLoaderProvider.overrideWithValue((k) async => _files[k]!),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  test(
    '31/12 23:59 traz o devocional 12-31; 01/01 00:01 traz o 01-01',
    () async {
      var c = await container(DateTime(2026, 12, 31, 23, 59));
      expect(
        (await c.read(todayDevotionalProvider.future))!.title,
        'Fim do ano',
      );
      c = await container(DateTime(2027, 1, 1, 0, 1));
      expect((await c.read(todayDevotionalProvider.future))!.title, 'Ano novo');
    },
  );

  test('dia sem devocional → null', () async {
    final c = await container(DateTime(2026, 7, 10, 9));
    expect(await c.read(todayDevotionalProvider.future), isNull);
  });

  test('29/02/2028 traz o 02-29', () async {
    final c = await container(DateTime(2028, 2, 29, 9));
    expect((await c.read(todayDevotionalProvider.future))!.title, 'Dia extra');
  });

  test('versículo do dia junta o intervalo Lm 3:22-23', () async {
    final c = await container(DateTime(2026, 12, 31, 9));
    final v = await c.read(verseOfDayProvider.future);
    expect(v.text, 'Lamentações 3:22 blivre Lamentações 3:23 blivre');
    expect(v.translationShort, 'BLIVRE');
    expect((v.ref.book, v.ref.chapter, v.ref.verseStart), (25, 3, 22));
  });

  test('versículo combinado 18-19 mostra o bloco, sem repetir', () async {
    final repo = FakeBibleRepository()
      ..setChapter('blivre', const ChapterPos(41, 5), const [
        Verse(17, 17, 'antes'),
        Verse(18, 19, 'bloco 18 e 19'),
      ]);
    final c = await container(DateTime(2026, 12, 1, 9), repo: repo);
    expect((await c.read(verseOfDayProvider.future)).text, 'bloco 18 e 19');
  });

  test('versículo ausente na tradução atual usa a BLIVRE', () async {
    final repo = FakeBibleRepository(versesPerChapter: 30)
      ..setChapter('nbv', const ChapterPos(43, 3), const [
        Verse(1, 1, 'só o primeiro'),
      ]);
    final c = await container(
      DateTime(2026, 12, 2, 9),
      repo: repo,
      translation: 'nbv',
    );
    final v = await c.read(verseOfDayProvider.future);
    expect(v.text, 'João 3:16 blivre');
    expect(v.translationShort, 'BLIVRE');
  });
}
