import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/bible/chapter_nav.dart';
import 'package:sarca/data/content/bible_repository.dart';
import 'package:sarca/data/content/content_database.dart';
import 'package:sarca/features/share/share_templates.dart';
import 'package:sarca/features/share/verse_image.dart';

Future<ByteData> fontBytes(String path) async =>
    ByteData.sublistView(File(path).readAsBytesSync());

void main() {
  late ContentDatabase db;
  late BibleRepository repo;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // A fonte de verdade: com a fonte de teste as letras são quadradas.
    await (FontLoader('Atkinson')
          ..addFont(fontBytes('assets/fonts/AtkinsonHyperlegible-Regular.ttf')))
        .load();
    final copy = File(
      '${Directory.systemTemp.createTempSync('sarca_share').path}/b.sqlite',
    );
    File('assets/db/biblia.sqlite').copySync(copy.path);
    db = ContentDatabase(NativeDatabase(copy));
    repo = BibleRepository(db);
  });
  tearDownAll(() => db.close());

  Future<String> verse(String t, int book, int chapter, int v) async {
    final verses = await repo.chapter(t, ChapterPos(book, chapter));
    return verses.firstWhere((x) => x.verse <= v && x.verseEnd >= v).text;
  }

  double fit(String text, ShareTemplate t) => fitFontSize(
    quoted(text),
    maxWidth: kVerseTextBox.width,
    maxHeight: kVerseTextBox.height,
    fontFamily: t.fontFamily,
  );

  test('kShareTemplates tem 6 modelos com ids únicos', () {
    expect(kShareTemplates.map((t) => t.id), [
      'brasa',
      'areia',
      'sepia',
      'noite',
      'chama',
      'simples',
    ]);
    expect(shareTemplateById('nada').id, 'brasa');
  });

  test('fitFontSize: versículo curto (Jo 11:35) usa 72', () async {
    final text = await verse('blivre', 43, 11, 35);
    expect(fit(text, kShareTemplates.first), 72);
  });

  test(
    'fitFontSize: Et 8:9 (texto real do banco) cabe nos 6 modelos com ≥ 34',
    () async {
      for (final tr in ['blivre', 'nbv']) {
        final text = quoted(await verse(tr, 17, 8, 9));
        for (final t in kShareTemplates) {
          final size = fit(text, t);
          expect(size, greaterThanOrEqualTo(34), reason: '$tr ${t.id}');
          // Cabe de verdade nesse tamanho (não foi cortado).
          final painter = TextPainter(
            text: TextSpan(
              text: text,
              style: verseImageStyle(t.fontFamily, size),
            ),
            textDirection: TextDirection.ltr,
          )..layout(maxWidth: kVerseTextBox.width);
          expect(
            painter.height,
            lessThanOrEqualTo(kVerseTextBox.height),
            reason: '$tr ${t.id} $size',
          );
          painter.dispose();
        }
      }
    },
  );

  testWidgets(
    'VerseImage mostra texto, "Lucas 2:11 · BLIVRE" e a marca, sem overflow',
    (t) async {
      t.view.physicalSize = kVerseImageSize;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      for (final template in kShareTemplates) {
        await t.pumpWidget(
          MaterialApp(
            home: VerseImage(
              text: 'Lucas 2:11 blivre',
              reference: 'Lucas 2:11 · BLIVRE',
              template: template,
            ),
          ),
        );
        expect(find.text('“Lucas 2:11 blivre”'), findsOneWidget);
        expect(find.text('Lucas 2:11 · BLIVRE'), findsOneWidget);
        expect(find.text('Sarça'), findsOneWidget);
        expect(t.takeException(), isNull, reason: template.id);
      }
    },
  );
}
