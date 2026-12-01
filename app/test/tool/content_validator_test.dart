import 'package:flutter_test/flutter_test.dart';
import 'package:sarca/core/content/content_day.dart';

import '../../tool/content/content_validator.dart';

/// Bíblia mínima: (tradução, livro, cap, vers) → texto. 18-19 combinado em
/// Mc 5 na BLIVRE.
const _bible = {
  ('blivre', 43, 3, 16): 'Porque Deus amou o mundo de tal maneira…',
  ('blivre', 43, 3, 17): 'Porque Deus não enviou seu Filho ao mundo.',
  ('nbv', 43, 3, 16):
      'Porque Deus amou tanto o mundo que deu o seu Filho, “o único”.',
  ('nbv', 43, 3, 17): 'Deus não mandou o seu Filho para condenar.',
  ('blivre', 45, 8, 28): 'E sabemos que todas as coisas contribuem.',
  ('blivre', 25, 3, 22): 'As misericórdias do Senhor.',
  ('blivre', 25, 3, 23): 'Novas são a cada manhã.',
  // Só na NBV: a referência do versículo-chave precisa existir na BLIVRE.
  ('nbv', 19, 23, 1): 'O Senhor é o meu pastor.',
};

({int verse, String text})? lookup(String tr, int b, int c, int v) {
  final t = _bible[(tr, b, c, v)];
  return t == null ? null : (verse: v, text: t);
}

Map<String, Object?> allVerses([String ref = 'Jo 3:16']) => {
  for (final k in allContentDayKeys()) k: ref,
};

String words(int n) => List.filled(n, 'palavra').join(' ');

Map<String, Object?> devo({
  String ref = 'Jo 3:16',
  String translation = 'nbv',
  String? text,
  List<String>? body,
  String application = 'Agradeça hoje.',
  String prayer = 'Senhor, obrigado pelo teu amor. Amém.',
  String title = 'O amor de Deus',
}) => {
  'title': title,
  'verse': {
    'ref': ref,
    'translation': translation,
    'text': text ?? _bible[('nbv', 43, 3, 16)],
  },
  'body': body ?? [words(160)],
  'application': application,
  'prayer': prayer,
};

List<ContentError> run({
  Map<String, Object?>? devotionals,
  Map<String, Object?>? verses,
  bool requireAll = false,
}) => validateContent(
  devotionals: devotionals ?? {},
  versesOfDay: verses ?? allVerses(),
  lookup: lookup,
  requireAllDevotionals: requireAll,
);

void main() {
  test('conteúdo correto passa', () {
    expect(run(devotionals: {'12-02': devo()}), isEmpty);
  });

  test('referência inexistente falha', () {
    final v = allVerses()..['03-10'] = 'Jo 3:99';
    final e = run(verses: v);
    expect(e, hasLength(1));
    expect(e.single.where, contains('03-10'));
    expect(e.single.message, contains('Jo 3:99'));
  });

  test('citação com palavra trocada falha', () {
    final e = run(
      devotionals: {
        '12-02': devo(
          text:
              'Porque Deus amou muito o mundo que deu o seu Filho, “o único”.',
        ),
      },
    );
    expect(e, hasLength(1));
    expect(e.single.message, contains('NBV'));
  });

  test('citação com aspas retas, espaço duro e quebra de linha passa', () {
    final e = run(
      devotionals: {
        '12-02': devo(
          text:
              'Porque Deus amou tanto o mundo\nque deu o seu Filho, "o único" .',
        ),
      },
    );
    expect(e, isEmpty);
  });

  test('intervalo Jo 3:16-17 junta os dois versículos com espaço', () {
    final text = '${_bible[('nbv', 43, 3, 16)]} ${_bible[('nbv', 43, 3, 17)]}';
    expect(
      run(
        devotionals: {'12-02': devo(ref: 'Jo 3:16-17', text: text)},
      ),
      isEmpty,
    );
  });

  test('faltando 02-29 em versesOfDay falha', () {
    final v = allVerses()..remove('02-29');
    expect(run(verses: v).single.message, contains('02-29'));
  });

  test('"rezar" em qualquer campo falha', () {
    final e = run(
      devotionals: {'12-02': devo(application: 'Vamos rezar juntos.')},
    );
    expect(e.single.message, contains('rezar'));
  });

  test('outras formas de "rezar" também falham', () {
    for (final w in ['rezava', 'reze', 'rezei', 'rezemos', 'Rezaram']) {
      final e = run(devotionals: {'12-02': devo(application: 'Ele $w ali.')});
      expect(e, isNotEmpty, reason: w);
    }
  });

  test('versículo-chave que não existe na BLIVRE falha', () {
    final e = run(
      devotionals: {
        '12-02': devo(ref: 'Sl 23:1', text: 'O Senhor é o meu pastor.'),
      },
    );
    expect(e, isNotEmpty);
    expect(e.first.message, contains('Sl 23:1'));
  });

  test('"você" na oração falha; na reflexão passa', () {
    expect(
      run(devotionals: {'12-02': devo(prayer: 'Senhor, você é bom.')}),
      hasLength(1),
    );
    expect(
      run(
        devotionals: {
          '12-02': devo(body: ['Você é amado. ${words(160)}']),
        },
      ),
      isEmpty,
    );
  });

  test('reflexão com 149 palavras falha; com 150 passa', () {
    expect(
      run(
        devotionals: {
          '12-02': devo(body: [words(149)]),
        },
      ),
      hasLength(1),
    );
    expect(
      run(
        devotionals: {
          '12-02': devo(body: [words(100), words(50)]),
        },
      ),
      isEmpty,
    );
    expect(
      run(
        devotionals: {
          '12-02': devo(body: [words(251)]),
        },
      ),
      hasLength(1),
    );
  });

  test('referência entre parênteses no texto é conferida', () {
    expect(
      run(
        devotionals: {
          '12-02': devo(body: ['Tudo coopera (Rm 8:28). ${words(160)}']),
        },
      ),
      isEmpty,
    );
    final e = run(
      devotionals: {
        '12-02': devo(body: ['Tudo coopera (Rm 8:99). ${words(160)}']),
      },
    );
    expect(e.single.message, contains('Rm 8:99'));
  });

  test('requireAllDevotionals exige as 366 chaves', () {
    final e = run(devotionals: {'12-02': devo()}, requireAll: true);
    expect(e, hasLength(365));
  });

  test('chave fora do formato MM-DD falha; título vazio falha', () {
    expect(run(devotionals: {'13-01': devo()}), isNotEmpty);
    expect(run(devotionals: {'12-02': devo(title: ' ')}), hasLength(1));
  });

  test('contentDayKey usa a data local', () {
    expect(contentDayKey(DateTime(2026, 12, 31, 23, 59)), '12-31');
    expect(contentDayKey(DateTime(2027, 1, 1, 0, 1)), '01-01');
    expect(contentDayKey(DateTime(2028, 2, 29, 8)), '02-29');
  });

  test('allContentDayKeys: 366 únicas, de 01-01 a 12-31', () {
    final k = allContentDayKeys();
    expect(k, hasLength(366));
    expect(k.toSet(), hasLength(366));
    expect((k.first, k.last), ('01-01', '12-31'));
    expect(k, contains('02-29'));
  });
}
