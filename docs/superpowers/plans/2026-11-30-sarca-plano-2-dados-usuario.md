# Sarça — Plano 2: Dados do usuário local-first — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fazer o progresso de cada pessoa ficar guardado no aparelho e sobreviver à troca de celular. Isso cobre destaques em 6 cores, anotações, favoritos, capítulo marcado como lido, % da Bíblia lida, sequência de dias com "dia de graça" e conquistas.

**Architecture:** Um segundo banco SQLite, `user.sqlite`, criado com drift e com tabelas geradas por build_runner, fica na pasta de suporte do app. Ele entra no Backup automático do Android, ao contrário do banco da Bíblia. Cada registro tem `id` UUID, `updated_at` e `deleted_at`, com exclusão lógica, pronto para a sincronização do Plano 5. As regras de sequência, dia de graça, % lida e conquistas são funções puras em `core/progress/`. Um `ProgressService` grava a atividade do dia e libera conquistas. A UI lê tudo por providers Riverpod.

**Tech Stack:** Flutter 3.44, drift + drift_dev/build_runner (codegen), uuid, flutter_riverpod, shared_preferences (só preferências).

**Spec:** `docs/superpowers/specs/2026-11-30-sarca-biblia-design.md`, seções 4 (anti-objetivos: nunca perder progresso), 8.2 ("Leitor": destaque em 6 cores, anotações e favoritos, marcar capítulo como lido; "Progresso"), 8.4 ("Backup em duas camadas", "Sincronização", "Sequência de dias tolerante"). Plano anterior: `docs/superpowers/plans/2026-11-30-sarca-plano-1-fundacao-leitor.md`.

## Global Constraints

- O banco do usuário (`user.sqlite`) fica em `getApplicationSupportDirectory()` e **não** é excluído do backup. As regras de backup excluem só `biblia.sqlite`, `biblia.sqlite.tmp` e `biblia.version`.
- Toda tabela do usuário tem `id TEXT` (UUID v4) como chave, `created_at`, `updated_at` e `deleted_at` (anulável), todos em milissegundos UTC, e `app TEXT NOT NULL DEFAULT 'biblia'`. Nada é apagado de verdade: excluir grava `deleted_at`.
- A referência de versículo é `(book, chapter, verse)` e independe da tradução, porque as duas usam a mesma numeração.
- **Um dia conta** para a sequência quando a pessoa conclui ≥ 1 capítulo (neste plano). O devocional e o dia de plano entram no Plano 3 pela mesma API. Só abrir o app não conta.
- O dia é a data **local** do aparelho no momento do evento, guardada como texto `AAAA-MM-DD`. Uma mudança de fuso nunca reescreve o histórico.
- Há 1 dia de graça automático por semana (semana de segunda a domingo). A sequência nunca é cobrada nem perdida por erro técnico: o histórico por dia permite recalcular.
- 6 cores de destaque: amarelo, verde, azul, rosa, laranja e lilás. O texto sobre o destaque precisa de contraste ≥ 4,5 nos 4 fundos do leitor.
- Nenhum som. Nenhum texto de interface fora do ARB. "Orar", nunca "rezar".
- Commits com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. `git push` ao fim do plano.

## Review Focus

1. **Meia-noite e fuso:** um capítulo concluído às 23:59 conta para aquele dia, e às 00:01 conta para o dia seguinte, sempre pela hora local daquele momento. → teste na Tarefa 3.
2. **Versículo combinado (18-19):** tocar no bloco marca o versículo 18 (o inicial), e o destaque pinta o bloco todo. → teste na Tarefa 4.
3. **Mesmo versículo marcado de novo:** trocar a cor ou remover deixa no máximo 1 destaque ativo por versículo. O removido fica com `deleted_at`. → teste na Tarefa 1.
4. **Nota vazia ou só com espaços** equivale a remover. Uma nota acima de 2000 caracteres é limitada. → teste na Tarefa 1.
5. **Sequência na virada de semana e de ano** (ex.: falha no domingo 31/12 e na segunda 01/01): cada semana tem a sua graça, e a graça nunca é usada duas vezes. → teste na Tarefa 2.

---

## Estrutura de arquivos

```
app/lib/
├─ core/progress/
│  ├─ day_key.dart          (DateTime → 'AAAA-MM-DD'; segunda-feira da semana)
│  ├─ streak.dart           (computeStreak: sequência atual, melhor, graça)
│  ├─ reading_progress.dart (% lida, livros/coleções completos)
│  └─ achievements.dart     (catálogo + quais estão liberadas)
├─ core/clock.dart          (clockProvider: agora local; substituível em testes)
├─ data/user/
│  ├─ user_database.dart (+ .g.dart)  tabelas drift
│  └─ user_data_repository.dart       destaques, notas, favoritos, capítulos, dias, conquistas
├─ features/progress/
│  ├─ progress_service.dart   (concluir/desmarcar capítulo → dia → conquistas)
│  ├─ progress_providers.dart (streams para a UI)
│  ├─ progress_screen.dart    (Meu progresso)
│  └─ marks_list_screen.dart  (Destaques / Anotações / Favoritos)
└─ features/reader/
   ├─ highlight_colors.dart
   ├─ verse_actions_sheet.dart (cores, anotar, favoritar, copiar)
   └─ note_editor.dart
```

---

### Task 1: Banco do usuário e repositório

**Files:**
- Create: `app/lib/data/user/user_database.dart`, `app/lib/data/user/user_data_repository.dart`, `app/lib/core/clock.dart`
- Modify: `app/pubspec.yaml` (`uuid`)
- Test: `app/test/data/user/user_data_repository_test.dart`

**Interfaces:**
- Produces:
  - Tabelas drift: `Highlights(id, book, chapter, verse, color int 0..5, createdAt, updatedAt, deletedAt?, app)`, `Notes(id, book, chapter, verse, body, …)`, `Favorites(id, book, chapter, verse, …)`, `ChapterReads(id, book, chapter, …)`, `ActivityDays(day TEXT PK 'AAAA-MM-DD', kinds TEXT csv, updatedAt)`, `Achievements(code TEXT PK, unlockedAt)`. Índices em `(book, chapter)`.
  - `class UserDatabase extends _$UserDatabase` com `schemaVersion 1`. Abertura: `UserDatabase.open(File)` (NativeDatabase.createInBackground) e `UserDatabase.forTesting(QueryExecutor)`.
  - `abstract class Clock { DateTime now(); }`, `final clockProvider`
  - `typedef VerseKey = ({int book, int chapter, int verse});`
  - `class VerseMarks { final Map<int,int> colors; final Set<int> notes; final Set<int> favorites; }` (marcas de um capítulo, chaveadas pelo versículo)
  - `class UserDataRepository`:
    - `Future<void> setHighlight(VerseKey v, int color)`, `Future<void> removeHighlight(VerseKey v)`
    - `Future<void> saveNote(VerseKey v, String body)` (corpo vazio ou só com espaços = remover; limite de 2000), `Future<String?> noteFor(VerseKey v)`
    - `Future<void> toggleFavorite(VerseKey v)`
    - `Stream<VerseMarks> watchChapterMarks(int book, int chapter)`
    - `Future<bool> setChapterRead(int book, int chapter, bool read)`: devolve true se mudou
    - `Stream<Set<int>> watchReadChapterIndexes()` (índices globais 0..1188), `Stream<Set<int>> watchReadChaptersOfBook(int book)`
    - `Future<void> addActivity(String day, String kind)`, `Stream<Set<String>> watchActiveDays()`
    - `Future<bool> unlockAchievement(String code)` (true só na 1ª vez), `Stream<Map<String, DateTime>> watchAchievements()`
    - `Stream<List<MarkEntry>> watchMarks(MarkKind kind)` com `enum MarkKind { highlight, note, favorite }` e `class MarkEntry { VerseKey ref; int? color; String? note; DateTime updatedAt; }`, ordenado do mais recente para o mais antigo
  - `final userDatabaseProvider` (FutureProvider: abre `user.sqlite` na pasta de suporte) e `final userDataRepositoryProvider`

- [ ] **Step 1:** `flutter pub add uuid` e conferir se `dart run build_runner build` gera `user_database.g.dart`.
- [ ] **Step 2: Testes que falham** (com `NativeDatabase.memory()` e Clock fixo)
```dart
test('1 destaque ativo por versículo; trocar cor e remover', () async {
  await repo.setHighlight(jo316, 0); await repo.setHighlight(jo316, 3);
  expect((await repo.watchChapterMarks(43, 3).first).colors, {16: 3});
  await repo.removeHighlight(jo316);
  expect((await repo.watchChapterMarks(43, 3).first).colors, isEmpty);
  expect(await db.select(db.highlights).get(), hasLength(2)); // nada apagado de verdade
  expect((await db.select(db.highlights).get()).where((h) => h.deletedAt == null), hasLength(1 - 1));
});
test('nota vazia remove; longa é limitada a 2000', ...);
test('favorito alterna', ...);
test('capítulo lido: marcar, remarcar não duplica, desmarcar', ...);   // setChapterRead devolve true/false
test('ids são UUID v4 e updated_at vem do Clock', ...);
test('dia de atividade acumula tipos sem duplicar', ...);              // addActivity('2026-12-01','chapter') 2x → kinds 'chapter'
test('conquista liberada uma vez só', ...);
test('watchMarks(note) traz a nota e ordena pelo mais recente', ...);
```
- [ ] **Step 3:** Run `flutter test test/data/user` → FAIL. **Step 4:** Implementar. **Step 5:** Run → PASS. **Step 6: Commit** `feat: banco do usuário (destaques, notas, favoritos, leituras, dias)`

---

### Task 2: Regras puras: dia, sequência com graça, % lida e conquistas

**Files:**
- Create: `app/lib/core/progress/day_key.dart`, `streak.dart`, `reading_progress.dart`, `achievements.dart`
- Test: `app/test/core/progress/streak_test.dart`, `reading_progress_test.dart`, `achievements_test.dart`

**Interfaces:**
- Produces:
  - `String dayKey(DateTime localTime)` → `'2026-12-01'`; `DateTime dayFromKey(String)` (meia-noite UTC daquela data); `DateTime weekStart(DateTime day)` (segunda-feira)
  - `class StreakInfo { final int current; final int best; final bool todayDone; final bool graceUsedThisWeek; }`
  - `StreakInfo computeStreak(Set<String> activeDays, String today)`, com estas regras:
    - Conta para trás a partir de hoje (se hoje tem atividade) ou de ontem (se não tem: a sequência continua "viva" até o fim do dia).
    - Um dia sem atividade é coberto se a semana dele ainda não usou a graça; ele **não** soma no número da sequência. Um dia sem atividade numa semana que já usou a graça encerra a sequência.
    - `best` é a maior sequência do histórico com as mesmas regras, e `best >= current`.
  - `double percentRead(Set<int> readChapterIndexes)` = `n / 1189`; `bool readAll(Set<int> idx, Iterable<int> books)`
  - `enum AchievementCode { firstChapter, streak7, streak30, gospels, psalms, newTestament, wholeBible }` (string = `name`)
  - `Set<AchievementCode> earnedAchievements({required Set<int> readChapterIndexes, required StreakInfo streak})`
- [ ] **Step 1: Testes que falham** (tabela de casos com `today = '2026-12-10'`, uma quinta-feira)
```dart
expect(computeStreak({}, today).current, 0);
expect(computeStreak({'2026-12-10'}, today), isA<StreakInfo>().having((s) => s.current, 'c', 1).having((s) => s.todayDone, 't', true));
expect(computeStreak({'2026-12-09'}, today).current, 1);                       // viva até o fim de hoje
expect(computeStreak({'2026-12-08','2026-12-10'}, today).current, 2);          // 09 coberto pela graça
expect(computeStreak({'2026-12-08','2026-12-10'}, today).graceUsedThisWeek, isTrue);
expect(computeStreak({'2026-12-07','2026-12-10'}, today).current, 1);          // 2 faltas na mesma semana: quebra
expect(computeStreak({'2026-12-05','2026-12-06','2026-12-08','2026-12-09','2026-12-10'}, today).current, 5); // falta na seg 07: graça da semana nova
// virada de ano: dom 2028-12-31 e seg 2029-01-01 sem atividade, semanas diferentes → as duas cobertas
expect(computeStreak({'2028-12-30','2029-01-02'}, '2029-01-02').current, 2);
expect(computeStreak({'2026-12-01','2026-12-02','2026-12-03','2026-12-10'}, today).best, 3);
expect(dayKey(DateTime(2026, 12, 1, 23, 59)), '2026-12-01');
expect(dayKey(DateTime(2026, 12, 2, 0, 1)), '2026-12-02');
expect(percentRead({0, 1}), closeTo(2 / 1189, 1e-9));
expect(earnedAchievements(readChapterIndexes: {0}, streak: zero), {AchievementCode.firstChapter});
expect(earnedAchievements(readChapterIndexes: {for (var i = 0; i < 1189; i++) i}, streak: zero), containsAll(AchievementCode.values.where((c) => c != AchievementCode.streak7 && c != AchievementCode.streak30)));
```
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar (funções puras, Dart puro). **Step 4:** Run → PASS. **Step 5: Commit** `feat: regras de sequência com dia de graça, % lida e conquistas`

---

### Task 3: Serviço de progresso

**Files:**
- Create: `app/lib/features/progress/progress_service.dart`, `progress_providers.dart`
- Test: `app/test/features/progress/progress_service_test.dart`

**Interfaces:**
- Consumes: `UserDataRepository`, `Clock`, as funções da Tarefa 2.
- Produces:
  - `class ProgressService { Future<Set<AchievementCode>> completeChapter(ChapterPos p); Future<void> uncompleteChapter(ChapterPos p); Future<Set<AchievementCode>> recordActivity(String kind); }`. `completeChapter` marca como lido, grava a atividade `'chapter'` no `dayKey(clock.now())`, recalcula e desbloqueia as conquistas, e devolve **as novas**. Desmarcar o capítulo não apaga o dia de atividade nem a conquista.
  - Providers: `progressServiceProvider`, `streakProvider` (StreamProvider<StreakInfo>, recalculado a cada mudança de dias e na virada do dia via Clock), `readChaptersProvider` (Set<int>), `percentReadProvider`, `achievementsProvider` (Map<String, DateTime>), `chapterMarksProvider.family((book, chapter))`, `readChaptersOfBookProvider.family(book)`
- [ ] **Step 1: Testes que falham**
```dart
test('concluir capítulo às 23:59 conta para aquele dia; às 00:01 para o seguinte', ...);
test('primeiro capítulo libera firstChapter uma vez só', ...);
test('desmarcar não apaga o dia nem a conquista', ...);
test('7 dias seguidos liberam streak7', ...);
```
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS. **Step 5: Commit** `feat: serviço de progresso (capítulo lido → dia → conquistas)`

---

### Task 4: Destaques, notas e favoritos no leitor

**Files:**
- Create: `app/lib/features/reader/highlight_colors.dart`, `verse_actions_sheet.dart`, `note_editor.dart`
- Modify: `verse_list.dart` (`VerseText` ganha `highlightColor`, `hasNote`, `isFavorite`, `onTap`), `reader_screen.dart`, `parallel_view.dart` (as marcas aparecem nas duas colunas), `app_pt.arb`
- Test: `app/test/features/reader/verse_actions_test.dart`, `highlight_colors_test.dart`

**Interfaces:**
- Produces:
  - `const kHighlightBase = [amarelo 0xFFFFD54F, verde 0xFF81C784, azul 0xFF64B5F6, rosa 0xFFF48FB1, laranja 0xFFFFB74D, lilás 0xFFB39DDB]`; `Color highlightFill(int color, ReaderBackground bg)` = base com alfa 0.45 nos fundos claros e 0.30 nos escuros, misturada ao fundo
  - `Future<void> showVerseActions(BuildContext, WidgetRef, {required Verse verse, required ChapterPos pos, required String translationShort})`: uma bottom sheet com 6 círculos de cor (Semantics com o nome da cor), "Remover destaque", "Anotar"/"Editar anotação", "Favoritar"/"Remover dos favoritos" e "Copiar" (texto + `— João 3:16 (BLIVRE)` na área de transferência)
  - `Future<void> showNoteEditor(...)`: campo multilinha com 2000 caracteres, "Salvar" e "Excluir"
  - Marca visual: fundo `highlightFill`; ícone de nota (✎) e estrela (★) depois do texto, com rótulo no TalkBack ("com anotação", "favorito")
  - Chaves ARB: `colorYellow…colorPurple`, `removeHighlight`, `addNote`, `editNote`, `deleteNote`, `save`, `favorite`, `unfavorite`, `copyVerse`, `copied`, `hasNoteSemantics`, `favoriteSemantics`
- [ ] **Step 1: Testes que falham**
```dart
test('contraste do texto sobre cada cor em cada fundo ≥ 4.5', () { for (b in ReaderBackground.values) for (c in 0..5) expect(contrast(readerPalette(b).text, highlightFill(c, b)), >= 4.5); });
testWidgets('tocar no versículo abre ações; escolher verde pinta o versículo', ...);
testWidgets('versículo combinado 18-19: marca o 18 e pinta o bloco', ...);
testWidgets('anotar mostra ✎ e reabrir edita; salvar vazio remove', ...);
testWidgets('favoritar mostra ★; copiar põe texto + referência na área de transferência', ...);
testWidgets('lado a lado mostra o destaque nas duas colunas', ...);
```
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS. **Step 5: Commit** `feat: destaques em 6 cores, anotações e favoritos no leitor`

---

### Task 5: Concluir capítulo e marcas no seletor

**Files:**
- Modify: `verse_list.dart` / `highlight_scroll_view.dart` (rodapé do capítulo), `reader_screen.dart`, `chapter_picker_screen.dart`, `book_picker_screen.dart` (`PickerGrid` ganha `done: Set<int>`), `app_pt.arb`
- Test: `app/test/features/reader/chapter_done_test.dart`

**Interfaces:**
- Produces:
  - Um rodapé no fim de cada capítulo com o botão grande "Concluí este capítulo" (vira "✓ Capítulo lido", e tocar de novo desmarca). Ele chama `ProgressService.completeChapter`/`uncompleteChapter`. Conquista nova → SnackBar "Conquista: {título}" (sem som).
  - No `ChapterPickerScreen`, os capítulos lidos aparecem com ✓ e fundo `secondaryContainer`, com rótulo no TalkBack ("lido"). No `BookPickerScreen`, o livro inteiro lido ganha ✓.
  - Modo culto: o rodapé não aparece (só leitura).
  - Chaves ARB: `markChapterDone`, `chapterDone`, `achievementUnlocked`, `readSemantics`
- [ ] **Step 1: Testes que falham**
```dart
testWidgets('concluir capítulo muda o botão, grava e mostra conquista', ...);
testWidgets('capítulo lido aparece com ✓ no seletor', ...);
testWidgets('modo culto não mostra o rodapé', ...);
```
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS. **Step 5: Commit** `feat: concluir capítulo e marcas de lido no seletor`

---

### Task 6: Meu progresso e listas

**Files:**
- Create: `app/lib/features/progress/progress_screen.dart`, `marks_list_screen.dart`
- Modify: `me_screen.dart` (cartão do topo: 🔥 sequência e % lida, que abre `/eu/progresso`; itens Destaques, Anotações e Favoritos), `router.dart`, `app_pt.arb`
- Test: `app/test/features/progress/progress_screen_test.dart`, `marks_list_test.dart`

**Interfaces:**
- Produces:
  - Rotas `/eu/progresso` e `/eu/marcas/:kind` (`destaques` | `anotacoes` | `favoritos`)
  - `ProgressScreen`: sequência atual e melhor, aviso "Dia de graça usado esta semana", barra de % lida (1 casa decimal, ex.: "12,3% da Bíblia"), número de capítulos, e uma grade de conquistas (as bloqueadas em cinza, com a descrição de como conseguir)
  - `MarksListScreen(kind)`: uma lista com a referência, o trecho do texto na tradução atual (ou a nota) e a cor. Tocar abre o leitor no versículo destacado (reusa o `pendingVerseProvider`). Lista vazia → mensagem amigável.
  - Chaves ARB: `myProgress`, `streakDays` (plural), `bestStreak`, `graceUsed`, `percentRead`, `chaptersRead` (plural), `achievementsTitle`, títulos e descrições de cada conquista, `highlightsTitle`, `notesTitle`, `favoritesTitle`, `emptyMarks`
- [ ] **Step 1: Testes que falham**
```dart
testWidgets('cartão do Eu mostra sequência e % lida', ...);
testWidgets('progresso lista conquistas liberadas e bloqueadas', ...);
testWidgets('lista de destaques abre o versículo no leitor', ...);
testWidgets('lista vazia mostra mensagem', ...);
```
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS. **Step 5: Commit** `feat: tela Meu progresso e listas de destaques, notas e favoritos`

---

### Task 7: Backup do Android e verificação final

**Files:**
- Modify: `app/test/final_review_test.dart` (ou um novo `android_backup_test.dart`)
- Test: `app/test/data/user/backup_rules_test.dart`

- [ ] **Step 1: Teste:** as regras de backup não excluem `user.sqlite` nem `shared_prefs`, e o arquivo do banco do usuário fica em `getApplicationSupportDirectory()` (domínio `file`).
- [ ] **Step 2:** Rodar `flutter test` (suíte inteira), `flutter analyze`, gerar o APK de teste e copiá-lo para `C:\appbiblia\apk-teste\Sarca-teste.apk`.
- [ ] **Step 3: Commit + `git push`.** No celular (pelo dono): destacar, anotar, concluir capítulo, fechar e reabrir o app e conferir se ficou tudo.
