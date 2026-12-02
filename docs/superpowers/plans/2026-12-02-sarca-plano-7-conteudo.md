# Sarça — Plano 7: Produção de conteúdo — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Deixar pronto e aprovado pelo verificador automático todo o conteúdo que o lançamento exige: os 366 devocionais (365 + 29/02), as 732 leituras de "Manhã e Noite" de Spurgeon traduzidas com notas, cerca de 20 planos temáticos, as referências cruzadas do OpenBible.info e as notas curtas de contexto nos versículos mais lidos.

**Architecture:** O conteúdo é dado, não código. Ele fica em arquivos JSON por idioma em `app/assets/content/pt/`, e as referências cruzadas ficam numa tabela do banco da Bíblia. Cada formato novo ganha um modelo Dart pequeno em `lib/core/content/`, para o Plano 6 só desenhar as telas, e uma regra no verificador (`tool/content/content_validator.dart`). O verificador continua bloqueando a geração do app e, ao fim deste plano, passa a exigir o conteúdo completo. Os textos são escritos em lotes por subagentes, a partir de um calendário editorial aprovado pelo dono. Cada lote só entra se passar no verificador e na revisão editorial.

**Tech Stack:** Dart (verificador e importadores em `tool/`), sqlite3, JSON. Fontes: texto original em inglês de *Morning and Evening* (C. H. Spurgeon, 1865–1866, domínio público) e `cross_references.txt` do OpenBible.info (CC BY).

**Spec:** `docs/superpowers/specs/2026-11-30-sarca-biblia-design.md`:
- 8.2: extras do Apoiador 1 (Spurgeon), 2 (estudo do versículo) e 3 (planos por tema);
- 8.3: conteúdo, validação obrigatória e calendário pela data do ano;
- nota do roteiro: o lançamento é bloqueado sem os 365 devocionais e as 732 leituras.

Plano anterior do formato: `docs/superpowers/plans/2026-12-01-sarca-plano-3-conteudo-hoje.md`. Ordem combinada com o dono em 2026-12-02: **7 → 6 → 5 → 8**.

## Global Constraints

- **Linha evangélica central**, aceita por Assembleia, Batista, Presbiteriana e Metodista. Ficam **fora** dons espirituais (línguas, profecia, cura como doutrina), forma do batismo, escatologia (arrebatamento, milênio) e predestinação/livre-arbítrio. No Spurgeon, que era batista e calvinista, a tradução é **fiel**: o texto dele não é mudado. Uma nota do tradutor no início da seção diz que são as palavras dele, de 1865.
- **Vocabulário:** "orar" (nunca "rezar"), "Senhor". Deus é tratado por "tu" ou "Senhor", nunca "você". O leitor pode ser tratado por "você". O verificador já barra "rez…" e "você" na oração, e passa a barrar também nas notas e nos planos.
- **Devocional:** versículo-chave citado **literalmente** de BLIVRE ou NBV → reflexão de **150 a 250 palavras** → aplicação → oração curta. O título é único no ano. O mesmo versículo-chave não se repete no ano.
- **Calendário pela data do ano:** chaves `MM-DD`, incluindo `02-29`. **Datas móveis (opção B, escolhida pelo dono em 2026-12-02):** o app calcula a Sexta-feira Santa, a Páscoa, o Dia das Mães (2º domingo de maio) e o Dia dos Pais (2º domingo de agosto), pelas datas do Brasil. Nesses dias ele mostra o devocional especial (`devocionais_especiais.json`: `sexta-santa`, `pascoa`, `dia-das-maes`, `dia-dos-pais`) no lugar do texto da data. Nenhum texto comum diz "hoje é Páscoa/Dia das Mães". Natal (25/12) e Ano Novo (01/01) têm data fixa e podem dizer "hoje".
- **Toda referência citada** (versículo-chave, referências entre parênteses no texto, passagens dos planos, alvo das notas e das referências cruzadas) precisa existir no banco. **Toda citação literal** precisa bater com a tradução que diz citar.
- **Spurgeon:** traduzido do **original de 1865–1866**, não das edições "atualizadas" modernas, que têm direito autoral. Os termos antigos ganham notas de rodapé curtas. A versão do texto-base fica registrada (fonte + data de acesso) em `tool/sources/spurgeon/FONTE.md`.
- **Referências cruzadas:** OpenBible.info, CC BY 4.0. A atribuição vai para Créditos e para o arquivo de licenças, no mesmo padrão das traduções.
- O conteúdo fica embutido no app e funciona sem internet.
- **Esta máquina não roda flutter test, analyze nem build.** O verificador (`dart run tool/validate_content.dart`) pode rodar aqui se a memória deixar; senão roda no GitHub, como sempre. O APK de teste só é gerado na Tarefa 9.
- Commits com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. `git push` ao fim de cada tarefa e de cada lote, no branch `plano-7`.

## Review Focus

1. **Citação "quase igual":** um versículo-chave copiado da memória, com uma palavra diferente da BLIVRE/NBV, ou um versículo combinado ("18-19") citado só pela metade. → o verificador já confere; a Tarefa 1 acrescenta um teste com um combinado e outro com aspas/travessões diferentes.
2. **Repetição ao longo do ano:** o mesmo versículo-chave, o mesmo título ou a mesma "aplicação" com outras palavras em datas diferentes. A pessoa que lê todo dia percebe. → a Tarefa 1 faz o verificador recusar versículo-chave e título repetidos; a revisão editorial de cada lote (Tarefa 3) confere os temas contra o calendário.
3. **29 de fevereiro e virada do ano:** `02-29` tem devocional e as duas leituras de Spurgeon (o original tem 29/02). Num ano sem 29/02, o 01/03 aparece normalmente. → o teste existente da virada do ano é estendido ao Spurgeon na Tarefa 1.
4. **Passagem de plano que atravessa capítulos** (ex.: "Mt 5:1–7:29"): o leitor não abre um intervalo entre capítulos. → o formato dos planos só aceita uma referência por capítulo, e o verificador recusa intervalo entre capítulos (Tarefa 1).
5. **Spurgeon desalinhado:** uma leitura com o texto do dia vizinho, ou manhã e noite trocadas, ao converter a fonte. → o importador (Tarefa 4) confere a contagem (366 × 2) e a referência de cada leitura contra uma amostra de 12 datas conferida à mão.

---

## Estrutura de arquivos

```
app/
├─ assets/content/pt/
│  ├─ devocionais.json            (existe; vai a 366)
│  ├─ spurgeon.json               novo: MM-DD → {manha, noite}
│  ├─ planos_tematicos.json       novo: lista de planos
│  └─ notas_contexto.json         novo: referência → nota
├─ assets/db/biblia.sqlite        + tabela cross_refs (gerada por tool/build_bible_db.dart)
├─ lib/core/content/
│  ├─ spurgeon_reading.dart       SpurgeonReading, SpurgeonDay
│  ├─ topical_plan.dart           TopicalPlan, TopicalPlanDay
│  └─ context_note.dart           ContextNote
├─ lib/data/content/              leitura dos novos arquivos (provider, como o dos devocionais)
└─ tool/
   ├─ content/content_validator.dart   regras novas
   ├─ sources/spurgeon/            texto original + FONTE.md + spurgeon_en.json (não vai no app)
   ├─ sources/openbible/           cross_references.txt + LICENCA.md
   ├─ import_spurgeon.dart         fonte → spurgeon_en.json (366 × 2, referência e texto)
   └─ bible_import/cross_refs.dart filtro e gravação das referências cruzadas
docs/conteudo/
├─ calendario-devocionais.md      366 linhas: data | título | versículo-chave | tema
└─ guia-editorial.md              tom, formato, vocabulário, temas evitados, exemplos
```

---

### Task 1: Formatos novos, datas móveis e verificador

**Files:**
- Create: `app/lib/core/content/spurgeon_reading.dart`, `topical_plan.dart`, `context_note.dart`, `special_days.dart`, `app/assets/content/pt/devocionais_especiais.json` (os 4 textos, escritos na Tarefa 2)
- Modify (datas móveis): `app/lib/data/content/content_repository.dart`, `app/lib/features/today/today_providers.dart`, `app/lib/features/today/devotional_screen.dart`, `app/lib/features/notifications/daily_sync.dart`
- Modify: `app/tool/content/content_validator.dart`, `app/tool/validate_content.dart`, `app/test/tool/content_validator_test.dart`

**Interfaces:**
- Produces:
  - `special_days.dart`:
    - `DateTime easterSunday(int year)`, pelo algoritmo gregoriano anônimo (Meeus/Jones/Butcher);
    - `String? specialDayFor(DateTime date)`, que devolve `'sexta-santa'` (Páscoa − 2 dias), `'pascoa'`, `'dia-das-maes'` (2º domingo de maio), `'dia-dos-pais'` (2º domingo de agosto) ou `null`.
  - `ContentRepository.devotional(String dayKey)` passa a receber a data completa `'AAAA-MM-DD'`. Usa o especial do dia, se houver, e senão o `MM-DD`. `devotionalForDayProvider` também recebe `'AAAA-MM-DD'`, e quem chama passa a data inteira (aba Hoje, tela do devocional, lembrete do devocional no `DailySync`).
  - `SpurgeonReading { String ref; String translation; String verseText; List<String> body; List<Footnote> notes; }`, com `Footnote { String mark; String text; }` (`mark` = "1", "2"…, citado no corpo como `[1]`).
  - `SpurgeonDay { SpurgeonReading morning; SpurgeonReading evening; }`. JSON: `{"manha": {...}, "noite": {...}}`, com as chaves `ref`, `translation`, `verseText`, `body`, `notes`.
  - `TopicalPlan { String id; String title; String intro; List<TopicalPlanDay> days; }`, com `TopicalPlanDay { List<String> refs; String? thought; }` (`thought` = frase curta opcional). JSON: lista em `planos_tematicos.json`.
  - `ContextNote { String ref; String text; }`. JSON: `{"Jo 3:16": "…", …}` em `notas_contexto.json`.
  - `validateContent(...)` ganha os parâmetros `spurgeon`, `topicalPlans`, `contextNotes` (mapas/listas crus) e `requireAll`:
    - `requireAll` exige 366 devocionais e 366 dias de Spurgeon com as duas leituras;
    - `validate_content.dart --require-all` passa a ler os 3 arquivos novos (ausente = vazio).
- **Regras novas:**
  - **Devocional:** versículo-chave repetido no ano é erro (mostra as duas datas). Título repetido é erro.
  - **Spurgeon:**
    - `verseText` bate literalmente com a tradução citada;
    - cada `[n]` do corpo tem nota, e cada nota é usada;
    - corpo de 200 a 700 palavras;
    - "rez…" é barrado.
  - **Plano temático:**
    - `id` único em `kebab-case`;
    - de 5 a 31 dias, cada dia com 1 a 4 referências;
    - cada referência existe;
    - intervalo entre capítulos é recusado;
    - introdução de 40 a 120 palavras;
    - "rez…" é barrado.
  - **Nota de contexto:**
    - a chave existe no banco;
    - texto de 30 a 90 palavras;
    - "rez…" é barrado;
    - referências entre parênteses existem.

- [ ] **Step 1: Testes que falham** (em `content_validator_test.dart`, com o `lookup` falso que ele já usa, e em `test/core/content/special_days_test.dart`)
```dart
test('easterSunday: 2026-04-05, 2027-03-28, 2028-04-16, 2029-04-01, 2030-04-21', ...);
test('specialDayFor: 2027-03-26 sexta-santa, 2027-05-09 dia-das-maes, 2027-08-08 dia-dos-pais, 2027-05-16 null', ...);
test('devotional("2027-03-28") devolve o especial pascoa; "2028-03-28" devolve o de 03-28', ...);
test('verificador: os 4 especiais existem com --require-all e seguem as regras do devocional', ...);
test('devocional: versículo-chave repetido em duas datas é erro com as duas datas', ...);
test('devocional: título repetido é erro', ...);
test('devocional: citação de versículo combinado 18-19 pela metade é erro', ...);      // Review Focus 1
test('devocional: aspas curvas e espaço antes da pontuação não acusam erro falso', ...); // Review Focus 1
test('spurgeon: [2] sem nota, nota sem uso e verso que não bate são erros', ...);
test('spurgeon: --require-all exige 366 dias com manhã e noite, inclusive 02-29', ...);  // Review Focus 3
test('plano: "Mt 5:1-7:29" é recusado; "Mt 5", "Mt 6", "Mt 7" passam', ...);              // Review Focus 4
test('plano: id repetido, 4 dias ou 5 referências num dia são erros', ...);
test('nota: chave inexistente (Jo 3:99) e "rezar" são erros', ...);
test('conteúdo real atual continua sem erros (sem --require-all)', ...);
```
- [ ] **Step 2:** Push → CI. **Esperado:** FALHA.
- [ ] **Step 3:** Implementar os modelos com `fromJson` e as regras. A contagem de palavras usa a mesma função dos devocionais.
- [ ] **Step 4:** Push → CI: PASSA; `flutter analyze` limpo.
- [ ] **Step 5:** Commit `feat: formatos de Spurgeon, planos temáticos e notas + regras do verificador` + push.

---

### Task 2: Guia editorial e calendário dos 366 devocionais (aprovação do dono)

**Files:**
- Create: `docs/conteudo/guia-editorial.md`, `docs/conteudo/calendario-devocionais.md`

- [ ] **Step 1: Guia editorial** (uma página). Contém:
  - o tom: acolhedor, simples, bíblico, sem jargão de seminário, um exemplo de vida comum por texto;
  - o formato e as medidas do verificador;
  - o vocabulário e os temas evitados (Global Constraints);
  - as regras das datas móveis;
  - 2 devocionais já existentes como modelo (01/01 e 25/12).
- [ ] **Step 2: Calendário.** 366 linhas `MM-DD | título | versículo-chave (ref + tradução) | tema em 3 palavras`:
  - mantém os 33 que já existem;
  - cada mês tem um fio condutor leve (ex.: janeiro "recomeço e hábito", maio "família", dezembro "Advento e Natal");
  - os livros variam (AT e NT, pelo menos 40 livros diferentes no ano);
  - nenhum versículo-chave ou título se repete.

  Um script descartável confere o calendário contra o banco: cada referência existe e não há repetição.
- [ ] **Step 3: Amostra para o dono.**
  - Escrever 5 devocionais novos de meses diferentes (um de luto, um de família, um de trabalho, um de ansiedade e um da cruz/ressurreição de março–abril), já no JSON e aprovados pelo verificador.
  - Mostrar ao dono, em português simples: o guia, um resumo do calendário (os 12 fios condutores) e os 5 textos.
  - **Esperar o OK do dono antes da Tarefa 3.** O que ele pedir de mudança entra no guia.
- [ ] **Step 4:** Commit `docs: guia editorial e calendário dos devocionais` + push.

---

### Task 3: Escrever os devocionais que faltam (12 lotes, um por mês)

**Files:**
- Modify: `app/assets/content/pt/devocionais.json`

- [ ] **Step 1: Por mês, de janeiro a dezembro.** Um subagente recebe:
  - o guia;
  - as linhas daquele mês do calendário;
  - os textos já prontos do mês, para não repetir.

  Ele escreve os dias que faltam direto no JSON. Cada versículo-chave é copiado do banco (`SELECT text FROM verses …`), nunca de memória.
- [ ] **Step 2:** `dart run tool/validate_content.dart` (aqui ou no CI): zero erros no mês.
- [ ] **Step 3: Revisão editorial do lote** por outro subagente, que confere:
  - o tom do guia;
  - nenhum tema que divide;
  - nenhuma ideia repetida de outro mês (recebe os títulos e as aplicações do ano);
  - a teologia central;
  - o português correto.

  Os pontos dele são corrigidos e o lote é verificado de novo.
- [ ] **Step 4:** Commit por lote `content: devocionais de <mês>` + push.
- [ ] **Step 5:** Depois de dezembro, rodar `--require-all` só para os devocionais. **Esperado:** 366, zero erros.

---

### Task 4: Spurgeon — texto original e importador

**Files:**
- Create: `app/tool/sources/spurgeon/` (texto original, `FONTE.md`), `app/tool/import_spurgeon.dart`, `app/tool/sources/spurgeon/spurgeon_en.json`
- Test: `app/test/tool/import_spurgeon_test.dart`

**Interfaces:**
- Produces: `spurgeon_en.json`, no formato `{"MM-DD": {"morning": {"ref": "Jos 5:12", "verseEn": "…", "body": ["…"]}, "evening": {…}}}`, com 366 chaves. A `ref` já vem na abreviação portuguesa, convertida do inglês ("Joshua 5:12" → "Js 5:12") por uma tabela de nomes em inglês dos 66 livros.

- [ ] **Step 1: Achar a fonte.**
  - Procurar uma transcrição em domínio público da edição original. Primeiro o Project Gutenberg; se não houver, a CCEL ou o Internet Archive (digitalização de 1865/1866).
  - Registrar em `FONTE.md`: o endereço, a edição, a data de acesso e por que é domínio público.
  - **Recusar** "updated edition", "revised by…" e qualquer texto com direito autoral moderno.
  - Se não houver fonte limpa, parar e explicar ao dono.
- [ ] **Step 2: Testes que falham.**
```dart
test('importador: 366 datas, cada uma com manhã e noite', ...);
test('importador: 12 datas conferidas à mão têm a referência certa (01-01 manhã Js 5:12, ...)', ...); // Review Focus 5
test('importador: nomes de livros em inglês viram a abreviação do app (Song of Solomon → Ct)', ...);
```
  As 12 datas da amostra (1 por mês, manhã e noite alternadas) são conferidas no texto original no Step 1 e escritas no teste.
- [ ] **Step 3:** Implementar o importador, rodar e gravar `spurgeon_en.json`. Push → CI: PASSA.
- [ ] **Step 4:** Commit `feat: texto original de Manhã e Noite (Spurgeon) importado` + push.

---

### Task 5: Spurgeon — tradução em 24 lotes (meio mês cada)

**Files:**
- Modify: `app/assets/content/pt/spurgeon.json`
- Create: `docs/conteudo/guia-spurgeon.md` (glossário e decisões de tradução)

- [ ] **Step 1: Guia de tradução** (uma página):
  - fidelidade ao sentido e ao tom do sermão;
  - frases longas podem ser divididas, sem perder ideia;
  - a citação bíblica no início vem **da BLIVRE** (`verseText` do banco), e não traduzida do inglês;
  - as citações bíblicas no meio do texto são traduzidas do inglês, com a referência entre parênteses quando o original a dá;
  - as notas de rodapé explicam termos antigos, costumes vitorianos e alusões ("puritano", "o velho Adão", "Bunyan");
  - um glossário fixo para termos repetidos.

  Antes do 1º lote, mostrar ao dono 2 leituras traduzidas (01/01 manhã e noite).
- [ ] **Step 2: 24 lotes de cerca de 30 leituras.** Para cada lote:
  1. Um subagente traduz a partir de `spurgeon_en.json`, com o guia e o glossário.
  2. Rodar o verificador: zero erros.
  3. Outro subagente revisa a fidelidade, comparando uma amostra de 5 leituras do lote com o inglês, e o português.
  4. Commit `content: Spurgeon <01–15/mês>` + push.
- [ ] **Step 3:** Depois do último lote, rodar `--require-all` para o Spurgeon: 366 dias × 2, zero erros.

---

### Task 6: Planos temáticos (cerca de 20)

**Files:**
- Modify: `app/assets/content/pt/planos_tematicos.json`

- [ ] **Step 1: Escrever os planos.** Temas e duração:

  | Plano | Dias |
  |---|---|
  | ansiedade | 7 |
  | luto | 10 |
  | casamento | 14 |
  | finanças | 10 |
  | jovens | 14 |
  | novos convertidos | 21 |
  | Natal / Advento | 24 |
  | Páscoa (a semana da cruz) | 8 |
  | medo | 7 |
  | perdão | 7 |
  | gratidão | 7 |
  | oração | 14 |
  | pais e filhos | 10 |
  | solidão | 7 |
  | trabalho | 7 |
  | esperança no sofrimento | 14 |
  | sabedoria (Provérbios) | 31 |
  | o Sermão do Monte | 10 |
  | o fruto do Espírito | 9 |
  | servir na igreja | 7 |

  Cada plano tem uma introdução curta e, por dia, 1 a 4 passagens e uma frase opcional. Os temas que dividem ficam fora.
- [ ] **Step 2:** Verificador: zero erros. Uma revisão editorial confere se as passagens servem ao tema.
- [ ] **Step 3:** Commit `content: 20 planos temáticos` + push.

---

### Task 7: Referências cruzadas (OpenBible.info) no banco da Bíblia

**Files:**
- Create: `app/tool/sources/openbible/` (`cross_references.txt` baixado, `LICENCA.md`), `app/tool/bible_import/cross_refs.dart`
- Modify: `app/tool/build_bible_db.dart` (tabela nova), `app/assets/db/biblia.sqlite` (gerado), `app/lib/data/content/content_database.dart` (tabela no drift), `app/lib/data/content/bible_repository.dart` (`crossRefs`), `app/assets/legal/` e a tela de Créditos (atribuição)
- Test: `app/test/tool/cross_refs_test.dart`, `app/test/data/content/real_bible_db_test.dart` (casos novos)

**Interfaces:**
- Produces:
  - Tabela `cross_refs(book, chapter, verse, to_book, to_chapter, to_verse_start, to_verse_end, votes, rank)`, com índice em `(book, chapter, verse)`.
  - **Filtro:** só `votes >= 5`, até 8 por versículo, por `votes` decrescente. O alvo precisa existir na BLIVRE.
  - `Future<List<BibleRef>> BibleRepository.crossRefs(int book, int chapter, int verse)`.

- [ ] **Step 1: Testes que falham**
```dart
test('cross_refs: converte "Gen.1.1 John.1.1 334" e o intervalo "Ps.33.6-Ps.33.9"', ...);
test('cross_refs: votos < 5 saem; no máximo 8 por versículo, mais votados primeiro', ...);
test('banco real: Jo 3:16 tem referências cruzadas e todas existem', ...);
test('Créditos mostra OpenBible.info e CC BY 4.0', ...);
```
- [ ] **Step 2:** Push → CI: FALHA.
- [ ] **Step 3:** Implementar e gerar o banco **no CI**, num workflow com o mesmo passo do `build_bible_db`, porque a geração pesa. Baixar o `biblia.sqlite` gerado como artefato e comitar. Conferir que o banco não cresceu mais de 6 MB; se crescer, subir o corte de votos.
- [ ] **Step 4:** Push → CI: PASSA.
- [ ] **Step 5:** Commit `feat: referências cruzadas do OpenBible.info` + push.

---

### Task 8: Notas de contexto nos versículos mais lidos

**Files:**
- Modify: `app/assets/content/pt/notas_contexto.json`

- [ ] **Step 1: Escolher os versículos.** Uma lista de cerca de **300** versículos mais lidos, montada com dois critérios:
  - os versículos com mais referências cruzadas no OpenBible.info (os mais votados);
  - os 366 versículos do dia que o app já tem.

  Grava em `docs/conteudo/versiculos-com-nota.md`.
- [ ] **Step 2: Escrever as notas em 6 lotes de 50.** Cada nota tem 30 a 90 palavras e diz:
  - quem fala, para quem e quando;
  - o sentido de uma palavra-chave;
  - como o versículo se liga ao livro.

  Tudo sem opinião denominacional. Cada lote passa no verificador e numa revisão editorial.
- [ ] **Step 3:** Commit por lote `content: notas de contexto <n>/6` + push.

---

### Task 9: Bloqueio do lançamento, revisão final e APK

- [ ] **Step 1:** Ligar `--require-all` no CI (`testes.yml`) e no Gradle (`validateContent`, só na geração **release**; o debug continua sem a exigência). Push → CI: PASSA.
- [ ] **Step 2: Revisão final do Plano 7** por um revisor novo, que confere:
  - uma amostra aleatória de 30 devocionais, 20 leituras de Spurgeon (contra o inglês), 5 planos e 30 notas;
  - o verificador e o importador.

  Corrigir os pontos importantes e rodar o CI de novo.
- [ ] **Step 3:** Merge `plano-7` → `main`, etiqueta `apk-plano-7`, baixar para `C:\appbiblia\apk-teste\Sarca-teste.apk`.
- [ ] **Step 4: Roteiro para o dono.** O app ainda não tem telas de Spurgeon, planos temáticos e notas: são do Apoiador e vêm no Plano 6. O dono:
  1. abre a aba Hoje e confere o devocional de hoje;
  2. muda a data do celular para 3 dias diferentes (por exemplo 15/03, 10/07 e 29/02 de 2028) e lê os devocionais;
  3. lê por amostragem, no arquivo em `docs/conteudo/` ou numa página que Claude publica, 3 leituras de Spurgeon e 2 planos temáticos, e diz se o tom está certo.
