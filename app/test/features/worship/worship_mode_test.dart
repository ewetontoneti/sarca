import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/features/reader/book_picker_screen.dart';
import 'package:sarca/app.dart';
import 'package:sarca/features/reader/verse_list.dart';
import 'package:sarca/features/settings/reader_settings.dart';
import 'package:sarca/features/today/today_screen.dart';
import 'package:sarca/features/worship/screen_awake.dart';
import 'package:sarca/features/worship/worship_mode_screen.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_screen_awake.dart';

Future<FakeScreenAwake> openWorship(
  WidgetTester t, {
  Map<String, Object> prefs = const {},
}) async {
  final awake = FakeScreenAwake();
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        ...await testOverrides(prefs: prefs),
        screenAwakeProvider.overrideWithValue(awake),
      ],
      child: const SarcaApp(),
    ),
  );
  await t.pumpAndSettle();
  await t.tap(find.text('Bíblia'));
  await t.pumpAndSettle();
  await t.tap(find.byTooltip('Modo culto'));
  await t.pumpAndSettle();
  return awake;
}

void main() {
  testWidgets('aba Hoje tem atalho para o modo culto', (t) async {
    final awake = FakeScreenAwake();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          ...await testOverrides(),
          screenAwakeProvider.overrideWithValue(awake),
        ],
        child: const SarcaApp(),
      ),
    );
    await t.pumpAndSettle();
    final shortcut = find.byKey(const ValueKey('today-worship'));
    await t.scrollUntilVisible(
      shortcut,
      300,
      scrollable: find
          .descendant(
            of: find.byType(TodayScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.pumpAndSettle();
    await t.tap(shortcut);
    await t.pumpAndSettle();
    expect(find.byType(WorshipModeScreen), findsOneWidget);
  });

  testWidgets('liga a tela acesa ao entrar e desliga ao sair', (t) async {
    final awake = await openWorship(t);
    expect(find.byType(WorshipModeScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(awake.calls, ['enable']);
    await t.tap(find.byTooltip('Sair do modo culto'));
    await t.pumpAndSettle();
    expect(find.byType(WorshipModeScreen), findsNothing);
    expect(awake.calls, ['enable', 'disable']);
  });

  testWidgets('voltar do Android sai do modo culto para a Bíblia', (t) async {
    final awake = await openWorship(t);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(WorshipModeScreen), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(awake.calls, ['enable', 'disable']);
  });

  testWidgets('letra mínima 32 sem mudar a preferência salva', (t) async {
    await openWorship(t, prefs: {'reader.fontSize': 20.0});
    expect(t.widget<VerseList>(find.byType(VerseList)).fontSize, 32);
    final c = ProviderScope.containerOf(
      t.element(find.byType(WorshipModeScreen)),
    );
    expect(c.read(readerSettingsProvider).fontSize, 20);
  });

  testWidgets('letra maior que 32 é mantida', (t) async {
    await openWorship(t, prefs: {'reader.fontSize': 36.0});
    expect(t.widget<VerseList>(find.byType(VerseList)).fontSize, 36);
  });

  testWidgets('botões grandes passam o capítulo', (t) async {
    await openWorship(
      t,
      prefs: {'reader.lastBook': 43, 'reader.lastChapter': 3},
    );
    expect(find.text('João 3'), findsOneWidget);
    await t.tap(find.byTooltip('Próximo capítulo'));
    await t.pumpAndSettle();
    expect(find.text('João 4'), findsOneWidget);
    await t.tap(find.byTooltip('Capítulo anterior'));
    await t.pumpAndSettle();
    expect(find.text('João 3'), findsOneWidget);
    final size = t.getSize(find.byTooltip('Próximo capítulo'));
    expect(size.height, greaterThanOrEqualTo(64));
  });

  testWidgets('escolher livro e capítulo continua no modo culto', (t) async {
    final awake = await openWorship(t);
    await t.tap(find.byTooltip('Escolher livro e capítulo'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.text('Salmos'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(BookPickerScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.ensureVisible(find.text('Salmos'));
    await t.pumpAndSettle();
    await t.tap(find.text('Salmos'));
    await t.pumpAndSettle();
    await t.tap(find.text('23'));
    await t.pumpAndSettle();
    expect(find.byType(WorshipModeScreen), findsOneWidget);
    expect(find.text('Salmos 23'), findsOneWidget);
    expect(awake.calls, ['enable']);
  });

  testWidgets('nenhum botão com som', (t) async {
    await openWorship(t);
    final buttons = t.widgetList<ButtonStyleButton>(
      find.byWidgetPredicate((w) => w is ButtonStyleButton),
    );
    expect(buttons, isNotEmpty);
    for (final b in buttons) {
      expect(b.style?.enableFeedback, isFalse);
    }
    for (final b in t.widgetList<IconButton>(find.byType(IconButton))) {
      expect(b.enableFeedback, isFalse);
    }
  });
}
