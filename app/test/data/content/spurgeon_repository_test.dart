import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/data/content/content_repository.dart';

void main() {
  final repo = ContentRepository((k) async => File(k).readAsString());

  test('1º de janeiro: manhã em Js 5:12', () async {
    final d = await repo.spurgeon('2027-01-01');
    expect(d!.morning.ref, 'Js 5:12');
    expect(d.evening.body, isNotEmpty);
  });

  test('29 de fevereiro existe', () async {
    expect(await repo.spurgeon('2028-02-29'), isNotNull);
  });
}
