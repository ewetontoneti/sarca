# Sarça — Plano 1: Fundação e leitor da Bíblia offline — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ter um app Android Sarça que abre sem internet e oferece duas traduções livres da Bíblia embutidas, com leitor, lado a lado, busca, fonte de 14 a 40, quatro fundos, modo culto e tela de créditos, tudo já na identidade visual Sarça.

**Architecture:** Um projeto Flutter em `app/`. Um script Dart (`app/tool/`) converte os arquivos VPL do ebible.org num SQLite somente leitura com FTS5. Esse arquivo vai como asset e é copiado uma vez, de forma atômica, para a pasta de suporte do app. O app lê esse banco com drift (`customSelect`). As telas usam Riverpod e go_router com 4 abas, e as preferências de leitura ficam no shared_preferences.

**Tech Stack:** Flutter 3.44 / Dart 3.12, flutter_riverpod, go_router, drift + sqlite3 (SQLite empacotado, com FTS5), shared_preferences, path_provider, wakelock_plus, flutter_localizations + ARB (gen-l10n).

**Spec:** `docs/superpowers/specs/2026-11-30-sarca-biblia-design.md` (seções 8.1, 8.2 "Leitor", "Acessibilidade", "Modo culto", 8.4, 8.6). Roteiro geral: `docs/superpowers/plans/2026-11-30-sarca-roteiro-de-planos.md`.

## Global Constraints

- Raiz do repositório git: `C:\appbiblia`. Projeto Flutter: `C:\appbiblia\app`. Pacote Dart: `sarca`. applicationId Android: `app.sarca.biblia` (é permanente depois da publicação).
- O app funciona 100% sem internet. Nenhum código deste plano faz chamada de rede em tempo de execução.
- Traduções: **Bíblia Livre** (`blivre`, CC BY 4.0 BR, https://ebible.org/porbr2018/) e **Nova Bíblia Viva** (`nbv`, CC BY-SA 4.0, https://ebible.org/details.php?id=poronbv). São apenas os 66 livros protestantes. Se a NBV não tiver os 66 livros completos, o app sai só com a `blivre` (spec 8.1).
- Fonte do leitor de **14 a 40 pt**, em passos de 2. Fundos do leitor: **claro, sépia, cinza-escuro e preto**, sem cor saturada atrás do texto.
- Paleta: Vinho `#2A0D12`, Brasa `#FF6A2A`, Chama `#FFD27A`, Cinza clara `#FBEEE3`. Títulos em **Bricolage Grotesque**, leitura em **Atkinson Hyperlegible**. As duas são OFL e vão embutidas em `app/assets/fonts/`, sem google_fonts em runtime.
- Abas: **Hoje · Bíblia · Planos · Eu**, nessa ordem.
- Nenhum som em lugar nenhum do app.
- Todo texto de interface fica em `app/lib/l10n/app_pt.arb`. Nada de string visível escrita direto no código, exceto o conteúdo bíblico.
- Vocabulário evangélico: "orar", nunca "rezar".
- Todo commit termina com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. **Busca com acento, maiúsculas e caracteres especiais**: "fe", "FÉ", `"amor`, `luz*`, `-`, `(` e texto só com espaços devolvem resultados ou lista vazia, nunca um erro de FTS5. → teste na Tarefa 4.
2. **Fim e começo do cânon**: a seta "anterior" em Gênesis 1 e a seta "próximo" em Apocalipse 22 não existem, e Malaquias 4 → Mateus 1 funciona. → teste na Tarefa 2.
3. **Versículos combinados ou ausentes numa tradução** (por exemplo, NBV com "1-2" ou Almeida sem um versículo): o capítulo abre, e o lado a lado alinha pelo número com célula vazia, sem deslocar o resto. → testes nas Tarefas 3 e 8.
4. **Atualização do app com Bíblia nova, ou cópia interrompida no primeiro uso**: o app nunca abre um banco pela metade e recopia quando a versão do asset muda. → teste na Tarefa 4.
5. **Fonte 40 + escala de texto do sistema em 200%**: o leitor quebra linhas sem overflow e sem cortar texto. → teste de widget na Tarefa 7.

---

## Estrutura de arquivos

```
C:\appbiblia\
├─ .gitignore
└─ app\
   ├─ pubspec.yaml · l10n.yaml · analysis_options.yaml
   ├─ assets\fonts\            (Atkinson + Bricolage, OFL + OFL.txt)
   ├─ assets\db\biblia.sqlite  (gerado pela Tarefa 3, versionado no git)
   ├─ assets\db\biblia.version (inteiro, ex.: "1")
   ├─ tool\
   │  ├─ build_bible_db.dart        CLI: baixa → valida → escreve SQLite
   │  └─ bible_import\vpl_parser.dart · db_writer.dart · import_report.dart
   ├─ lib\
   │  ├─ main.dart · app.dart (MaterialApp.router)
   │  ├─ core\bible\books.dart       (66 livros; Dart puro, sem Flutter)
   │  ├─ core\bible\bible_ref.dart   (BibleRef + parseReference; Dart puro)
   │  ├─ core\bible\chapter_nav.dart (próximo/anterior; Dart puro)
   │  ├─ core\theme\sarca_colors.dart · sarca_theme.dart · reader_palette.dart
   │  ├─ core\router.dart
   │  ├─ data\content\content_db_installer.dart
   │  ├─ data\content\content_database.dart  (drift, leitura)
   │  ├─ data\content\bible_repository.dart
   │  ├─ features\settings\reader_settings.dart (modelo + notifier + persistência)
   │  ├─ features\settings\reader_settings_screen.dart
   │  ├─ features\reader\reader_screen.dart · verse_list.dart · parallel_view.dart
   │  ├─ features\reader\book_picker_screen.dart · chapter_picker_screen.dart
   │  ├─ features\search\search_screen.dart
   │  ├─ features\worship\worship_mode_screen.dart
   │  ├─ features\shell\home_shell.dart · today_placeholder.dart · plans_placeholder.dart · me_screen.dart
   │  ├─ features\about\credits_screen.dart
   │  └─ l10n\app_pt.arb
   └─ test\ (espelha lib\ e tool\; fixtures em test\fixtures\)
```

`core/bible/*` é Dart puro (sem `package:flutter`), porque o script `tool/` também o importa via `dart run`.

---

### Task 1: Ambiente, repositório e projeto Flutter

**Files:**
- Create: `C:\appbiblia\.gitignore`, `app\` (via `flutter create`), `app\analysis_options.yaml`, `app\l10n.yaml`, `app\lib\l10n\app_pt.arb`, `app\assets\fonts\*`
- Test: `app\test\smoke_test.dart`

**Interfaces:**
- Produces: projeto `sarca` compilando; `AppLocalizations` gerado (`package:sarca/l10n/app_localizations.dart`); famílias de fonte `Atkinson` e `Bricolage` declaradas no pubspec.

- [ ] **Step 1: Completar o ambiente Android**
Instalar o JDK 17 (Temurin, via `winget install EclipseAdoptium.Temurin.17.JDK`). Com o `sdkmanager` de `%LOCALAPPDATA%\Android\Sdk\cmdline-tools`, instalar `platform-tools`, `platforms;android-36` e `build-tools;36.0.0`. Depois rodar `flutter config --android-sdk` e `flutter doctor --android-licenses`.
Run: `flutter doctor`
Expected: as linhas de Flutter e Android toolchain marcadas `[√]`. Visual Studio e Chrome podem ficar com `[!]`.

- [ ] **Step 2: Criar o repositório e o projeto**
```bash
cd /c/appbiblia && git init -b main
flutter create --org app.sarca --project-name sarca --platforms android app
```
Conferir se `applicationId` em `app/android/app/build.gradle.kts` é `app.sarca.biblia`. O `flutter create` gera `app.sarca.sarca`, então trocar `applicationId` e `namespace` para `app.sarca.biblia`. Para o `.gitignore` da raiz, usar os padrões Flutter + `app/tool/sources/` + `*.jks` + `key.properties` + `.env`.

- [ ] **Step 3: Dependências**
```bash
cd app
flutter pub add flutter_riverpod go_router drift drift_flutter sqlite3 path_provider path shared_preferences wakelock_plus intl
flutter pub add flutter_localizations --sdk=flutter
flutter pub add --dev drift_dev build_runner flutter_lints
```
O `sqlite3` precisa ser a versão que empacota o SQLite com FTS5 (3.x, que usa build hooks). Se o `flutter test` da Tarefa 4 não achar o SQLite no Windows, seguir a seção "Testing" da documentação do drift antes de continuar.

- [ ] **Step 4: Fontes e l10n**
Baixar do repositório google/fonts (OFL): Atkinson Hyperlegible 400, 400 itálico e 700, e Bricolage Grotesque 600 e 800 (estáticas). Colocar em `app/assets/fonts/` junto com `OFL.txt`. Declarar no pubspec as famílias `Atkinson` e `Bricolage`, mais `generate: true` e `assets: [assets/db/]`. Em `l10n.yaml`: `arb-dir: lib/l10n`, `template-arb-file: app_pt.arb`, `output-localization-file: app_localizations.dart`. A primeira chave do ARB é `"appTitle": "Sarça"`.

- [ ] **Step 5: Teste de fumaça**
`test/smoke_test.dart`: `testWidgets('app builds', ...)` faz o pump de um `MaterialApp` com `AppLocalizations.delegate` e `locale: Locale('pt')`, e espera `find.text('Sarça')`.
Run: `flutter test` → Expected: PASS. Run: `flutter analyze` → Expected: `No issues found!`

- [ ] **Step 6: Commit**
```bash
cd /c/appbiblia && git add -A && git commit -m "chore: projeto Flutter Sarça, fontes e l10n"
```

---

### Task 2: Catálogo de livros, referência e navegação entre capítulos

**Files:**
- Create: `app/lib/core/bible/books.dart`, `bible_ref.dart`, `chapter_nav.dart`
- Test: `app/test/core/bible/books_test.dart`, `bible_ref_test.dart`, `chapter_nav_test.dart`

**Interfaces:**
- Produces:
  - `class Book { final int number; /*1..66*/ final String usfm; final String name; final String abbrev; final int chapters; bool get isNewTestament => number >= 40; }`
  - `const List<Book> kBooks` (ordem canônica), `Book bookByNumber(int n)`, `Book? bookByUsfm(String code)`
  - `class BibleRef { final int book, chapter; final int? verseStart, verseEnd; }` com `==`/`hashCode`, mais `String format(BibleRef r)` → `"João 3:16"`, `"João 3:16-18"` ou `"João 3"`
  - `BibleRef? parseReference(String input)`
  - `class ChapterPos { final int book, chapter; }` (com `==`), `ChapterPos? nextChapter(ChapterPos p)`, `ChapterPos? previousChapter(ChapterPos p)`

Nomes e abreviações (pt-BR evangélico), na ordem: Gênesis Gn, Êxodo Êx, Levítico Lv, Números Nm, Deuteronômio Dt, Josué Js, Juízes Jz, Rute Rt, 1 Samuel 1Sm, 2 Samuel 2Sm, 1 Reis 1Rs, 2 Reis 2Rs, 1 Crônicas 1Cr, 2 Crônicas 2Cr, Esdras Ed, Neemias Ne, Ester Et, Jó Jó, Salmos Sl, Provérbios Pv, Eclesiastes Ec, Cânticos Ct, Isaías Is, Jeremias Jr, Lamentações Lm, Ezequiel Ez, Daniel Dn, Oseias Os, Joel Jl, Amós Am, Obadias Ob, Jonas Jn, Miqueias Mq, Naum Na, Habacuque Hc, Sofonias Sf, Ageu Ag, Zacarias Zc, Malaquias Ml, Mateus Mt, Marcos Mc, Lucas Lc, João Jo, Atos At, Romanos Rm, 1 Coríntios 1Co, 2 Coríntios 2Co, Gálatas Gl, Efésios Ef, Filipenses Fp, Colossenses Cl, 1 Tessalonicenses 1Ts, 2 Tessalonicenses 2Ts, 1 Timóteo 1Tm, 2 Timóteo 2Tm, Tito Tt, Filemom Fm, Hebreus Hb, Tiago Tg, 1 Pedro 1Pe, 2 Pedro 2Pe, 1 João 1Jo, 2 João 2Jo, 3 João 3Jo, Judas Jd, Apocalipse Ap. Os códigos USFM são os padrões (GEN, EXO, … , REV).

- [ ] **Step 1: Testes que falham**
```dart
// books_test.dart
test('66 livros, 1189 capítulos', () {
  expect(kBooks.length, 66);
  expect(kBooks.fold<int>(0, (s, b) => s + b.chapters), 1189);
  expect(bookByNumber(19).chapters, 150);          // Salmos
  expect(bookByUsfm('JHN')!.name, 'João');
  expect(bookByNumber(40).isNewTestament, isTrue);
  expect(bookByNumber(39).isNewTestament, isFalse);
});
// bible_ref_test.dart
test('formatos aceitos', () {
  expect(parseReference('Jo 3:16'), BibleRef(43, 3, 16, 16));
  expect(parseReference('joão 3.16-18'), BibleRef(43, 3, 16, 18));
  expect(parseReference('jo 3 16'), BibleRef(43, 3, 16, 16));   // sem acento: João
  expect(parseReference('Jó 1:1'), BibleRef(18, 1, 1, 1));
  expect(parseReference('1 Jo 4:8'), BibleRef(62, 4, 8, 8));
  expect(parseReference('1joão 4'), BibleRef(62, 4, null, null));
  expect(parseReference('Sl 23'), BibleRef(19, 23, null, null));
  expect(parseReference('  GÊNESIS   1 : 1 '), BibleRef(1, 1, 1, 1));
  expect(parseReference('genesis 1'), BibleRef(1, 1, null, null)); // sem acento
});
test('rejeita o que não existe', () {
  expect(parseReference('Jo 22'), isNull);     // João tem 21
  expect(parseReference('Jo 3:18-16'), isNull);
  expect(parseReference('amor de Deus'), isNull);
  expect(parseReference(''), isNull);
  expect(parseReference('Sl 0'), isNull);
});
test('format', () {
  expect(format(BibleRef(43, 3, 16, 18)), 'João 3:16-18');
  expect(format(BibleRef(43, 3, 16, 16)), 'João 3:16');
  expect(format(BibleRef(19, 23, null, null)), 'Salmos 23');
});
// chapter_nav_test.dart
test('limites do cânon', () {
  expect(previousChapter(ChapterPos(1, 1)), isNull);
  expect(nextChapter(ChapterPos(66, 22)), isNull);
  expect(nextChapter(ChapterPos(39, 4)), ChapterPos(40, 1));
  expect(previousChapter(ChapterPos(40, 1)), ChapterPos(39, 4));
  expect(nextChapter(ChapterPos(19, 150)), ChapterPos(20, 1));
});
```

- [ ] **Step 2:** Run `flutter test test/core/bible` → Expected: FAIL (símbolos não definidos).

- [ ] **Step 3: Implementar**
`parseReference` normaliza a entrada para minúsculas e remove espaços nas pontas. Depois casa `^(\d)?\s*([\p{L}]+)\.?\s*(\d+)(?:\s*[:. ]\s*(\d+)(?:\s*-\s*(\d+))?)?$` (unicode). O nome do livro casa por nome ou abreviação: primeiro com acento exato, depois sem acento, e o primeiro match em ordem canônica vence. Exceção: o "jo" sem acento resolve para João, porque o Jó só casa com acento. A função devolve `null` se o capítulo ficar fora de `1..chapters`, se `verseEnd < verseStart` ou se algum versículo for < 1. A existência do versículo **não** é checada aqui, porque depende do banco (Tarefa 4).

- [ ] **Step 4:** Run `flutter test test/core/bible` → Expected: PASS.

- [ ] **Step 5: Commit** `git commit -m "feat: catálogo de livros, parser de referência e navegação"`

---

### Task 3: Importador VPL → SQLite (com FTS5)

**Files:**
- Create: `app/tool/bible_import/vpl_parser.dart`, `db_writer.dart`, `import_report.dart`, `app/tool/build_bible_db.dart`
- Create (gerados): `app/assets/db/biblia.sqlite`, `app/assets/db/biblia.version`
- Test: `app/test/tool/vpl_parser_test.dart`, `app/test/tool/db_writer_test.dart`, `app/test/fixtures/mini_blivre_vpl.txt`, `app/test/fixtures/mini_nbv_vpl.txt`

**Interfaces:**
- Consumes: `kBooks`, `bookByUsfm` (Tarefa 2).
- Produces:
  - `class ParsedVerse { final int book, chapter, verse; final int verseEnd; final String text; }`
  - `List<ParsedVerse> parseVpl(String content, {required void Function(String line) onSkipped})`, que ignora livros fora dos 66
  - `class TranslationInfo { final String id, name, shortName, license, attribution, sourceUrl; }`
  - `void writeBibleDb(String path, Map<TranslationInfo, List<ParsedVerse>> data, {required int contentVersion})`
  - `ImportReport checkCompleteness(List<ParsedVerse> verses)` → `{ missingBooks, missingChapters (lista de "LIVRO cap"), verseCount }`
  - **Esquema do banco (contrato com a Tarefa 4):**
    ```sql
    CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL);           -- 'content_version', 'schema_version'='1'
    CREATE TABLE translations(id TEXT PRIMARY KEY, name TEXT NOT NULL, short_name TEXT NOT NULL,
      license TEXT NOT NULL, attribution TEXT NOT NULL, source_url TEXT NOT NULL, sort INTEGER NOT NULL);
    CREATE TABLE verses(translation TEXT NOT NULL, book INTEGER NOT NULL, chapter INTEGER NOT NULL,
      verse INTEGER NOT NULL, verse_end INTEGER NOT NULL, text TEXT NOT NULL,
      PRIMARY KEY(translation, book, chapter, verse));
    CREATE VIRTUAL TABLE verses_fts USING fts5(text, content='verses', content_rowid='rowid',
      tokenize='unicode61 remove_diacritics 2');
    -- depois dos inserts: INSERT INTO verses_fts(verses_fts) VALUES('rebuild'); VACUUM;
    ```

- [ ] **Step 1: Confirmar as fontes e as licenças (bloqueante)**
Baixar `https://ebible.org/Scriptures/porbr2018_vpl.zip` e `https://ebible.org/Scriptures/poronbv_vpl.zip` em `app/tool/sources/` (pasta fora do git). Ler o `copyright.htm` de cada pacote e registrar no commit a licença exata e o texto de atribuição. Abrir as 5 primeiras linhas do `.txt` e confirmar o formato `GEN 1:1 texto`. Se o formato real for diferente, ajustar as fixtures da Step 2 para o formato real antes de seguir. **Pare e avise o dono** se alguma licença não for a do spec.

- [ ] **Step 2: Testes que falham** (as fixtures têm ~10 linhas no formato real, incluindo uma linha de livro deuterocanônico, uma linha `1:1-2` combinada e uma linha com espaços duplos)
```dart
test('parseVpl lê, ignora apócrifos e entende versículo combinado', () {
  final skipped = <String>[];
  final v = parseVpl(File('test/fixtures/mini_nbv_vpl.txt').readAsStringSync(), onSkipped: skipped.add);
  expect(v.first, isA<ParsedVerse>().having((x) => x.book, 'book', 1).having((x) => x.verse, 'verse', 1));
  expect(v.any((x) => x.verse == 1 && x.verseEnd == 2), isTrue);
  expect(skipped.single, startsWith('TOB'));
  expect(v.every((x) => !x.text.contains('  ') && x.text == x.text.trim()), isTrue);
  expect(v.every((x) => !RegExp(r'[\\{}<>]').hasMatch(x.text)), isTrue);   // sem marcação residual
});
test('writeBibleDb cria esquema, FTS sem acento e meta', () {
  final path = '${Directory.systemTemp.createTempSync().path}/t.sqlite';
  writeBibleDb(path, {blivreInfo: parsedMini}, contentVersion: 7);
  final db = sqlite3.open(path);
  expect(db.select("SELECT value FROM meta WHERE key='content_version'").single['value'], '7');
  expect(db.select("SELECT count(*) c FROM verses_fts WHERE verses_fts MATCH '\"principio\"'").single['c'], greaterThan(0));
});
test('checkCompleteness aponta livros e capítulos faltando', () {
  final r = checkCompleteness(parsedMini);
  expect(r.missingBooks, contains('REV'));
});
```

- [ ] **Step 3:** Run `flutter test test/tool` → Expected: FAIL.

- [ ] **Step 4: Implementar o parser, o writer, o report e a CLI.** `build_bible_db.dart` faz: lê as fontes (se não existirem, baixa com `HttpClient`) → `parseVpl` → `checkCompleteness`. Se a `blivre` estiver incompleta, aborta com exit 1. Se a `nbv` estiver incompleta, imprime o aviso e a deixa de fora. Depois escreve `assets/db/biblia.sqlite` com o `contentVersion` lido de `assets/db/biblia.version` e imprime, por tradução, o total de versículos, os combinados e as linhas puladas. `sort`: `blivre` = 1, `nbv` = 2.

- [ ] **Step 5:** Run `flutter test test/tool` → Expected: PASS.

- [ ] **Step 6: Gerar o banco real**
`echo 1 > assets/db/biblia.version` e depois `dart run tool/build_bible_db.dart`.
Expected: blivre com 66 livros, 1189 capítulos e entre 31.000 e 31.200 versículos. O mesmo para a nbv, ou o aviso de exclusão dela. Arquivo `assets/db/biblia.sqlite` com menos de 40 MB. Conferir à mão: `GEN 1:1` da blivre contém "princípio", e `JHN 3:16` existe nas duas traduções.

- [ ] **Step 7: Commit** `git add tool test assets/db && git commit -m "feat: importador VPL→SQLite com FTS5 e banco da Bíblia"`. O corpo do commit registra as licenças conferidas.

---

### Task 4: Banco de conteúdo no app (instalação atômica + repositório)

**Files:**
- Create: `app/lib/data/content/content_db_installer.dart`, `content_database.dart`, `bible_repository.dart`
- Test: `app/test/data/content/content_db_installer_test.dart`, `bible_repository_test.dart` (o banco de teste é gerado em `setUpAll` com `writeBibleDb` a partir das fixtures da Tarefa 3)

**Interfaces:**
- Consumes: o esquema da Tarefa 3, `BibleRef`, `ChapterPos`.
- Produces:
  - `class ContentDbInstaller { ContentDbInstaller({required Future<ByteData> Function(String key) loadAsset, required Directory targetDir}); Future<File> ensureInstalled(); }` usa as chaves `assets/db/biblia.sqlite` e `assets/db/biblia.version`
  - `class ContentDatabase extends GeneratedDatabase` (ou `DatabaseConnectionUser`) aberto sobre o arquivo com `NativeDatabase.createInBackground(file)`, sem migrations
  - `class Translation { final String id, name, shortName, license, attribution, sourceUrl; }`
  - `class Verse { final int verse, verseEnd; final String text; }`
  - `class SearchHit { final String translationId; final int book, chapter, verse; final String snippet; }`, em que o snippet marca os termos com `\u0002`…`\u0003`
  - `class BibleRepository { Future<List<Translation>> translations(); Future<List<Verse>> chapter(String translationId, ChapterPos pos); Future<bool> verseExists(String translationId, BibleRef ref); Future<({int total, List<SearchHit> hits})> search(String translationId, String query, {int limit = 200}); }`
  - `final contentDatabaseProvider` (FutureProvider) e `final bibleRepositoryProvider`

- [ ] **Step 1: Testes que falham**
```dart
test('instala na primeira vez e não recopia na mesma versão', () async { /* conta as chamadas a loadAsset('…sqlite') == 1 após 2 ensureInstalled() */ });
test('recopia quando a versão do asset muda', () async { /* versão '1' → instala; asset passa a '2' → arquivo trocado e biblia.version == '2' */ });
test('cópia interrompida não deixa banco válido pela metade', () async {
  // loadAsset do sqlite lança no meio; o arquivo final não existe e biblia.version não foi escrito;
  // a próxima chamada com loadAsset OK instala normalmente
});
test('chapter devolve em ordem, inclusive combinado', () async {
  final vs = await repo.chapter('nbv', ChapterPos(1, 1));
  expect(vs.first.verse, 1); expect(vs.first.verseEnd, 2);
});
test('busca ignora acento e caixa e não quebra com símbolos', () async {
  expect((await repo.search('blivre', 'PRINCIPIO')).total, greaterThan(0));
  expect((await repo.search('blivre', 'princípio')).total, greaterThan(0));
  for (final q in ['"', 'luz*', '-', '(', '   ', 'AND', 'NEAR(']) {
    expect(() => repo.search('blivre', q), returnsNormally);
    await repo.search('blivre', q); // não lança
  }
  expect((await repo.search('blivre', '   ')).total, 0);
});
test('verseExists', () async {
  expect(await repo.verseExists('blivre', BibleRef(1, 1, 1, 1)), isTrue);
  expect(await repo.verseExists('blivre', BibleRef(1, 1, 999, 999)), isFalse);
});
```

- [ ] **Step 2:** Run `flutter test test/data` → Expected: FAIL.

- [ ] **Step 3: Implementar.** Instalador: escreve em `biblia.sqlite.tmp`, faz `flush`, renomeia por cima de `biblia.sqlite` e **só então** grava `biblia.version`. No app, `targetDir` = `getApplicationSupportDirectory()` e `loadAsset` = `rootBundle.load`. Sanitização da busca: separar a query por `[^\p{L}\p{N}]+` (unicode), descartar tokens vazios e montar `"tok1"* "tok2"*`. Lista vazia → `(total: 0, hits: [])` sem tocar no banco. Para o snippet, usar `snippet(verses_fts, 0, '\u0002', '\u0003', '…', 24)`. Ordenar por `book, chapter, verse`. O `total` vem de um `count(*)` com o mesmo MATCH.

- [ ] **Step 4:** Run `flutter test test/data` → Expected: PASS.

- [ ] **Step 5: Commit** `git commit -m "feat: instalação atômica do banco e repositório da Bíblia"`

---

### Task 5: Tema, rotas e casca com 4 abas

**Files:**
- Create: `app/lib/core/theme/sarca_colors.dart`, `sarca_theme.dart`, `app/lib/core/router.dart`, `app/lib/app.dart`, `app/lib/main.dart`, `app/lib/features/shell/home_shell.dart`, `today_placeholder.dart`, `plans_placeholder.dart`, `me_screen.dart`
- Modify: `app/lib/l10n/app_pt.arb`
- Test: `app/test/features/shell/home_shell_test.dart`, `app/test/core/theme/sarca_theme_test.dart`

**Interfaces:**
- Produces:
  - `abstract final class SarcaColors { static const vinho = Color(0xFF2A0D12), brasa = Color(0xFFFF6A2A), chama = Color(0xFFFFD27A), cinzaClara = Color(0xFFFBEEE3); }`
  - `ThemeData sarcaLightTheme()`, `ThemeData sarcaDarkTheme()`: a base de `ColorScheme.fromSeed(seedColor: brasa)` com `primary` brasa no claro e chama no escuro, `surface` cinzaClara no claro e vinho no escuro, `textTheme` de títulos em `Bricolage` e corpo em `Atkinson`
  - Rotas go_router (`StatefulShellRoute.indexedStack`): `/hoje`, `/biblia`, `/planos`, `/eu`. Sub-rotas: `/biblia/livros`, `/biblia/livros/:book`, `/biblia/busca`, `/biblia/culto`, `/eu/leitura`, `/eu/creditos`. A rota inicial é `/hoje`.
  - `class SarcaApp extends ConsumerWidget` (MaterialApp.router, pt, temas claro e escuro, `themeMode: system`)
  - Chaves ARB: `tabToday "Hoje"`, `tabBible "Bíblia"`, `tabPlans "Planos"`, `tabMe "Eu"`, `comingSoon "Em breve"`

- [ ] **Step 1: Testes que falham**
```dart
testWidgets('4 abas na ordem e troca de aba', (t) async {
  await t.pumpWidget(ProviderScope(overrides: [/* bibleRepositoryProvider com fake */], child: const SarcaApp()));
  await t.pumpAndSettle();
  final labels = t.widgetList<NavigationDestination>(find.byType(NavigationDestination)).map((d) => d.label).toList();
  expect(labels, ['Hoje', 'Bíblia', 'Planos', 'Eu']);
  await t.tap(find.text('Eu')); await t.pumpAndSettle();
  expect(find.byType(MeScreen), findsOneWidget);
});
test('contraste do tema claro e escuro ≥ 4.5 para texto', () {
  // razão de contraste WCAG entre onSurface e surface ≥ 4.5 nos dois temas
});
```
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar. A aba Bíblia aponta para o leitor (Tarefa 7). Até ela existir, fica um `Placeholder`. Hoje e Planos mostram `comingSoon`. "Eu" lista "Leitura" (→ `/eu/leitura`) e "Créditos e licenças" (→ `/eu/creditos`). **Step 4:** Run → PASS e `flutter analyze` limpo.
- [ ] **Step 5: Commit** `git commit -m "feat: tema Sarça, rotas e casca com 4 abas"`

---

### Task 6: Preferências de leitura

**Files:**
- Create: `app/lib/core/theme/reader_palette.dart`, `app/lib/features/settings/reader_settings.dart`, `reader_settings_screen.dart`
- Test: `app/test/features/settings/reader_settings_test.dart`, `reader_settings_screen_test.dart`

**Interfaces:**
- Produces:
  - `enum ReaderBackground { light, sepia, darkGray, black }`
  - `({Color background, Color text, Color verseNumber}) readerPalette(ReaderBackground b)`. Cores: light `#FFFFFF`/`#1C1B1A`, sepia `#F4ECD8`/`#3B2F22`, darkGray `#2B2B2B`/`#E8E6E3`, black `#000000`/`#D9D6D2`. O número do versículo usa brasa no claro e no sépia e chama no cinza-escuro e no preto.
  - `class ReaderSettings { final double fontSize; final ReaderBackground background; final String translationId; final String? parallelTranslationId; final ChapterPos lastPosition; ReaderSettings copyWith(...); }` com os padrões `fontSize 20`, `sepia`, `blivre`, `null`, `ChapterPos(43, 1)` (João 1)
  - `class ReaderSettingsNotifier extends Notifier<ReaderSettings>` com `setFontSize(double)` (clamp 14..40, arredondado para par), `increase()` / `decrease()` (±2), `setBackground`, `setTranslation`, `setParallel(String?)`, `setLastPosition(ChapterPos)`. Persiste no `SharedPreferences` com chaves prefixadas `reader.`.
  - `final readerSettingsProvider`, `final sharedPreferencesProvider` (sobrescrito no `main` depois de `SharedPreferences.getInstance()`)
  - Chaves ARB: `readingSettings "Leitura"`, `fontSize "Tamanho da letra"`, `background "Fundo"`, `bgLight "Claro"`, `bgSepia "Sépia"`, `bgDarkGray "Cinza-escuro"`, `bgBlack "Preto"`, `previewVerse` (texto de exemplo fixo: "No princípio era o Verbo…")

- [ ] **Step 1: Testes que falham**
```dart
test('limites e passo da fonte', () {
  n.setFontSize(10); expect(state.fontSize, 14);
  n.setFontSize(99); expect(state.fontSize, 40);
  n.setFontSize(21); expect(state.fontSize, 22);
  n.setFontSize(40); n.increase(); expect(state.fontSize, 40);
});
test('persiste e recarrega', () async { /* SharedPreferences.setMockInitialValues({}); setBackground(black); novo container → black */ });
test('valores corrompidos no prefs voltam ao padrão', () { /* 'reader.fontSize' = 'abc', 'reader.lastBook' = 99 → padrões */ });
testWidgets('tela de leitura mostra 4 fundos e prévia', (t) async { /* 4 ChoiceChip; tocar 'Preto' muda a cor do fundo da prévia */ });
```
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar. A tela tem um slider de 14 a 40 com `divisions: 13`, botões A− e A+, chips de fundo e a prévia no fundo e na fonte escolhidos. **Step 4:** Run → PASS.
- [ ] **Step 5: Commit** `git commit -m "feat: preferências de leitura (fonte 14–40, 4 fundos)"`

---

### Task 7: Leitor de capítulo e seleção de livro/capítulo

**Files:**
- Create: `app/lib/features/reader/reader_screen.dart`, `verse_list.dart`, `book_picker_screen.dart`, `chapter_picker_screen.dart`
- Test: `app/test/features/reader/reader_screen_test.dart`, `book_picker_test.dart`, `app/test/helpers/fake_bible_repository.dart`

**Interfaces:**
- Consumes: `BibleRepository`, `readerSettingsProvider`, `nextChapter`/`previousChapter`, `kBooks`.
- Produces:
  - `class ReaderScreen extends ConsumerWidget` (rota `/biblia`) com a AppBar mostrando "João 3 · BLIVRE" (o título abre `/biblia/livros`), uma ação de busca (`/biblia/busca`), um menu com "Tradução", "Lado a lado" e "Modo culto", e um `PageView` horizontal entre capítulos (deslizar). Ao parar numa página, chama `setLastPosition`.
  - `class VerseList extends StatelessWidget { const VerseList({required List<Verse> verses, required double fontSize, required ReaderBackground background}); }` usa texto corrido em `Text.rich`, com o número sobrescrito em `verseNumber` e `Semantics(label: 'Versículo N')` por versículo. O versículo combinado mostra "1-2".
  - `BookPickerScreen` tem duas seções (Antigo e Novo Testamento) em grade de abreviações com área de toque ≥ 48 dp. `ChapterPickerScreen(book)` mostra a grade de números, e ao escolher vai para `/biblia` na posição escolhida.
  - `final fakeBibleRepository` em `test/helpers` (usado daqui em diante)
  - Chaves ARB: `oldTestament "Antigo Testamento"`, `newTestament "Novo Testamento"`, `chooseBook "Livros"`, `chooseChapter "Capítulos"`, `translation "Tradução"`, `sideBySide "Lado a lado"`, `worshipMode "Modo culto"`, `search "Buscar"`, `chapterLoadError "Não foi possível abrir este capítulo."`

- [ ] **Step 1: Testes que falham**
```dart
testWidgets('abre na última posição e desliza para o próximo capítulo', (t) async {
  // prefs com lastPosition João 3 → título 'João 3'; fling para a esquerda → 'João 4' e prefs atualizado
});
testWidgets('Apocalipse 22 não tem próxima página', (t) async { /* fling não muda o título */ });
testWidgets('última posição inválida cai em João 1', (t) async { /* prefs lastBook=43,lastChapter=99 → 'João 1' */ });
testWidgets('fonte 40 + textScaler 2.0 sem overflow', (t) async {
  t.view.physicalSize = const Size(720, 1280); t.view.devicePixelRatio = 2;
  await t.pumpWidget(MediaQuery(data: const MediaQueryData(textScaler: TextScaler.linear(2.0)), child: /* VerseList com 30 versículos longos, fontSize 40 */));
  expect(t.takeException(), isNull);
});
testWidgets('TalkBack: rótulo por versículo', (t) async { expect(find.bySemanticsLabel(RegExp('Versículo 16')), findsOneWidget); });
testWidgets('escolher Sl → 23 abre Salmos 23', (t) async { /* fluxo pelos pickers */ });
```
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar. O índice global de páginas é a soma dos capítulos anteriores, num total de 1189 páginas, e é convertido para `ChapterPos` pelo `kBooks`. Uma falha do repositório mostra `chapterLoadError` com um botão de tentar de novo. Ligar a aba Bíblia da Tarefa 5 a esta tela. **Step 4:** Run → PASS.
- [ ] **Step 5: Verificar no emulador/aparelho:** `flutter run`. Abrir João 3, deslizar, matar o app, reabrir e conferir se volta em João 4. **Step 6: Commit** `git commit -m "feat: leitor de capítulo com deslizar e seleção de livro"`

---

### Task 8: Trocar tradução e lado a lado

**Files:**
- Create: `app/lib/features/reader/parallel_view.dart`, `app/lib/features/reader/translation_sheet.dart`
- Modify: `app/lib/features/reader/reader_screen.dart`
- Test: `app/test/features/reader/parallel_view_test.dart`, `translation_sheet_test.dart`

**Interfaces:**
- Consumes: `BibleRepository.translations()`, `chapter()`, `ReaderSettingsNotifier.setTranslation` / `setParallel`.
- Produces:
  - `List<({int verse, Verse? left, Verse? right})> alignVerses(List<Verse> left, List<Verse> right)`, função pura em `parallel_view.dart`. A chave é o número inicial do versículo. Um combinado `1-2` ocupa a linha 1, e a linha 2 do mesmo lado fica `null`. A saída sai ordenada.
  - `class ParallelView extends StatelessWidget` mostra duas colunas por linha alinhada. Abaixo de 600 dp de largura, empilha os dois textos (esquerdo em cima, direito embaixo, com a sigla da tradução).
  - `showTranslationSheet(context)` lista as traduções do banco. O "Lado a lado" só aparece se existir mais de uma tradução.

- [ ] **Step 1: Testes que falham**
```dart
test('alinha combinado e ausente', () {
  final l = [v(1,1), v(2,2), v(3,3)];
  final r = [v(1,2), v(3,3)];           // nbv com 1-2
  final a = alignVerses(l, r);
  expect(a.map((x) => x.verse), [1, 2, 3]);
  expect(a[1].right, isNull);
  expect(a[0].right!.verseEnd, 2);
});
testWidgets('com 1 tradução o lado a lado some', (t) async { /* fake com só blivre → menu sem 'Lado a lado' */ });
testWidgets('ativar lado a lado mostra as duas siglas', (t) async {});
```
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar. **Step 4:** Run → PASS. **Step 5: Commit** `git commit -m "feat: troca de tradução e modo lado a lado"`

---

### Task 9: Busca (texto e "ir para referência")

**Files:**
- Create: `app/lib/features/search/search_screen.dart`
- Test: `app/test/features/search/search_screen_test.dart`

**Interfaces:**
- Consumes: `BibleRepository.search`, `parseReference`, `format`, `ReaderSettingsNotifier.setLastPosition`.
- Produces: `SearchScreen` (rota `/biblia/busca`) com um campo de busca autofocado e debounce de 300 ms. Se `parseReference(query)` não for nulo, o primeiro item é "Ir para João 3:16", que abre o capítulo e rola até o versículo. Abaixo vem "N resultados" e a lista (`format` da referência + snippet com os termos em negrito, marcadores `\u0002`/`\u0003`). Tocar num resultado abre o capítulo no versículo.
  - `ReaderScreen` passa a aceitar `initialVerse` (rolar até ele e destacá-lo por 2 s com a cor chama a 30%).
  - Chaves ARB: `searchHint "Palavra ou referência (ex.: Jo 3:16)"`, `searchResults "{count, plural, =0{Nenhum resultado} =1{1 resultado} other{{count} resultados}}"`, `goTo "Ir para {ref}"`, `searchTooMany "Mostrando os 200 primeiros"`

- [ ] **Step 1: Testes que falham**
```dart
testWidgets('referência vira atalho', (t) async { /* digitar 'jo 3 16' → 'Ir para João 3:16' */ });
testWidgets('termos em negrito no snippet', (t) async { /* fake devolve snippet com \u0002luz\u0003 → TextSpan 'luz' com FontWeight.w700 */ });
testWidgets('acima de 200 mostra aviso', (t) async {});
testWidgets('símbolos não quebram a tela', (t) async { /* digitar '"(' → 'Nenhum resultado' */ });
```
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar. **Step 4:** Run → PASS. **Step 5: Commit** `git commit -m "feat: busca por palavra e por referência"`

---

### Task 10: Modo culto

**Files:**
- Create: `app/lib/features/worship/worship_mode_screen.dart`
- Test: `app/test/features/worship/worship_mode_test.dart`

**Interfaces:**
- Consumes: `VerseList`, `BookPickerScreen`, `readerSettingsProvider`, `nextChapter`/`previousChapter`.
- Produces: `WorshipModeScreen` (rota `/biblia/culto`) em tela cheia (`SystemUiMode.immersiveSticky`), com `WakelockPlus.enable()` no `initState` e `disable()` no `dispose`. Fundo preto e fonte `max(settings.fontSize, 32)`. Usa um campo próprio, sem alterar a preferência salva. Uma barra fixa inferior tem 3 botões grandes (≥ 64 dp): "◀ capítulo", "Livro/capítulo" (abre o picker já no modo culto) e "capítulo ▶". Um botão "Sair" fica no topo. Nenhum feedback sonoro: `enableFeedback: false` em todos os botões. Chaves ARB: `exitWorship "Sair do modo culto"`.
- Abstração para teste: `abstract class ScreenAwake { Future<void> enable(); Future<void> disable(); }` + `screenAwakeProvider` (a implementação real usa `WakelockPlus`).

- [ ] **Step 1: Testes que falham**
```dart
testWidgets('liga tela acesa ao entrar e desliga ao sair', (t) async { /* fake ScreenAwake registra [enable, disable] */ });
testWidgets('fonte mínima 32 sem alterar preferência', (t) async { /* settings 20 → VerseList fontSize 32; prefs continua 20 */ });
testWidgets('nenhum botão com som', (t) async {
  for (final b in t.widgetList<ButtonStyleButton>(find.byWidgetPredicate((w) => w is ButtonStyleButton))) {
    expect(b.style?.enableFeedback, isFalse);
  }
});
```
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar. **Step 4:** Run → PASS. **Step 5: Commit** `git commit -m "feat: modo culto (tela acesa, letra gigante, sem som)"`

---

### Task 11: Créditos e licenças + verificação final

**Files:**
- Create: `app/lib/features/about/credits_screen.dart`, `app/assets/legal/changes_blivre.md`, `app/assets/legal/changes_nbv.md`
- Modify: `app/pubspec.yaml` (asset `assets/legal/`)
- Test: `app/test/features/about/credits_screen_test.dart`

**Interfaces:**
- Consumes: `BibleRepository.translations()` (`attribution`, `license`, `sourceUrl`).
- Produces: `CreditsScreen` (rota `/eu/creditos`), com uma seção por tradução mostrando nome, atribuição exata, licença, link da fonte e "Alterações feitas no texto", lidas de `changes_<id>.md`. A frase inicial é "Nenhuma alteração." Depois vêm as fontes (Atkinson Hyperlegible e Bricolage Grotesque — SIL Open Font License 1.1), e por fim `showLicensePage` (licenças dos pacotes). Chave ARB: `creditsTitle "Créditos e licenças"`.

- [ ] **Step 1: Teste que falha**
```dart
testWidgets('mostra atribuição de cada tradução do banco e das fontes', (t) async {
  // fake com blivre e nbv → find.textContaining('CC BY 4.0') e find.textContaining('CC BY-SA 4.0') e find.textContaining('Open Font License')
});
```
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar. **Step 4:** Run `flutter test` (a suíte inteira) → Expected: tudo PASS. Run `flutter analyze` → `No issues found!`
- [ ] **Step 5: Verificação no aparelho, sem internet.** Rodar `flutter build apk --release` (assinatura de debug por enquanto) e instalar no emulador ou no celular **em modo avião**. Conferir: (a) a primeira abertura mostra João 1 em menos de 3 s; (b) a busca "jesus chorou" acha João 11:35; (c) "Sl 23" leva a Salmos 23; (d) o lado a lado alinha; (e) a fonte 40 e o fundo preto aparecem; (f) o modo culto mantém a tela acesa por mais de 2 min; (g) com o TalkBack ligado, a leitura anuncia "Versículo 1". Registrar o tamanho do APK.
- [ ] **Step 6: Commit** `git commit -m "feat: créditos e licenças; verificação offline do plano 1"`
