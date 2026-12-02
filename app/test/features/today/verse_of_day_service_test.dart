import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/clock.dart';
import 'package:sarca/features/today/today_providers.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_bible_repository.dart';
import '../../helpers/fixed_clock.dart';

void main() {
  test('VerseOfDayService.forDay: mesmo resultado do provider de hoje para '
      '12-25 (Lc 2:11)', () async {
    final c = ProviderContainer(
      overrides: [
        ...await testOverrides(
          repo: FakeBibleRepository(versesPerChapter: 20),
        ),
        clockProvider.overrideWithValue(FixedClock(DateTime(2026, 12, 25, 9))),
      ],
    );
    addTearDown(c.dispose);
    final today = await c.read(verseOfDayProvider.future);
    final service = await c.read(verseOfDayServiceProvider.future);
    final v = await service.forDay('12-25', 'blivre');
    expect(v.ref, today.ref);
    expect(v.text, today.text);
    expect(v.text, 'Lucas 2:11 blivre');
    expect(v.translationShort, 'BLIVRE');
    final nbv = await service.forDay('12-25', 'nbv');
    expect(nbv.text, 'Lucas 2:11 nbv');
    expect(nbv.translationShort, 'NBV');
  });
}
