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

/// Mc 5:18-19 é um bloco só (combinado) na BLIVRE.
const _combinedText = 'Entrando ele no barco, Jesus lhe disse: vai.';

({int verse, String text})? lookup(String tr, int b, int c, int v) {
  if ((tr, b, c) == ('blivre', 41, 5) && (v == 18 || v == 19)) {
    return (verse: 18, text: _combinedText);
  }
  // Capítulos inteiros usados nos planos (só o versículo 1 importa).
  if (tr == 'blivre' && b == 40 && v == 1 && c >= 5 && c <= 7) {
    return (verse: 1, text: 'Mateus $c.');
  }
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

  // ---- Plano 7: regras novas ----

  test('devocional: versículo-chave repetido em duas datas é erro com as duas '
      'datas', () {
    final e = run(
      devotionals: {
        '12-02': devo(),
        '12-03': devo(title: 'Outro título'),
      },
    );
    expect(e, hasLength(1));
    expect(e.single.where, contains('12-03'));
    expect(e.single.message, contains('12-02'));
  });

  test('devocional: título repetido é erro', () {
    final e = run(
      devotionals: {
        '12-02': devo(),
        '12-03': devo(
          ref: 'Jo 3:17',
          text: 'Deus não mandou o seu Filho para condenar.',
        ),
      },
    );
    expect(e, hasLength(1));
    expect(e.single.message, contains('título'));
  });

  test(
    'devocional: citação de versículo combinado 18-19 pela metade é erro',
    () {
      Map<String, Object?> combined(String ref, String text) => {
        '12-02': devo(ref: ref, translation: 'blivre', text: text),
      };
      expect(
        run(devotionals: combined('Mc 5:19', 'Jesus disse: vai.')),
        isNotEmpty,
      );
      expect(run(devotionals: combined('Mc 5:18-19', _combinedText)), isEmpty);
    },
  );

  test('devocional: aspas curvas e espaço antes da pontuação não acusam erro '
      'falso', () {
    final e = run(
      devotionals: {
        '12-02': devo(
          text:
              'Porque Deus amou tanto o mundo que deu o seu Filho, "o único" .',
        ),
      },
    );
    expect(e, isEmpty);
  });

  test('especial: chave desconhecida é erro; requireAll exige os 4', () {
    final e = validateContent(
      devotionals: {},
      versesOfDay: allVerses(),
      lookup: lookup,
      specialDevotionals: {
        'pascoa': devo(),
        'carnaval': devo(title: 'X'),
      },
      requireAll: true,
    );
    expect(e.any((x) => x.where.contains('carnaval')), isTrue);
    for (final k in ['sexta-santa', 'dia-das-maes', 'dia-dos-pais']) {
      expect(e.any((x) => x.message == 'falta $k'), isTrue, reason: k);
    }
  });

  Map<String, Object?> reading({
    String ref = 'Jo 3:16',
    String verseText = 'Porque Deus amou o mundo de tal maneira…',
    List<String>? body,
    List<Map<String, String>>? notes,
  }) => {
    'ref': ref,
    'translation': 'blivre',
    'verseText': verseText,
    'body': body ?? ['${words(250)} [1]'],
    'notes':
        notes ??
        [
          {'mark': '1', 'text': 'Termo antigo.'},
        ],
  };

  List<ContentError> runSpurgeon(Map<String, Object?> s, {bool all = false}) =>
      validateContent(
        devotionals: {},
        versesOfDay: allVerses(),
        lookup: lookup,
        spurgeon: s,
        requireAll: all,
      );

  test('spurgeon: trecho exato do versículo passa; trecho alterado falha', () {
    expect(
      runSpurgeon({
        '01-01': {
          'manha': reading(verseText: 'Deus amou o mundo'),
          'noite': reading(verseText: 'Deus amou a terra'),
        },
      }).single.message,
      contains('não é trecho'),
    );
  });

  test('spurgeon: leitura correta passa', () {
    expect(
      runSpurgeon({
        '01-01': {'manha': reading(), 'noite': reading()},
      }),
      isEmpty,
    );
  });

  test(
    'spurgeon: [2] sem nota, nota sem uso e verso que não bate são erros',
    () {
      final e = runSpurgeon({
        '01-01': {
          'manha': reading(body: ['${words(250)} [1] [2]']),
          'noite': reading(verseText: 'Texto errado.', body: [words(250)]),
        },
      });
      expect(e.any((x) => x.message.contains('[2] sem nota')), isTrue);
      expect(e.any((x) => x.message.contains('nota 1 não é usada')), isTrue);
      expect(e.any((x) => x.message.contains('não é trecho')), isTrue);
    },
  );

  test('spurgeon: --require-all exige 366 dias com manhã e noite, inclusive '
      '02-29', () {
    final e = runSpurgeon({
      '01-01': {'manha': reading(), 'noite': reading()},
      '01-02': {'manha': reading()},
    }, all: true);
    expect(
      e.any(
        (x) => x.where == 'spurgeon.json' && x.message == 'falta o dia 02-29',
      ),
      isTrue,
    );
    expect(e.any((x) => x.where.contains('01-02')), isTrue);
    expect(
      e.where(
        (x) =>
            x.where == 'spurgeon.json' && x.message.startsWith('falta o dia'),
      ),
      hasLength(364),
    );
  });

  Map<String, Object?> plan({
    String id = 'ansiedade',
    int days = 5,
    List<String> refs = const ['Jo 3:16'],
  }) => {
    'id': id,
    'title': 'Ansiedade',
    'intro': words(50),
    'days': [
      for (var i = 0; i < days; i++) {'refs': refs, 'thought': 'Confie.'},
    ],
  };

  List<ContentError> runPlans(List<Object?> plans) => validateContent(
    devotionals: {},
    versesOfDay: allVerses(),
    lookup: lookup,
    topicalPlans: plans,
  );

  test('plano: "Mt 5:1-7:29" é recusado; "Mt 5", "Mt 6", "Mt 7" passam', () {
    expect(
      runPlans([
        plan(refs: ['Mt 5', 'Mt 6', 'Mt 7']),
      ]),
      isEmpty,
    );
    final e = runPlans([
      plan(refs: ['Mt 5:1-7:29']),
    ]);
    expect(e, isNotEmpty);
    expect(e.first.message, contains('entre capítulos'));
  });

  test('plano: id repetido, 4 dias ou 5 referências num dia são erros', () {
    expect(runPlans([plan(), plan()]).single.message, 'id repetido');
    expect(runPlans([plan(days: 4)]).single.message, contains('4 dias'));
    expect(
      runPlans([
        plan(refs: ['Jo 3:16', 'Jo 3:17', 'Rm 8:28', 'Lm 3:22', 'Lm 3:23']),
      ]),
      hasLength(5),
    );
  });

  test('nota: chave inexistente (Jo 3:99) e "rezar" são erros', () {
    List<ContentError> notes(Map<String, Object?> n) => validateContent(
      devotionals: {},
      versesOfDay: allVerses(),
      lookup: lookup,
      contextNotes: n,
    );
    expect(notes({'Jo 3:16': words(40)}), isEmpty);
    expect(notes({'Jo 3:99': words(40)}).single.message, contains('Jo 3:99'));
    expect(
      notes({'Jo 3:16': 'Vamos rezar. ${words(40)}'}).single.message,
      contains('rezar'),
    );
  });
}
