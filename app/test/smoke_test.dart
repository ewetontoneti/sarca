import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/l10n/app_localizations.dart';

void main() {
  testWidgets('app builds', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(builder: (c) => Text(AppLocalizations.of(c).appTitle)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sarça'), findsOneWidget);
  });
}
