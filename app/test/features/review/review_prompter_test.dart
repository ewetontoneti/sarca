import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/progress/achievements.dart';
import 'package:sarca/features/review/review_prompter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_review.dart';

void main() {
  late FakeReview port;
  late SharedPreferences prefs;
  late ReviewPrompter prompter;
  final now = DateTime(2026, 12, 3, 9);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    port = FakeReview();
    prompter = ReviewPrompter(port, prefs, () => now, delay: Duration.zero);
  });

  test('7 dias de sequência pede a avaliação uma vez', () async {
    await prompter.after(unlocked: [AchievementCode.streak7]);
    expect(port.requests, 1);
    expect(prefs.getString(ReviewPrompter.key), now.toIso8601String());
  });

  test('plano concluído pede a avaliação', () async {
    await prompter.after(planFinished: true);
    expect(port.requests, 1);
  });

  test('depois de pedir uma vez, nunca pede de novo', () async {
    await prompter.after(unlocked: [AchievementCode.streak7]);
    await prompter.after(planFinished: true);
    await prompter.after(unlocked: [AchievementCode.streak7]);
    expect(port.requests, 1);
  });

  test('dois momentos ao mesmo tempo pedem uma vez só', () async {
    await Future.wait([
      prompter.after(unlocked: [AchievementCode.streak7]),
      prompter.after(planFinished: true),
    ]);
    expect(port.requests, 1);
  });

  test('outras conquistas não pedem', () async {
    await prompter.after(
      unlocked: [AchievementCode.firstChapter, AchievementCode.streak30],
    );
    expect(port.requests, 0);
  });

  test('loja indisponível não pede e tenta de novo no próximo momento',
      () async {
    port.available = false;
    await prompter.after(planFinished: true);
    expect(port.requests, 0);
    expect(prefs.getString(ReviewPrompter.key), isNull);
    port.available = true;
    await prompter.after(planFinished: true);
    expect(port.requests, 1);
  });
}
