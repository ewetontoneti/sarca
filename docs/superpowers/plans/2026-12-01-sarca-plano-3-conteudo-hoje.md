# Sarça — Plano 3: Conteúdo e aba Hoje — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Dar ao app o hábito diário: o devocional pela data do ano, o versículo do dia, os 4 planos básicos de leitura, a aba Hoje e a aba Planos. Todo o conteúdo passa por um validador que bloqueia a geração do app se uma referência não existir ou se uma citação não bater com a Bíblia.

**Architecture:** O conteúdo editorial fica em JSON dentro de `app/assets/content/pt/`, embutido no app e lido sem internet pelo `assetTextLoaderProvider`, que já existe. Um validador em Dart puro (`tool/content/`) confere cada referência e cada citação contra `assets/db/biblia.sqlite`. Ele roda como teste e também como tarefa do Gradle antes de cada geração do app. Os 4 planos básicos são calculados em código, sem JSON. O progresso do devocional e dos planos vai para o banco do usuário, que passa da versão 2 para a 3 com migração testada (o fluxo `drift_dev make-migrations` já está configurado em `app/build.yaml`).

**Tech Stack:** Flutter 3.44, drift (+ `drift_dev make-migrations`), sqlite3 (no validador), flutter_riverpod, go_router, intl.

**Spec:** `docs/superpowers/specs/2026-11-30-sarca-biblia-design.md`, seções 2, 4, 8.2 ("Devocional do dia", "Versículo do dia", "Planos básicos"), 8.3 (formato, validação, calendário), 8.4 ("Sequência de dias tolerante") e 8.6 ("Tela inicial (aba Hoje)"). Roteiro: `docs/superpowers/plans/2026-11-30-sarca-roteiro-de-planos.md`, linha 3. Plano anterior: `docs/superpowers/plans/2026-11-30-sarca-plano-2-dados-usuario.md`.

## Global Constraints

- O devocional e o versículo do dia seguem a **data local do aparelho**, com a chave `MM-DD`. Existem 366 chaves, incluindo `02-29`, e todos leem o mesmo texto no mesmo dia.
- Os planos de leitura começam no dia em que a pessoa escolhe começar. O dia do plano é contado pela data local, nunca por horas corridas.
- Formato do devocional: versículo-chave → reflexão (150 a 250 palavras) → aplicação → oração curta.
- Vocabulário: "orar" e "Senhor". Deus é tratado por "tu" ou "Senhor", nunca por "você". A palavra "rezar" (e suas formas) é proibida em todo o conteúdo.
- O validador bloqueia a geração do app quando uma referência não existe (livro, capítulo, versículo) ou quando uma citação literal não bate com a tradução que diz citar.
- Planos básicos: Bíblia em 1 ano (365 dias), Novo Testamento em 90 dias, Salmos e Provérbios em 31 dias, Evangelhos em 30 dias.
- **Um dia conta** para a sequência quando a pessoa lê o devocional do dia, conclui ≥ 1 capítulo ou completa um dia de plano (`ActivityKind.devotional`, `.chapter`, `.plan`, que já existem).
- Nada do banco do usuário é apagado: excluir grava `deleted_at`. A migração 2→3 não pode perder nenhum dado. Toda gravação que lê e depois escreve roda dentro de `_db.transaction`, e as tabelas novas têm índice único na chave natural (como as da v2).
- Nenhum som. Nenhum texto de interface fora do ARB. Botões com pelo menos 56 dp. Rótulos para o TalkBack.
- Todo conteúdo funciona sem internet.
- Commits com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. `git push` ao fim de cada tarefa.
- Máquina com 5,7 GB de RAM: rodar a suíte com `flutter test --concurrency=1` e nunca junto com uma geração do app.

## Review Focus

1. **Virada do ano e 29 de fevereiro:** às 23:59 de 31/12 o devocional é o `12-31`, e às 00:01 de 01/01 é o `01-01`. Em 2028 (bissexto), o dia 29/02 mostra o `02-29`. Um plano começado em 30/12/2026 está no dia 4 em 02/01/2027. → testes na Tarefa 3 e na Tarefa 5.
2. **Versículo do dia que não existe igual na tradução atual** (versículo combinado como 18-19, ou ausente na NBV): o cartão mostra o bloco que contém o versículo, e se nada for achado usa o texto da BLIVRE, nunca um cartão vazio. → teste na Tarefa 3.
3. **Migração do banco do usuário 2→3:** destaques, notas, favoritos, capítulos lidos, dias e conquistas de quem já usa o app continuam iguais depois da atualização. → teste na Tarefa 4.
4. **Concluir duas vezes e sair do plano:** tocar duas vezes em "Concluí" (devocional ou dia de plano) não duplica nada. Sair do plano e começar de novo inicia do dia 1, mas os capítulos já lidos continuam lidos. → testes na Tarefa 4 e na Tarefa 5.
5. **Citação com aspas e espaços tipográficos:** uma citação copiada com aspas curvas, espaço duro ou quebra de linha bate com o texto do banco depois da mesma normalização usada na importação da Bíblia. Uma palavra trocada falha. → teste na Tarefa 1.

---

## Estrutura de arquivos

```
app/
├─ assets/content/pt/
│  ├─ devocionais.json          { "MM-DD": Devotional }
│  └─ versiculos_do_dia.json    { "MM-DD": "Jo 3:16" }  (366 chaves)
├─ tool/
│  ├─ content/content_validator.dart   validateContent(...) → List<ContentError>
│  └─ validate_content.dart            CLI; sai com código 1 se houver erro
├─ android/app/build.gradle.kts        preBuild depende de validateContent
└─ lib/
   ├─ core/content/
   │  ├─ content_day.dart       contentDayKey(DateTime) → 'MM-DD'
   │  └─ devotional.dart        classes Devotional, KeyVerse (+ fromJson)
   ├─ core/plans/
   │  ├─ basic_plans.dart       ReadingPlan, kBasicPlans, planDays(...)
   │  └─ plan_progress.dart     calendarDay(...), nextDayToRead(...)
   ├─ data/content/content_repository.dart   lê os JSON (assetTextLoader)
   ├─ data/user/ (+ tabelas DevotionalReads, PlanEnrollments, PlanDayCompletions)
   ├─ features/today/
   │  ├─ today_screen.dart, today_providers.dart
   │  ├─ verse_of_day_card.dart
   │  └─ devotional_screen.dart
   └─ features/plans/
      ├─ plans_screen.dart, plan_detail_screen.dart, plan_day_screen.dart
      └─ plan_service.dart, plan_providers.dart
```

---

### Task 1: Formato do conteúdo e validador que bloqueia a geração do app

**Files:**
- Create: `app/tool/content/content_validator.dart`, `app/tool/validate_content.dart`
- Create: `app/lib/core/content/devotional.dart`, `app/lib/core/content/content_day.dart`
- Modify: `app/android/app/build.gradle.kts` (tarefa `validateContent`, da qual `preBuild` depende)
- Test: `app/test/tool/content_validator_test.dart` (com um banco SQLite mínimo criado no teste, no mesmo esquema de `tool/bible_import/db_writer.dart`)

**Interfaces:**
- Produces:
  - `class KeyVerse { String ref; String translation; String text; }` (`translation` ∈ `blivre`, `nbv`)
  - `class Devotional { String title; KeyVerse verse; List<String> body; String application; String prayer; }` com `factory Devotional.fromJson(Map<String, Object?>)`. `body` é uma lista de parágrafos.
  - `String contentDayKey(DateTime local)` → `'MM-DD'` (ex.: `DateTime(2026,12,31,23,59)` → `'12-31'`)
  - `List<String> allContentDayKeys()` → as 366 chaves em ordem (`01-01` … `12-31`, com `02-29`)
  - `class ContentError { String where; String message; }` e `List<ContentError> validateContent({required Map<String, Object?> devotionals, required Map<String, Object?> versesOfDay, required VerseLookup lookup, bool requireAllDevotionals = false})`
  - `typedef VerseLookup = String? Function(String translation, int book, int chapter, int verse)`: o texto do versículo, ou null se não existir. No CLI, ele é implementado sobre `assets/db/biblia.sqlite`.
  - Regras: (a) toda referência de `versesOfDay`, de `verse.ref` e as citadas entre parênteses no `body`, na `application` e na `prayer` (regex sobre `parseReference`, por exemplo "(Rm 8:28)") precisam existir na BLIVRE, e para intervalos cada versículo precisa existir; (b) `verse.text`, normalizado, é igual à junção com espaço dos versículos do intervalo na tradução indicada; (c) `versesOfDay` tem as 366 chaves; (d) com `requireAllDevotionals`, os devocionais também têm as 366; (e) as chaves seguem `MM-DD` válido; (f) `rezar`, `reza`, `rezou`, `rezando` (sem diferenciar maiúsculas) não aparecem em nenhum campo; (g) `prayer` não contém `você`/`vocês`; (h) o `body` tem de 150 a 250 palavras; (i) `title`, `application` e `prayer` não ficam vazios.
  - Normalização da comparação: a mesma da importação (espaços especiais viram espaço comum, espaços repetidos viram um só, espaço antes de pontuação é removido) mais aspas curvas → retas e `trim`. **Reusar a função de normalização de `tool/bible_import/`**; se ela não estiver exposta, extraí-la para `tool/bible_import/text_normalize.dart` e usar nos dois lugares.
- CLI: `dart run tool/validate_content.dart [--require-all]` imprime um erro por linha (`devocionais.json 12-03: citação não bate com NBV Jo 3:16`) e sai com o código 1 se houver algum erro; sem erros, imprime `Conteúdo OK: N devocionais, 366 versículos do dia` e sai com 0.
- Gradle: `tasks.register<Exec>("validateContent") { workingDir = rootProject.file(".."); commandLine("dart", "run", "tool/validate_content.dart") }` e `tasks.named("preBuild") { dependsOn("validateContent") }`. No Windows, usar `dart.bat` quando `System.getProperty("os.name")` começa com "Windows".

- [ ] **Step 1: Testes que falham**
```dart
test('referência inexistente falha', ...);            // "Jo 3:99" em versesOfDay → erro que cita "Jo 3:99"
test('citação com palavra trocada falha', ...);
test('citação com aspas curvas, espaço duro e quebra de linha passa', ...);
test('intervalo Jo 3:16-17 junta os dois versículos com espaço', ...);
test('faltando 02-29 em versesOfDay falha', ...);
test('"rezar" em qualquer campo falha; "você" na oração falha; "você" na reflexão passa', ...);
test('reflexão com 149 palavras falha; com 150 passa', ...);
test('referência entre parênteses no corpo é conferida', ...);   // "(Rm 8:99)" falha
test('requireAllDevotionals exige as 366 chaves', ...);
test('contentDayKey: 31/12 23:59 → 12-31; 01/01 00:01 → 01-01; 29/02/2028 → 02-29', ...);
test('allContentDayKeys tem 366 chaves únicas, começa em 01-01 e termina em 12-31', ...);
```
- [ ] **Step 2:** Rodar `flutter test --concurrency=1 test/tool/content_validator_test.dart`. Esperado: FALHA (funções não existem).
- [ ] **Step 3:** Implementar os arquivos de Interfaces e a tarefa do Gradle. Criar `assets/content/pt/devocionais.json` como `{}` e `versiculos_do_dia.json` provisório com as 366 chaves apontando para `Jo 3:16` (a Tarefa 2 troca pelo conteúdo real) e declarar `assets/content/pt/` no `pubspec.yaml`.
- [ ] **Step 4:** Rodar o teste: PASSA. Rodar `dart run tool/validate_content.dart`: imprime `Conteúdo OK: 0 devocionais, 366 versículos do dia`. Trocar temporariamente uma chave para `Jo 3:99`, rodar `flutter build apk --debug` e confirmar que a geração **falha** na tarefa `validateContent`; desfazer a troca.
- [ ] **Step 5: Commit** `feat: formato do conteúdo e validador que bloqueia a geração do app`

---

### Task 2: Conteúdo inicial (versículo do dia completo e devocionais de dezembro)

**Files:**
- Modify: `app/assets/content/pt/versiculos_do_dia.json`, `app/assets/content/pt/devocionais.json`
- Test: `app/test/content/real_content_test.dart` (roda `validateContent` sobre os arquivos reais e o banco real `assets/db/biblia.sqlite`)

**Interfaces:**
- Consumes: `validateContent`, `allContentDayKeys`, `Devotional` (Tarefa 1).

- [ ] **Step 1: Teste** `real_content_test.dart`: `validateContent(...)` sobre os arquivos reais devolve lista vazia; `versesOfDay` tem 366 chaves sem referência repetida em dias seguidos; existem devocionais para `12-02` a `12-31`, `01-01` e `02-29`.
- [ ] **Step 2:** Rodar o teste. Esperado: FALHA (conteúdo provisório).
- [ ] **Step 3: Escrever o conteúdo.**
  - **Versículos do dia (366):** versículos curtos e consoladores, de 1 a 3 versículos cada, cobrindo AT e NT, sem repetir referência no ano. Datas especiais: `12-25` é Lc 2:11; `01-01` é Lm 3:22-23; Páscoa não tem data fixa, então não usar. Nada de temas que dividem as denominações (dons, forma do batismo, escatologia, predestinação).
  - **Devocionais (32):** de `12-02` a `12-31`, mais `01-01` e `02-29`, no formato e no vocabulário das Global Constraints. O versículo-chave é citado **literalmente da NBV**, copiado do banco com `sqlite3 assets/db/biblia.sqlite "select text from verses where translation='nbv' and book=… and chapter=… and verse=…"` ou com um pequeno script Dart. Linha evangélica central; temas de dezembro: Advento e Natal (encarnação, esperança, paz, alegria, gratidão), e no `12-31` e `01-01` a fidelidade de Deus no ano.
- [ ] **Step 4:** Rodar o teste e `dart run tool/validate_content.dart`. Esperado: PASSA, `Conteúdo OK: 32 devocionais, 366 versículos do dia`.
- [ ] **Step 5: Commit** `content: versículo do dia (366) e devocionais de dezembro`

---

### Task 3: Leitura do conteúdo no app (devocional de hoje e versículo do dia)

**Files:**
- Create: `app/lib/data/content/content_repository.dart`, `app/lib/features/today/today_providers.dart`
- Test: `app/test/features/today/today_providers_test.dart`

**Interfaces:**
- Consumes: `assetTextLoaderProvider` (existe em `features/about/credits_screen.dart`), `clockProvider`, `bibleRepositoryProvider`, `currentTranslationProvider`, `blockIndexOf` (em `verse_list.dart`), `parseReference`, `contentDayKey`, `Devotional`.
- Produces:
  - `class ContentRepository { Future<Devotional?> devotional(String dayKey); Future<BibleRef> verseOfDay(String dayKey); }`, que lê e guarda os dois JSON na primeira chamada
  - `final contentRepositoryProvider = Provider<ContentRepository>`
  - `final todayKeyProvider = Provider<String>` → a chave `MM-DD` derivada de `ref.watch(currentDayProvider)` (que já existe em `core/current_day.dart` e vira à meia-noite e ao voltar do segundo plano)
  - `final todayDevotionalProvider = FutureProvider<Devotional?>` (null quando o dia ainda não tem texto)
  - `typedef VerseOfDay = ({BibleRef ref, String text, String translationShort})`
  - `final verseOfDayProvider = FutureProvider<VerseOfDay>`: busca o capítulo na tradução atual e junta, com espaço, os blocos que cobrem o intervalo (`blockIndexOf` para cada versículo, sem repetir bloco). Se nenhum bloco for achado, usa a BLIVRE.
- [ ] **Step 1: Testes que falham** (com `FixedClock` e `FakeBibleRepository`; o JSON é fornecido pelo override de `assetTextLoaderProvider`)
```dart
test('31/12 23:59 traz o devocional 12-31; 01/01 00:01 traz o 01-01', ...);
test('dia sem devocional → null', ...);
test('29/02/2028 traz o 02-29', ...);
test('versículo do dia junta o intervalo Lm 3:22-23', ...);
test('versículo combinado 18-19 na tradução atual mostra o bloco, sem repetir', ...);
test('versículo ausente na tradução atual usa a BLIVRE', ...);
```
- [ ] **Step 2:** FALHA. **Step 3:** Implementar. **Step 4:** PASSA.
- [ ] **Step 5: Commit** `feat: devocional de hoje e versículo do dia a partir do conteúdo embutido`

---

### Task 4: Banco do usuário versão 3 (devocional lido e planos) com migração

**Files:**
- Modify: `app/lib/data/user/user_database.dart` (+ `.g.dart`), `app/lib/data/user/user_data_repository.dart`
- Modify: `app/drift_schemas/`, `app/lib/data/user/user_database.steps.dart` e `app/test/drift/user_database/` (todos gerados por `dart run drift_dev make-migrations`)
- Test: `app/test/data/user/user_data_v2_test.dart`, `app/test/data/user/migration_test.dart`

**Interfaces:**
- Novas tabelas, com o mesmo padrão das existentes (`id` UUID, `createdAt`, `updatedAt`, `deletedAt`, `app`):
  - `DevotionalReads(dayKey TEXT 'AAAA-MM-DD')`, uma linha por data (índice único em `dayKey`)
  - `PlanEnrollments(planId TEXT, startDay TEXT 'AAAA-MM-DD')`, e sair do plano grava `deletedAt`
  - `PlanDayCompletions(enrollmentId TEXT, day INTEGER)`, uma linha por (inscrição, dia) (índice único)
- `schemaVersion => 3`; acrescentar `from2To3: (m, schema) async { createTable ×3 + índices }` ao `stepByStep` que já existe. Depois de mudar as tabelas, rodar `dart run drift_dev make-migrations` para gravar o esquema 3 e atualizar o teste gerado.
- `UserDataRepository` ganha:
  - `Future<void> markDevotionalRead(String dayKey)` (idempotente) e `Stream<bool> watchDevotionalRead(String dayKey)`
  - `Future<String> startPlan(String planId, String startDay)`: cria uma inscrição nova; se já houver uma ativa do mesmo plano, devolve o id dela
  - `Future<void> leavePlan(String enrollmentId)` (grava `deletedAt`)
  - `Stream<List<PlanEnrollmentRow>> watchActiveEnrollments()` (a mais recente primeiro)
  - `Future<void> setPlanDayDone(String enrollmentId, int day, bool done)` (idempotente, reaproveita a linha) e `Stream<Set<int>> watchPlanDaysDone(String enrollmentId)`
  - `typedef PlanEnrollmentRow = ({String id, String planId, String startDay})`
- [ ] **Step 1: Testes que falham**
```dart
test('marcar devocional lido duas vezes deixa uma linha', ...);
test('startPlan duas vezes no mesmo plano devolve a mesma inscrição', ...);
test('sair e começar de novo cria inscrição nova sem dias concluídos', ...);
test('setPlanDayDone idempotente; desmarcar grava deleted_at', ...);
test('migração 2→3 mantém destaques, notas, favoritos, capítulos, dias e conquistas', ...); // em test/drift/user_database/migration_test.dart, no padrão do teste 1→2
```
- [ ] **Step 2:** FALHA. **Step 3:** Implementar e gerar código (`dart run build_runner build`). **Step 4:** PASSA, inclusive o teste de migração gerado pelo drift.
- [ ] **Step 5: Commit** `feat: banco do usuário v3 (devocional lido e planos) com migração testada`

---

### Task 5: Planos básicos e serviço de plano

**Files:**
- Create: `app/lib/core/plans/basic_plans.dart`, `app/lib/core/plans/plan_progress.dart`
- Create: `app/lib/features/plans/plan_service.dart`, `app/lib/features/plans/plan_providers.dart`
- Test: `app/test/core/plans/basic_plans_test.dart`, `app/test/features/plans/plan_service_test.dart`

**Interfaces:**
- Consumes: `kBooks`, `ChapterPos`, `UserDataRepository` (Tarefa 4), `ProgressService.recordActivity` e `completeChapter`, `ActivityKind.plan`, `dayKey`.
- Produces:
  - `enum BasicPlanId { bibleYear, newTestament90, psalmsProverbs31, gospels30 }`, com o id gravado no banco = `name`
  - `class ReadingPlan { BasicPlanId id; int days; }` e `const kBasicPlans` na ordem acima (365, 90, 31, 30)
  - `List<List<ChapterPos>> planDays(BasicPlanId id)`. Para Bíblia em 1 ano, NT e Evangelhos, os capítulos da faixa em ordem canônica são divididos em dias contíguos: o dia `d` (base 0) recebe os índices `[d*N ~/ D, (d+1)*N ~/ D)`. A faixa é: 1189 capítulos de Gênesis a Apocalipse; 260 de Mateus a Apocalipse; 89 de Mateus a João. Salmos e Provérbios: o dia `d` (base 1) tem Provérbios `d` mais os Salmos da mesma divisão (150 salmos em 31 dias).
  - `int calendarDay(String startDay, String today)`: dias entre as datas locais + 1, calculados com datas UTC à meia-noite (sem horas corridas)
  - `int? nextDayToRead(Set<int> done, int days)`: o menor dia de 1..days que não está em `done`, ou null se todos estão
  - `class PlanService { Future<Set<AchievementCode>> completeDay(String enrollmentId, BasicPlanId plan, int day); Future<void> uncompleteDay(String enrollmentId, int day); }`. `completeDay` marca como lidos todos os capítulos do dia (`setChapterRead`), grava o dia, chama `recordActivity(ActivityKind.plan)` e devolve as conquistas novas.
  - Providers: `planServiceProvider`, `activeEnrollmentsProvider` (stream), `planDaysDoneProvider` (family por enrollmentId)
- [ ] **Step 1: Testes que falham**
```dart
test('cada plano cobre exatamente sua faixa, sem repetir nem pular capítulo', ...);
test('Bíblia em 1 ano: 365 dias, cada dia com 3 ou 4 capítulos', ...);
test('Salmos e Provérbios: dia 1 tem Pv 1 e Sl 1–4; dia 31 tem Pv 31 e termina em Sl 150', ...);
test('calendarDay: começo em 2026-12-30 → 2027-01-02 é o dia 4; troca de horário de verão não muda o dia', ...);
test('nextDayToRead pula os dias concluídos e devolve null no fim', ...);
test('completeDay marca os capítulos, grava o dia e conta a sequência; repetir não duplica', ...);
```
- [ ] **Step 2:** FALHA. **Step 3:** Implementar. **Step 4:** PASSA.
- [ ] **Step 5: Commit** `feat: 4 planos básicos e serviço de plano`

---

### Task 6: Aba Hoje e tela do devocional

**Files:**
- Create: `app/lib/features/today/today_screen.dart`, `verse_of_day_card.dart`, `devotional_screen.dart`
- Modify: `app/lib/core/router.dart` (`/hoje` → `TodayScreen`; `/hoje/devocional`), `app/lib/l10n/app_pt.arb`; remover `today_placeholder.dart` (o modo culto usa `TodayPlaceholder` na rota `/culto/livros/:book`, então trocar por `SizedBox.shrink()` ou rota equivalente sem placeholder)
- Test: `app/test/features/today/today_screen_test.dart`, `devotional_screen_test.dart`

**Interfaces:**
- Consumes: `currentDayProvider` (em `core/current_day.dart`, vira à meia-noite e ao voltar do segundo plano), `todayDevotionalProvider`, `verseOfDayProvider`, `StreakCard`, `activeEnrollmentsProvider`, `planDaysDoneProvider`, `nextDayToRead`, `readerSettingsProvider.lastPosition`, `pendingVerseProvider`, `readerReturnProvider`, `progressServiceProvider`, `markDevotionalRead`/`watchDevotionalRead`.
- `TodayScreen`, de cima para baixo:
  - saudação pela hora local: 5–11 "Bom dia", 12–17 "Boa tarde", senão "Boa noite";
  - `StreakCard` (toque → `/eu/progresso`);
  - cartão do versículo do dia (texto, referência e sigla da tradução); o toque abre o leitor no versículo, com volta para `/hoje`;
  - cartão do devocional (título e "Ler"; se já foi lido hoje, "✓ Lido hoje"; se o dia não tem texto, "O devocional de hoje chega na próxima atualização.");
  - cartão do plano atual (a inscrição ativa mais recente: nome, "Dia X de N" e o botão "Ler o dia X"), ou, sem plano, "Escolha um plano de leitura" → `/planos`;
  - cartão "Continuar leitura: João 3" → `/biblia`.
- `DevotionalScreen`: data por extenso ("1 de dezembro"), título, bloco do versículo-chave (texto e referência; o toque abre o leitor, com volta), reflexão, "Aplicação", "Oração" e o botão grande "Concluí o devocional" ↔ "✓ Devocional lido". Concluir chama `markDevotionalRead(dayKey(now))` e `recordActivity(ActivityKind.devotional)`, e mostra uma conquista nova num SnackBar. Texto com a fonte e o tamanho do leitor (`readerSettingsProvider.fontSize`), em cima do fundo do tema.
- Chaves ARB: `goodMorning`, `goodAfternoon`, `goodEvening`, `verseOfDay`, `devotionalOfDay`, `readNow`, `readToday`, `devotionalComingSoon`, `currentPlan`, `planDayOf` ({day} de {total}), `readPlanDay` ({day}), `choosePlan`, `continueReading` ({ref}), `application`, `prayer`, `markDevotionalDone`, `devotionalDone`
- [ ] **Step 1: Testes que falham**
```dart
testWidgets('Hoje mostra saudação pela hora, versículo do dia e devocional', ...);
testWidgets('tocar no versículo do dia abre o leitor no versículo e a seta volta ao Hoje', ...);
testWidgets('dia sem devocional mostra o aviso', ...);
testWidgets('concluir devocional grava, conta o dia e o cartão vira "Lido hoje"', ...);
testWidgets('sem plano mostra "Escolha um plano"; com plano mostra "Dia X de N"', ...);
```
- [ ] **Step 2:** FALHA. **Step 3:** Implementar. **Step 4:** PASSA.
- [ ] **Step 5: Commit** `feat: aba Hoje e tela do devocional`

---

### Task 7: Aba Planos, detalhe e dia do plano

**Files:**
- Create: `app/lib/features/plans/plans_screen.dart`, `plan_detail_screen.dart`, `plan_day_screen.dart`, `plan_texts.dart`
- Modify: `app/lib/core/router.dart` (`/planos` → `PlansScreen`; `/planos/:plan`; `/planos/:plan/dia/:day`), `app_pt.arb`; remover `plans_placeholder.dart`
- Test: `app/test/features/plans/plans_screen_test.dart`

**Interfaces:**
- Consumes: `kBasicPlans`, `planDays`, `calendarDay`, `nextDayToRead`, `PlanService`, `startPlan`/`leavePlan`, `activeEnrollmentsProvider`, `planDaysDoneProvider`, `readChaptersProvider`, `readerReturnProvider`.
- `String planTitle(AppLocalizations, BasicPlanId)` e `String planDescription(...)` em `plan_texts.dart`.
- `PlansScreen`: os 4 planos, com nome, duração ("365 dias") e uma barra de progresso quando há inscrição ativa.
- `PlanDetailScreen`: sem inscrição, mostra a descrição e o botão "Começar hoje" (`startPlan(id, dayKey(now))`). Com inscrição, mostra "Dia X de N · Y% concluído", o botão "Ler o dia X" (próximo dia não concluído), a lista de todos os dias (✓ nos concluídos; o toque abre o dia) e o botão "Sair do plano" com confirmação ("Seu progresso de leitura nos capítulos continua salvo.").
- `PlanDayScreen`: a lista de passagens do dia (cada capítulo mostra ✓ se já foi lido; o toque abre o leitor, com volta para esta tela) e o botão grande "Concluí o dia X" ↔ "✓ Dia concluído". Concluir chama `PlanService.completeDay`, mostra uma conquista nova num SnackBar e, se o plano terminou, mostra "Plano concluído! 🎉".
- Sem cobrança por atraso: nenhuma mensagem de "atrasado". O "dia X" mostrado é sempre o próximo não concluído.
- Chaves ARB: `planBibleYear`, `planNewTestament90`, `planPsalmsProverbs31`, `planGospels30` e as descrições (`…Desc`), `planDays` (plural), `startToday`, `planProgress` ({day}, {total}, {percent}), `leavePlan`, `leavePlanConfirm`, `leavePlanKeeps`, `markPlanDayDone` ({day}), `planDayDone`, `planFinished`, `dayN` ({day})
- [ ] **Step 1: Testes que falham**
```dart
testWidgets('Planos lista os 4 planos com a duração', ...);
testWidgets('começar plano mostra "Dia 1 de 31" e as passagens do dia', ...);
testWidgets('concluir o dia marca os capítulos e avança para o dia 2', ...);
testWidgets('passagem abre o leitor e a seta volta ao dia do plano', ...);
testWidgets('sair do plano pede confirmação e mantém os capítulos lidos', ...);
```
- [ ] **Step 2:** FALHA. **Step 3:** Implementar. **Step 4:** PASSA.
- [ ] **Step 5: Commit** `feat: aba Planos com os 4 planos básicos`

---

### Task 8: Verificação final

- [x] **Step 1:** `flutter test --concurrency=1` (suíte inteira) e `flutter analyze`: tudo passa, sem avisos.
- [x] **Step 2:** `flutter build apk --debug` (a tarefa `validateContent` precisa aparecer e passar), copiar para `C:\appbiblia\apk-teste\Sarca-teste.apk` e rodar `gradlew --stop`.
- [ ] **Step 3: Commit + `git push`.** No celular (pelo dono): abrir a aba Hoje, ler o devocional e concluir, tocar no versículo do dia, começar "Salmos e Provérbios", concluir o dia 1, fechar e reabrir o app e conferir se tudo ficou.
