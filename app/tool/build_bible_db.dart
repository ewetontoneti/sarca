// Gera assets/db/biblia.sqlite a partir dos arquivos VPL do ebible.org.
//
// Uso (na pasta app/):
//   curl -L -o tool/sources/porbr2018_vpl.zip https://ebible.org/Scriptures/porbr2018_vpl.zip
//   curl -L -o tool/sources/poronbv_vpl.zip  https://ebible.org/Scriptures/poronbv_vpl.zip
//   (descompactar cada um em tool/sources/<id>/)
//   curl -L -o tool/sources/openbible/cross-references.zip https://a.openbible.info/data/cross-references.zip
//   (descompactar em tool/sources/openbible/)
//   dart run tool/build_bible_db.dart
import 'dart:io';

import 'bible_import/content_version.dart';
import 'bible_import/cross_refs.dart';
import 'bible_import/db_writer.dart';
import 'bible_import/import_report.dart';
import 'bible_import/vpl_parser.dart';

/// Correções pontuais de digitação na Bíblia Livre (livro, cap, vers, de, para).
const _blivreFixes = [
  TextCorrection(38, 7, 13, 'tamb em', 'também'),
  TextCorrection(45, 5, 1, 'temos RP, TR, NA e SBL: temos paz', 'temos paz'),
  TextCorrection(42, 18, 4, 'ningúem', 'ninguém'),
  TextCorrection(43, 1, 18, 'Ningúem', 'Ninguém'),
  TextCorrection(19, 94, 19, 'mulitdão', 'multidão'),
  TextCorrection(19, 25, 16, 'mim, e mim, e tem', 'mim, e tem'),
  TextCorrection(52, 4, 11, 'trantando', 'tratando'),
  TextCorrection(2, 2, 19, 'beber as as ovelhas', 'beber às ovelhas'),
  TextCorrection(3, 13, 38, 'machas, machas', 'manchas, manchas'),
  TextCorrection(3, 13, 39, 'machas', 'manchas'),
  TextCorrection(3, 14, 37, 'machas', 'manchas'),
  TextCorrection(22, 1, 7, 'meio- dia', 'meio-dia'),
  TextCorrection(28, 3, 1, 'assim como SENHOR ama', 'assim como o SENHOR ama'),
  TextCorrection(26, 36, 37, 'permitirei serei buscado', 'permitirei ser buscado'),
  TextCorrection(23, 62, 12, 'Desemparada', 'Desamparada'),
  TextCorrection(18, 34, 10, 'Todo- Poderoso', 'Todo-Poderoso'),
  TextCorrection(23, 8, 1, 'Salal- Has', 'Salal-Has'),
  TextCorrection(23, 16, 11, 'Quir- Heres', 'Quir-Heres'),
  TextCorrection(24, 18, 15, 'fazem- lhes', 'fazem-lhes'),
  TextCorrection(24, 46, 23, 'enumerá- los', 'enumerá-los'),
  TextCorrection(26, 22, 28, 'adivinhando- lhes', 'adivinhando-lhes'),
  TextCorrection(32, 3, 8, 'convertam- se', 'convertam-se'),
  TextCorrection(41, 9, 19, 'respondendo- lhe', 'respondendo-lhe'),
  TextCorrection(60, 2, 21, 'deixando- nos', 'deixando-nos'),
  TextCorrection(7, 20, 42, 'das das cidade', 'das cidades'),
  TextCorrection(14, 22, 9, 'para para', 'para'),
  TextCorrection(15, 6, 10, 'ao ao Deus', 'ao Deus'),
  TextCorrection(18, 13, 11, 'sobre sobre', 'sobre'),
  TextCorrection(18, 20, 2, 'meus meus', 'meus'),
  TextCorrection(19, 104, 25, 'há há', 'há'),
  TextCorrection(20, 23, 25, 'aquela te te gerou', 'aquela que te gerou'),
  TextCorrection(23, 1, 25, 'minha minha', 'minha'),
  TextCorrection(23, 43, 9, 'isto isto', 'isto'),
  TextCorrection(23, 58, 3, 'nos dia', 'no dia'),
  TextCorrection(23, 58, 4, 'vossa vossa', 'vossa'),
  TextCorrection(23, 66, 14, 'do do', 'do'),
  TextCorrection(24, 14, 9, 'de nós nós', 'de nós'),
  TextCorrection(24, 17, 16, 'ser ser', 'ser'),
  TextCorrection(26, 17, 18, 'todas todas', 'todas'),
  TextCorrection(26, 47, 9, 'este este', 'este'),
  TextCorrection(27, 5, 16, 'puderes puderes', 'puderes'),
  TextCorrection(27, 8, 27, 'do do rei', 'do rei'),
  TextCorrection(30, 6, 10, 'da da casa', 'da casa'),
  TextCorrection(35, 1, 14, 'como como', 'como'),
  TextCorrection(42, 11, 8, 'seu seu', 'seu'),
  TextCorrection(43, 9, 20, 'seus Seus', 'seus'),
  TextCorrection(43, 9, 40, 'dos dos', 'dos'),
  TextCorrection(44, 14, 16, 'os os gentios', 'os gentios'),
  TextCorrection(44, 21, 27, 'quase quase', 'quase'),
  TextCorrection(48, 2, 2, 'eu eu', 'eu'),
  TextCorrection(61, 1, 14, 'meu meu', 'meu'),
];

const _noEndorsement =
    'Estas alterações foram feitas pelo app Sarça; o licenciante original '
    'não necessariamente endossa estas alterações.';

const _typographyNote =
    'Normalização tipográfica: espaços especiais (finos, não separáveis) '
    'trocados por espaço comum; espaço antes de pontuação e depois de '
    'abertura de aspas, parênteses e colchetes removido.';

class _Source {
  const _Source(
    this.info,
    this.ebibleId,
    this.required,
    this.fixes,
    this.notes,
  );
  final TranslationInfo info;
  final String ebibleId;
  final bool required;
  final List<TextCorrection> fixes;
  final List<String> notes;
}

const _sources = [
  _Source(kBlivreInfo, 'porbr2018', true, _blivreFixes, [
    _noEndorsement,
    _typographyNote,
    'Marcos 14:70 e Romanos 16:20: removido o caractere "}" que sobrou no texto.',
    'Isaías 14:23: "d´água" corrigido para "d’água".',
    'Zacarias 7:13: "tamb em" corrigido para "também".',
    'Romanos 5:1: removida a nota de crítica textual "RP, TR, NA e SBL: temos" '
        'que sobrou no meio do versículo.',
    'Lucas 18:4 e João 1:18: "ningúem" corrigido para "ninguém".',
    'Salmos 94:19: "mulitdão" corrigido para "multidão".',
    'Provérbios 30:9 e 1 Pedro 1:25: espaço que faltava depois da pontuação.',
    'Salmos 25:16: "e mim" repetido removido; 1 Tessalonicenses 4:11: '
        '"trantando" corrigido para "tratando"; Êxodo 2:19: "as as ovelhas" '
        'corrigido para "às ovelhas"; Levítico 13:38-39 e 14:37: "machas" '
        'corrigido para "manchas".',
    'Marcos 5:18: no original o texto do versículo 19 está junto do 18; '
        'exibido como 18-19.',
    'Atos 28:29: vazio no original; não é exibido.',
    'Espaço que faltava depois da pontuação posto em dezenas de versículos '
        '(ex.: "mim.Porém" virou "mim. Porém").',
    'Palavras repetidas por engano removidas em vários versículos (ex.: Jó 13:11 '
        '"sobre sobre"; Provérbios 23:25 "aquela te te gerou" virou "aquela '
        'que te gerou"); hífen solto juntado em vários versículos (ex.: '
        '"Todo- Poderoso", "meio- dia").',
    'Oseias 3:1: "assim como SENHOR" virou "assim como o SENHOR"; '
        'Ezequiel 36:37: "permitirei serei buscado" virou "permitirei ser '
        'buscado"; Isaías 62:12: "Desemparada" virou "Desamparada"; '
        'Isaías 58:3: "nos dia" virou "no dia"; Juízes 20:42: "das das '
        'cidade" virou "das cidades".',
  ]),
  _Source(kNbvInfo, 'poronbv', false, [], [_noEndorsement, _typographyNote]),
];

void main() {
  final oldVersion = int.parse(
    File('assets/db/biblia.version').readAsStringSync().trim(),
  );
  final data = <TranslationInfo, List<ParsedVerse>>{};

  for (final s in _sources) {
    final file = File('tool/sources/${s.ebibleId}/${s.ebibleId}_vpl.txt');
    if (!file.existsSync()) {
      stderr.writeln(
        'Fonte ausente: ${file.path} (veja o uso no topo do arquivo).',
      );
      exit(1);
    }
    final skipped = <String>[];
    var verses = parseVpl(file.readAsStringSync(), onSkipped: skipped.add);
    verses = applyCorrections(verses, s.fixes);
    final report = checkCompleteness(verses);
    final combined = verses
        .where((v) => v.verseEnd != v.verse)
        .map((v) => v.key);

    stdout.writeln(
      '== ${s.info.id}: ${report.verseCount} versículos, '
      '${66 - report.missingBooks.length} livros',
    );
    stdout.writeln('   combinados: ${combined.join(', ')}');
    stdout.writeln('   pulados: ${skipped.length} ${skipped.take(5).toList()}');

    if (!report.isComplete) {
      stdout.writeln(
        '   INCOMPLETA: livros ${report.missingBooks} '
        'capítulos ${report.missingChapters.take(10)}',
      );
      if (s.required) exit(1);
      stdout.writeln('   -> ${s.info.id} fica fora do app.');
      continue;
    }
    data[s.info] = verses;
    File('assets/legal/changes_${s.info.id}.md').writeAsStringSync(
      '# Alterações feitas no texto: ${s.info.name}\n\n'
      '${s.notes.map((n) => '- $n').join('\n')}\n',
    );
  }

  // Referências cruzadas (OpenBible.info): só alvos que existem na BLIVRE.
  final xFile = File('tool/sources/openbible/cross_references.txt');
  if (!xFile.existsSync()) {
    stderr.writeln('Fonte ausente: ${xFile.path} (veja o uso no topo).');
    exit(1);
  }
  final blivre = data[kBlivreInfo]!;
  final covered = <(int, int, int)>{
    for (final v in blivre)
      for (var n = v.verse; n <= v.verseEnd; n++) (v.book, v.chapter, n),
  };
  final crossRefs = parseCrossRefs(
    xFile.readAsStringSync(),
    exists: (b, c, v) => covered.contains((b, c, v)),
  );
  stdout.writeln('== referências cruzadas: ${crossRefs.length}');

  // A versão sobe sozinha quando o conteúdo muda; assim quem já instalou
  // recebe a Bíblia nova na próxima atualização do app.
  final hashFile = File('assets/db/biblia.hash');
  final oldHash = hashFile.existsSync()
      ? hashFile.readAsStringSync().trim()
      : null;
  final hash = contentHash(data, crossRefs: crossRefs);
  final version = nextContentVersion(oldVersion, oldHash, hash);
  File('assets/db/biblia.version').writeAsStringSync('$version\n');
  hashFile.writeAsStringSync('$hash\n');
  writeBibleDb(
    'assets/db/biblia.sqlite',
    data,
    contentVersion: version,
    crossRefs: crossRefs,
  );
  final size = File('assets/db/biblia.sqlite').lengthSync();
  stdout.writeln(
    'OK: assets/db/biblia.sqlite '
    '${(size / 1024 / 1024).toStringAsFixed(1)} MB, versão $version',
  );
}
