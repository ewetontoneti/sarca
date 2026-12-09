import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/report/report_error.dart';
import 'package:sarca/features/today/devotional_screen.dart';

import '../../helpers/fake_bible_repository.dart';
import '../../helpers/fixed_clock.dart';
import '../../helpers/user_app.dart';

late List<Uri> launched;

Future<void> open(WidgetTester t, {bool emailApp = true, DateTime? now}) async {
  launched = [];
  await pumpUserApp(
    t,
    clock: now == null ? null : FixedClock(now),
    repo: FakeBibleRepository(versesPerChapter: 12),
    launcher: (uri) async {
      launched.add(uri);
      return emailApp;
    },
  );
}

Future<void> reportFromVerse(WidgetTester t) async {
  await t.tap(find.text('Bíblia'));
  await t.pumpAndSettle();
  await t.tap(find.textContaining('João 1:3 blivre').first);
  await t.pumpAndSettle();
  await t.tap(find.text('Reportar erro'));
  await t.pumpAndSettle();
}

void main() {
  test('reportErrorUri: destinatário, assunto e corpo com acentos e quebras de '
      'linha', () {
    final uri = reportErrorUri(
      where: 'João 3:16 (BLIVRE)',
      quoted: 'Porque Deus amou o mundo de tal maneira…',
      appVersion: '1.0.0 (1)',
    );
    expect(uri.scheme, 'mailto');
    expect(uri.path, 'contato@tonetisistemas.com.br');
    final text = uri.toString();
    expect(text, isNot(contains(' ')));
    expect(text, isNot(contains('+')));
    expect(text, contains('%0A'));
    final q = Uri.splitQueryString(uri.query);
    expect(q['subject'], 'Sarça — erro em João 3:16 (BLIVRE)');
    expect(
      q['body'],
      'Onde: João 3:16 (BLIVRE)\n'
      'Texto: Porque Deus amou o mundo de tal maneira…\n\n'
      'O que está errado?\n\n\n'
      '— Sarça 1.0.0 (1)',
    );
  });

  testWidgets(
    'ações do versículo → Reportar erro chama o lançador com a referência e '
    'a sigla',
    (t) async {
      await open(t);
      await reportFromVerse(t);
      expect(launched, hasLength(1));
      final q = Uri.splitQueryString(launched.single.query);
      expect(q['subject'], 'Sarça — erro em João 1:3 (BLIVRE)');
      expect(
        q['body'],
        startsWith(
          'Onde: João 1:3 (BLIVRE)\nTexto: '
          'João 1:3 blivre\n',
        ),
      );
      expect(find.byType(AlertDialog), findsNothing);
    },
  );

  testWidgets('sem app de e-mail: diálogo com o endereço e Copiar e-mail', (
    t,
  ) async {
    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await open(t, emailApp: false);
    await reportFromVerse(t);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('contato@tonetisistemas.com.br'), findsOneWidget);
    await t.tap(find.text('Copiar e-mail'));
    await t.pumpAndSettle();
    expect(copied, 'contato@tonetisistemas.com.br');
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('E-mail copiado'), findsOneWidget);
  });

  testWidgets('devocional tem Reportar erro no fim', (t) async {
    await open(t, now: DateTime(2026, 12, 25, 9));
    await t.tap(find.text('Hoje nasceu o Salvador'));
    await t.pumpAndSettle();
    final button = find.text('Reportar erro');
    await t.scrollUntilVisible(
      button,
      300,
      scrollable: find
          .descendant(
            of: find.byType(DevotionalScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.ensureVisible(button);
    await t.pumpAndSettle();
    await t.tap(button);
    await t.pumpAndSettle();
    final q = Uri.splitQueryString(launched.single.query);
    expect(
      q['subject'],
      'Sarça — erro em Devocional de 25/12 — Hoje nasceu '
      'o Salvador',
    );
    expect(q['body'], contains('Texto: '));
  });
}
