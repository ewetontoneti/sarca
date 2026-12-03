# Sarça — Plano 5: Conta e nuvem — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Quem quiser entra com o Google ou com um código enviado ao e-mail, aceita numa tela própria o que vai para a nuvem e passa a ter destaques, notas, favoritos, progresso e planos guardados no Supabase e iguais em todos os seus aparelhos. Pode excluir a conta pelo app ou pelo site, e o site do Sarça (início, privacidade, termos e exclusão de conta) fica no ar.

**Architecture:** O app continua local-first: o banco do aparelho (drift) é a fonte de verdade e funciona sem conta. A nuvem é uma tabela genérica `user_records` no Supabase, um registro por linha local, identificado por `(user_id, app, kind, key)`, em que `key` é a **chave natural** da linha (ex.: `"43:3:16"` para um destaque). Assim, o mesmo versículo marcado em dois aparelhos é um registro só. Quem escreve por último vence (`updated_at` do cliente). O servidor carimba `server_at` em cada gravação, e é por esse carimbo que cada aparelho busca o que mudou. O Google entra por `google_sign_in` 7 → `signInWithIdToken` do Supabase; o e-mail entra por código de 6 dígitos (`signInWithOtp` → `verifyOTP`), enviado pelo SMTP da Hostinger a partir de contato@tonetisistemas.com.br. Para a exclusão de conta, uma Edge Function apaga o usuário, e os registros saem em cascata. O site é estático (nginx) no Easypanel.

**Tech Stack:** Flutter 3.44, drift, riverpod, go_router (já existentes); novos: `supabase_flutter` 2.18.x, `google_sign_in` 7.2.x. Supabase (Postgres + RLS + Edge Function em Deno). Site em HTML + CSS puro servido por nginx no Easypanel.

**Spec:** `docs/superpowers/specs/2026-11-30-sarca-biblia-design.md`, seções 8.4 (conta sem atrito em duas camadas, LGPD, projeto único para a família, sincronização) e 11 (esquema livre, desde que tenha RLS por usuário). Roteiro: `docs/superpowers/plans/2026-11-30-sarca-roteiro-de-planos.md`, linha 5.

## O que o dono precisa fazer/decidir antes da execução

1. **Endereço do site (decidido 2026-12-02).** Domínio gratuito do próprio Easypanel (ex.: `sarca-site.<id>.easypanel.host`), no VPS que o dono já paga. O domínio próprio pode vir depois.
2. **Google Cloud e Supabase.** É preciso criar dois "clientes OAuth" (Web e Android) no Google Cloud e ligar o Google no Supabase. Claude faz isso pelo Chrome do dono, com a permissão dele, ou passa o passo a passo. Isso acontece na Tarefa 5.
3. **Senha do e-mail contato@ no Supabase (Tarefa 6).** O dono digita ele mesmo a senha do e-mail da Hostinger na tela do Supabase (Authentication → SMTP). Claude nunca vê nem guarda essa senha.
4. **Custo zero (decisão do dono: "não quero gastar nada").** Supabase no plano grátis (projeto que já existe), site no VPS do Easypanel que já é pago, e-mail da Hostinger que já é pago. Nada novo é contratado.
5. **Guardar a chave do app.** A Tarefa 1 cria a chave de assinatura do Sarça. O dono guarda uma cópia do arquivo e da senha fora do notebook, num lugar seguro (Google Drive pessoal ou gerenciador de senhas). Perder a chave impede atualizar o app.

## Global Constraints

- **Formas de entrar (decisão do dono 2026-12-02):** código por e-mail, Google e Apple (atualizado 2026-12-03: o dono já tem conta de desenvolvedor da Apple). O botão da Apple aparece só no iPhone; a parte nativa do iPhone (pasta `ios/`, permissão "Sign in with Apple") vai junto com a montagem do iPhone no Plano 8.
- **O app funciona inteiro sem conta.** Nada pede login para ler, marcar ou fazer planos. Usuários anônimos **não** são criados no Supabase.
- **O diário de oração nunca sobe.** A sincronização trabalha com uma **lista fechada** de tipos (`kSyncedKinds`). Uma tabela nova só sobe se for incluída de propósito; o diário (Plano 6) nunca entra nessa lista.
- **Consentimento explícito (LGPD).** Antes do Google, uma tela diz o que sobe (progresso, destaques, notas, favoritos e planos) e o que não sobe (diário de oração). Os botões são "Concordo e entrar com o Google" e "Concordo e entrar com e-mail", com link para a política de privacidade. A versão do consentimento (`kConsentVersion = 1`) e a data ficam gravadas no aparelho e na nuvem.
- **Projeto Supabase único da família:** `egmbpohdcrnkoeqinjrk` (sa-east-1). Todo registro leva `app = 'biblia'`.
- **RLS em tudo:** cada pessoa só lê e grava os próprios registros (`user_id = auth.uid()`). A chave publicável fica no app; a chave de serviço nunca sai da Edge Function.
- **Conflito:** vence o `updated_at` maior, comparado no servidor e no aparelho. No empate, nada é regravado, para não criar eco entre aparelhos.
- **Quando sincroniza:** ao abrir o app, ao ir para o segundo plano e 3 s depois da última mudança local. Sem internet, guarda e tenta de novo na próxima vez. Erros nunca aparecem como tela de erro: só um "Não foi possível sincronizar agora" discreto em Eu → Conta.
- **Sair da conta não apaga nada do aparelho.** Excluir a conta apaga tudo da nuvem, e o aparelho fica com a cópia dele.
- Controladora dos dados: **Toneti Sistemas & Soluções Digitais**, CNPJ 30.035.475/0001-84, contato **contato@tonetisistemas.com.br**.
- Vocabulário: "orar", "Senhor"; nunca "rezar". Nenhum texto de interface fora do ARB. Os arquivos gerados do l10n estão no git e são atualizados junto com o `app_pt.arb`.
- Botões com pelo menos 56 dp e rótulos para o TalkBack.
- Nos testes, nada de rede: `testOverrides` ganha `FakeAuth` e `FakeCloud`.
- **Esta máquina não roda flutter test, analyze nem build** (falta RAM). Os testes rodam no GitHub (`.github/workflows/testes.yml`), e o APK é montado por `.github/workflows/apk.yml` com uma etiqueta `apk-*`. O APK de teste só é gerado na Tarefa 9, depois da revisão final.
- Commits com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. `git push` ao fim de cada tarefa, no branch `plano-5`.

## Review Focus

1. **O mesmo versículo marcado em dois aparelhos antes de sincronizar** (amarelo no celular A, verde no B): depois de sincronizar, os dois mostram a cor mais recente, sem erro de duplicidade no banco local (índice único `highlights_verse_unique`). → teste na Tarefa 4.
2. **Dia de atividade nos dois aparelhos** (A leu capítulo, B leu o devocional, no mesmo dia): o dia fica com os dois tipos, sem um apagar o outro, e a sequência não cai. → teste na Tarefa 4.
3. **Sem internet ou queda no meio do envio:** nada se perde, o cursor de envio só avança depois de o servidor confirmar, e a próxima sincronização manda tudo de novo. → teste na Tarefa 4.
4. **Excluir a conta e entrar de novo com o mesmo Google:** a nuvem começa vazia e recebe a cópia do aparelho. Sair e entrar com **outra** conta Google junta os dados do aparelho à conta nova (comportamento escolhido; o texto da tela de consentimento diz isso). → testes nas Tarefas 4 e 5.
5. **Relógio do celular errado** (adiantado em dias): a busca de mudanças usa o carimbo do servidor, então nada deixa de chegar. O registro com hora adiantada só "vence" até alguém editá-lo de novo. Aceito e anotado. → teste na Tarefa 4 (puxar usa `server_at`, não `updated_at`).

---

## Estrutura de arquivos

```
app/
├─ android/key.properties (fora do git)       caminho e senhas da chave
├─ android/app/build.gradle.kts               assina debug e release com a chave do Sarça
├─ lib/core/cloud_config.dart                 URL do Supabase e chave publicável
├─ lib/features/account/
│  ├─ auth_port.dart                          AuthPort, SupabaseGoogleAuth, CloudUser
│  ├─ cloud_port.dart                         CloudPort (push, pull, deleteAccount), SupabaseCloud
│  ├─ sync_codec.dart                         linha local ↔ CloudRecord; kSyncedKinds
│  ├─ sync_engine.dart                        pull → aplica → push; cursores
│  ├─ sync_scheduler.dart                     abrir, segundo plano, 3 s após mudança
│  ├─ consent.dart                            kConsentVersion, gravação local
│  ├─ consent_screen.dart                     tela de consentimento
│  ├─ email_sign_in_screen.dart               entrar com código por e-mail
│  ├─ account_screen.dart                     Eu → Conta (entrar, sair, sincronizar, excluir)
│  └─ protect_progress_card.dart              convite "Proteja seu progresso" na aba Hoje
supabase/
├─ templates/codigo-email.html                 e-mail do código, em português
├─ migrations/20261202000000_user_records.sql
├─ tests/user_records_rls.sql                 roda pelo MCP, dentro de transação desfeita
└─ functions/delete-account/index.ts
site/
├─ index.html, privacidade.html, termos.html, excluir-conta.html, estilo.css, img/
└─ Dockerfile                                 nginx:alpine servindo /site
.github/workflows/apk.yml                     usa a chave (segredos do GitHub)
```

---

### Task 1: Chave de assinatura fixa do Sarça

O Google confere a "impressão digital" (SHA-1) do app para deixar entrar. Hoje cada APK montado no GitHub sai com uma chave de teste diferente. A Tarefa 5 precisa de uma chave fixa, e o Plano 8 também vai usá-la como chave de envio da Play.

**Files:**
- Modify: `app/android/app/build.gradle.kts`, `.github/workflows/apk.yml`, `.gitignore`
- Create: `app/android/key.properties` (local, ignorado), `docs/chave-do-app.md` (como guardar e recuperar, **sem senhas**)

- [ ] **Step 1:** Gerar a chave com o keytool local (`C:\Program Files\Eclipse Adoptium\jdk-17...\bin\keytool`):
  - comando: `keytool -genkeypair -v -keystore sarca-upload.jks -alias sarca -keyalg RSA -keysize 4096 -validity 36500 -dname "CN=Toneti Sistemas, O=Toneti Sistemas, C=BR"`;
  - senha forte gerada aleatoriamente;
  - arquivo em `C:\appbiblia\chave\` (pasta no `.gitignore`).
- [ ] **Step 2:** Guardar no GitHub com `gh secret set`:
  - `SARCA_KEYSTORE_B64` (o arquivo em base64);
  - `SARCA_KEYSTORE_PASSWORD`, `SARCA_KEY_ALIAS` = `sarca`, `SARCA_KEY_PASSWORD`.
- [ ] **Step 3:** No `build.gradle.kts`:
  - ler `key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`) se ele existir;
  - criar `signingConfigs.create("sarca")` e usá-lo em **debug e release**;
  - sem o arquivo, cair na chave de debug padrão, para quem só roda os testes.
- [ ] **Step 4:** No `apk.yml`, antes de montar: decodificar o segredo para `app/android/sarca-upload.jks` e escrever `key.properties`. Depois da montagem, imprimir o SHA-1 com `keytool -list -v -keystore … | grep SHA1`.
- [ ] **Step 5:** `docs/chave-do-app.md` explica, em português simples:
  - onde está a cópia;
  - que o dono guarda arquivo e senha fora do notebook;
  - o SHA-1, que é público e vai ser usado no Google Cloud.

  Mostrar ao dono e pedir que guarde a cópia.
- [ ] **Step 6:** Commit `build: chave de assinatura fixa do Sarça` + push. Disparar `apk-plano-5-chave`. **Esperado:** o APK monta e o log mostra o mesmo SHA-1 do Step 1.

---

### Task 2: Nuvem no Supabase — tabela, RLS e envio com "vence o mais recente"

**Files:**
- Create: `supabase/migrations/20261202000000_user_records.sql`, `supabase/tests/user_records_rls.sql`

**Interfaces:**
- Produces (SQL):
  - Tabela `public.user_records`:
    - colunas: `user_id uuid not null default auth.uid() references auth.users on delete cascade`, `app text not null`, `kind text not null`, `key text not null`, `data jsonb not null`, `updated_at bigint not null` (ms, relógio do aparelho), `deleted_at bigint`, `server_at timestamptz not null default clock_timestamp()`;
    - chave primária `(user_id, app, kind, key)`;
    - índice `(user_id, app, server_at)`;
    - `check (kind in ('highlight','note','favorite','chapter_read','activity_day','achievement','devotional_read','plan_enrollment','plan_day','consent'))`: o diário não está na lista, de propósito.
  - RLS ligado, com políticas `select/insert/update/delete` todas `using/with check (user_id = (select auth.uid()))`. Sem acesso para `anon`.
  - `public.push_records(records jsonb) returns integer`:
    - `security invoker`, `set search_path = ''`;
    - insere cada item `{app, kind, key, data, updated_at, deleted_at}`;
    - `on conflict (user_id, app, kind, key) do update ... where excluded.updated_at > user_records.updated_at`, sempre com `server_at = clock_timestamp()`;
    - devolve quantos gravou.
  - `public.pull_records(p_app text, p_since timestamptz) returns setof user_records`: linhas do próprio usuário com `server_at > p_since`, ordenadas por `server_at`, até 1000.

- [ ] **Step 1: Teste do banco (falha).** `supabase/tests/user_records_rls.sql` roda numa transação com `rollback`. Ele cria dois usuários de teste em `auth.users` e, com `set local role authenticated` e `set local request.jwt.claims = '{"sub":"<id>"}'`, confere:
  - A grava um destaque → B não o vê no `select` nem no `pull_records`;
  - B tenta `update`/`delete` no de A → 0 linhas;
  - `push_records` com `updated_at` menor não troca; com maior, troca; com igual, não mexe no `server_at`;
  - `kind = 'prayer'` é recusado pelo `check`;
  - `anon` não lê nada;
  - apagar o usuário de `auth.users` apaga os registros dele.

  Cada conferência faz `raise exception` se falhar.
- [ ] **Step 2:** Rodar pelo MCP (`execute_sql`) no projeto `egmbpohdcrnkoeqinjrk`. **Esperado:** erro, porque a tabela não existe.
- [ ] **Step 3:** Aplicar a migração com `apply_migration` (nome `user_records`).
- [ ] **Step 4:** Rodar o teste de novo: passa sem exceção. Rodar `get_advisors` (security): sem alertas sobre `user_records` e as funções.
- [ ] **Step 5:** Commit `feat: nuvem do Sarça no Supabase (registros com RLS)` + push.

---

### Task 3: Excluir a conta (Edge Function)

**Files:**
- Create: `supabase/functions/delete-account/index.ts`

**Interfaces:**
- Produces: `POST /functions/v1/delete-account`, com `Authorization: Bearer <jwt do usuário>`. Responde `200 {"deleted": true}`, ou `401` sem token válido.
  - Valida o token com `supabase.auth.getUser(jwt)`.
  - Apaga com o cliente de serviço: `auth.admin.deleteUser(user.id)`. Os registros saem pela cascata da Tarefa 2.
  - `verify_jwt: true`.

- [ ] **Step 1:** Escrever a função (Deno, `npm:@supabase/supabase-js@2`, chave de serviço de `SUPABASE_SERVICE_ROLE_KEY`).
- [ ] **Step 2:** Publicar com `deploy_edge_function`.
- [ ] **Step 3: Conferir.**
  - Sem token, `curl -X POST …/functions/v1/delete-account` responde 401.
  - Com usuário de teste: criar com `execute_sql` (em `auth.users`) um usuário e 1 registro, gerar um token para ele, chamar e conferir que o usuário e o registro sumiram.
  - Se gerar o token pelo SQL não for prático, deixar essa conferência para o teste manual da Tarefa 9 e anotar isso.
- [ ] **Step 4:** Commit `feat: excluir conta apaga tudo da nuvem` + push.

---

### Task 4: Motor de sincronização (sem rede, testado com nuvem falsa)

**Files:**
- Create: `app/lib/features/account/cloud_port.dart`, `sync_codec.dart`, `sync_engine.dart`, `app/test/helpers/fake_cloud.dart`
- Modify: `app/lib/data/user/user_data_repository.dart` (só se faltar alguma leitura/gravação crua por tabela; as regras de negócio existentes não mudam)
- Test: `app/test/features/account/sync_codec_test.dart`, `app/test/features/account/sync_engine_test.dart`

**Interfaces:**
- Produces:
  - `class CloudRecord { String kind; String key; Map<String, Object?> data; int updatedAt; int? deletedAt; DateTime? serverAt; }`.
  - `abstract class CloudPort { Future<void> push(List<CloudRecord> records); Future<List<CloudRecord>> pull(DateTime since); Future<void> deleteAccount(); }`, mais `SupabaseCloud` (RPC `push_records` em lotes de 200, `pull_records` em páginas até vir vazio; app `'biblia'`) e `FakeCloud` (que imita as regras da Tarefa 2: vence o maior `updated_at`, e o empate não regrava).
  - `const kSyncedKinds = {'highlight','note','favorite','chapter_read','activity_day','achievement','devotional_read','plan_enrollment','plan_day','consent'}`.
  - Chaves naturais em `sync_codec.dart`:

    | kind | key |
    |---|---|
    | `highlight` / `note` / `favorite` | `"$book:$chapter:$verse"` |
    | `chapter_read` | `"$book:$chapter"` |
    | `activity_day` | `day` |
    | `achievement` | `code` |
    | `devotional_read` | `dayKey` |
    | `plan_enrollment` | `id` |
    | `plan_day` | `"$enrollmentId:$day"` |
    | `consent` | `"v$version"` |

  - `data` leva as colunas restantes. O `id` local também vai em `data`, para manter o mesmo id entre aparelhos.
  - `class SyncEngine { SyncEngine(UserDatabase db, CloudPort cloud, SharedPreferences prefs, Clock clock); Future<SyncResult> run(); }`. Ordem: **pull → aplica → push**.
    - Cursores em prefs: `sync.pulledUntil` (ISO do `server_at`) e `sync.pushedUntil` (ms do `updated_at` local).
    - Aplicar um registro: procurar a linha local pela chave natural.
      - Se não existe, inserir com o `id` de `data`.
      - Se existe e o remoto tem `updated_at` maior, substituir (adota o `id` remoto).
      - Se o remoto for menor ou igual, ignorar.
    - **`activity_day` funde:** `kinds` = união, `updated_at` = máximo. Se a união mudou algo local, a linha é marcada para subir.
    - Enviar: linhas com `updatedAt > pushedUntil` (inclusive as apagadas logicamente). `pushedUntil` só avança depois do `push` terminar sem erro.
    - `achievement` usa `unlockedAt` como `updated_at`.
  - `typedef SyncResult = ({int pulled, int pushed})`.

- [ ] **Step 1: Testes que falham**
```dart
test('codec: cada tipo vai e volta igual; a chave do destaque é "43:3:16"', ...);
test('kSyncedKinds não tem diário/oração e o codec recusa tipo fora da lista', ...);
test('primeira sincronização sobe tudo o que há no aparelho', ...);
test('mesmo versículo em dois aparelhos: fica a cor mais recente, sem erro de índice único', ...);   // Review Focus 1
test('empate de updated_at não regrava nem volta a subir', ...);
test('dia de atividade em dois aparelhos: kinds = união e a sequência não cai', ...);             // Review Focus 2
test('apagar um destaque no A some no B (deleted_at viaja)', ...);
test('push falha no meio: pushedUntil não avança e a próxima rodada reenvia', ...);              // Review Focus 3
test('pull usa server_at: registro com updated_at "no passado" ainda chega', ...);                // Review Focus 5
test('nuvem vazia depois de excluir a conta recebe a cópia do aparelho ao entrar de novo', ...);   // Review Focus 4
test('plano e dias do plano chegam ao outro aparelho com o mesmo id de inscrição', ...);
```
  Os testes de "dois aparelhos" usam dois `UserDatabase.forTesting(NativeDatabase.memory())` ligados a um mesmo `FakeCloud`.
- [ ] **Step 2:** Push → CI. **Esperado:** FALHA.
- [ ] **Step 3:** Implementar. A aplicação de cada página do pull roda numa transação do drift.
- [ ] **Step 4:** Push → CI: PASSA; `flutter analyze` limpo.
- [ ] **Step 5:** Commit `feat: motor de sincronização com vence-o-mais-recente` + push.

---

### Task 5: Entrar com o Google, consentimento e Eu → Conta

**Files:**
- Create: `app/lib/core/cloud_config.dart`, `app/lib/features/account/auth_port.dart`, `consent.dart`, `consent_screen.dart`, `account_screen.dart`, `sync_scheduler.dart`, `app/test/helpers/fake_auth.dart`
- Modify: `app/pubspec.yaml` (`supabase_flutter`, `google_sign_in`), `app/lib/main.dart` (`Supabase.initialize`), `app/lib/app.dart` (agenda a sincronização), `app/lib/core/router.dart` (`/eu/conta`, `/eu/conta/consentimento`), `app/lib/features/shell/me_screen.dart` (item "Conta"), `app/test/helpers/app_harness.dart`, `app/lib/l10n/app_pt.arb` (+ gerados)
- Test: `app/test/features/account/account_flow_test.dart`

**Interfaces:**
- Consumes: `SyncEngine`, `CloudPort` (Tarefa 4).
- Produces:
  - `cloud_config.dart`:
    - `const kSupabaseUrl = 'https://egmbpohdcrnkoeqinjrk.supabase.co'`;
    - `const kSupabasePublishableKey = '<pegar com get_publishable_keys>'`;
    - `const kGoogleWebClientId = '<da Tarefa 5, Step 1>'`.
  - `typedef CloudUser = ({String id, String email, String? name})`.
  - `abstract class AuthPort { Stream<CloudUser?> get changes; CloudUser? get current; Future<CloudUser?> signInWithGoogle(); Future<void> signOut(); }`:
    - `SupabaseGoogleAuth` faz `GoogleSignIn.instance.initialize(serverClientId: kGoogleWebClientId)` → `authenticate()` → `idToken` → `Supabase.instance.client.auth.signInWithIdToken(provider: OAuthProvider.google, idToken: …)`;
    - se a pessoa cancelar, devolve `null`.
  - `authProvider`, `cloudProvider`, `syncEngineProvider` e `syncStatusProvider` (`idle | syncing | ok(DateTime) | error`).
  - `consent.dart`:
    - `const kConsentVersion = 1`;
    - `Future<void> recordConsent(prefs, db, clock)`, que grava `consent.version`/`consent.at` em prefs e uma linha `consent` para subir;
    - `bool hasConsent(prefs)`.
  - `SyncScheduler`:
    - roda o `SyncEngine` ao abrir (com usuário), no `AppLifecycleState.paused` e 3 s depois da última escrita (escuta `db.tableUpdates()`, com espera de 3 s);
    - nunca roda duas vezes ao mesmo tempo;
    - sem usuário, não faz nada.

- [ ] **Step 1: Configuração externa (com o dono)**
  - **Google Cloud** (projeto do dono):
    - tela de consentimento OAuth "Sarça";
    - cliente **Web** (vira `kGoogleWebClientId`);
    - cliente **Android** com pacote `app.sarca.biblia` e o SHA-1 da Tarefa 1.
  - **Supabase** → Authentication → Providers → Google: ligar, colar o ID e o segredo do cliente Web e marcar "Skip nonce check" só se o `google_sign_in` 7 exigir.
  - Feito pelo Chrome com a permissão do dono, ou pelo dono com o passo a passo.
- [ ] **Step 2: Testes que falham**
```dart
testWidgets('Eu → Conta sem login mostra "Entrar com o Google" e o que sobe/não sobe', ...);
testWidgets('consentimento: "Concordo e entrar com o Google" grava a versão e entra; voltar não entra', ...);
testWidgets('cancelar a escolha da conta Google volta para Conta sem erro', ...);
testWidgets('logado: mostra o e-mail, "Sincronizado agora" e o botão Sair', ...);
testWidgets('Sair mantém destaques e notas no aparelho', ...);
testWidgets('Excluir conta: confirmação → deleteAccount → sai e avisa que o aparelho mantém a cópia', ...); // Review Focus 4
testWidgets('sem internet: Conta mostra "Não foi possível sincronizar agora", sem tela de erro', ...);
test('SyncScheduler: 5 mudanças em 1 s viram uma sincronização 3 s depois', ...);
```
- [ ] **Step 3:** Push → CI: FALHA.
- [ ] **Step 4: Implementar.**
  - **Textos da tela de consentimento** (ARB):
    - título "Proteja seu progresso";
    - "Vão para a nuvem do Sarça: seus destaques, notas, favoritos, capítulos lidos, planos e a sequência de dias.";
    - "Seu diário de oração nunca sai deste aparelho.";
    - "Se você entrar com outra conta, o que está neste aparelho também vai para ela.";
    - link "Política de privacidade" (site da Tarefa 8);
    - botões "Concordo e entrar com o Google", "Concordo e entrar com e-mail" (leva à Tarefa 6; até ela existir, o botão não aparece) e "Agora não".
  - **Eu → Conta:** e-mail, estado da sincronização, "Sincronizar agora", "Sair" e "Excluir conta" (diálogo: "Isso apaga seus dados da nuvem do Sarça. O que está neste aparelho continua aqui.").
- [ ] **Step 5:** Push → CI: PASSA; `flutter analyze` limpo.
- [ ] **Step 6:** Commit `feat: entrar com o Google, consentimento e conta` + push.

---

### Task 6: Entrar com código por e-mail e com a Apple

**Files:**
- Create: `app/lib/features/account/email_sign_in_screen.dart`, `supabase/templates/codigo-email.html`
- Modify: `app/lib/features/account/auth_port.dart`, `consent_screen.dart`, `app/lib/core/router.dart` (`/eu/conta/email`), `app/test/helpers/fake_auth.dart`, `app/lib/l10n/app_pt.arb` (+ gerados)
- Test: `app/test/features/account/email_sign_in_test.dart`

**Interfaces:**
- Consumes: `AuthPort`, `recordConsent`, `SyncScheduler` (Tarefa 5).
- Produces:
  - em `AuthPort`: `Future<void> sendEmailCode(String email)` e `Future<CloudUser?> verifyEmailCode(String email, String code)`; código errado ou vencido devolve `null`; sem internet lança `AuthOffline`.
  - `SupabaseGoogleAuth` passa a se chamar `SupabaseAuth`: `signInWithOtp(email: …, shouldCreateUser: true)` e `verifyOTP(type: OtpType.email, email: …, token: …)`.
  - em `AuthPort`: `Future<CloudUser?> signInWithApple()` — pacote `sign_in_with_apple`; gera um `nonce` aleatório, manda o SHA-256 dele à Apple e o original ao Supabase: `signInWithIdToken(provider: OAuthProvider.apple, idToken: credential.identityToken, nonce: rawNonce)`; cancelar devolve `null`. A Apple só manda o nome na 1ª vez: se vier, gravar com `updateUser(data: {'name': …})`.
  - Botão "Concordo e entrar com a Apple" **só no iPhone** (`defaultTargetPlatform == TargetPlatform.iOS`), no consentimento, acima do Google (regra 4.8 da App Store: quem oferece Google precisa oferecer Apple).
  - Tela em 2 passos: e-mail → "Enviar código"; depois campo de 6 dígitos (teclado numérico, preenchimento automático `oneTimeCode`) → "Entrar". "Reenviar código" só depois de 60 s. "Usar outro e-mail" volta ao 1º passo.

- [ ] **Step 1: Configuração externa (com o dono)**
  - Supabase → Authentication → **SMTP**: servidor `smtp.hostinger.com`, porta 465, usuário e remetente `contato@tonetisistemas.com.br`, nome "Sarça". **O dono digita a senha.**
  - Supabase → Authentication → **Email Templates → Magic Link**: modelo em português de `supabase/templates/codigo-email.html`, com o código `{{ .Token }}` em destaque (sem link), assunto "Seu código do Sarça: {{ .Token }}".
  - Supabase → Authentication → Providers → Email: ligado, "Confirm email" ligado, código de 6 dígitos, validade de 10 min.
  - Limite de envio do Supabase com SMTP próprio: 30 e-mails/hora (suficiente no começo; aumentar depois, se precisar).
  - **Apple (parte do iPhone, fica para a etapa do iPhone no Plano 8):** o projeto ainda não tem a pasta `ios/`. Lá: criar `ios/`, ligar "Sign in with Apple" no App ID do Sarça (conta Apple do dono) e no `Runner.entitlements`, e no Supabase → Providers → Apple colocar o bundle id em "Client IDs". Neste plano fica só o código em Dart, testado com `FakeAuth`.
- [ ] **Step 2: Testes que falham**
```dart
testWidgets('Android não mostra o botão da Apple; iPhone mostra acima do Google', ...);
testWidgets('Apple: entrar grava o consentimento e volta para Conta; cancelar não entra', ...);
testWidgets('consentimento: "Concordo e entrar com e-mail" grava a versão e abre a tela do e-mail', ...);
testWidgets('e-mail inválido não envia e mostra "Confira o e-mail"', ...);
testWidgets('código certo entra e volta para Conta já sincronizando', ...);
testWidgets('código errado mostra "Código errado ou vencido" e deixa tentar de novo', ...);
testWidgets('"Reenviar código" só aparece depois de 60 s', ...);
testWidgets('sem internet ao enviar: "Sem internet agora", sem tela de erro', ...);
```
- [ ] **Step 3:** Push → CI: FALHA. **Step 4:** Implementar. **Step 5:** Push → CI: PASSA; `flutter analyze` limpo.
- [ ] **Step 6: Conferir de verdade** (depois do APK, na Tarefa 9): o e-mail chega de contato@ e não cai no spam do Gmail. Se cair, ajustar SPF/DKIM do domínio na Hostinger (o painel da Hostinger mostra os registros).
- [ ] **Step 7:** Commit `feat: entrar com código por e-mail e com a Apple` + push.

---

### Task 7: Convite "Proteja seu progresso" na aba Hoje

**Files:**
- Create: `app/lib/features/account/protect_progress_card.dart`
- Modify: `app/lib/features/today/today_screen.dart`, `app/lib/app.dart` (conta as sessões), `app/lib/l10n/app_pt.arb` (+ gerados)
- Test: `app/test/features/account/protect_progress_test.dart`

**Interfaces:**
- Produces:
  - `sessionCountProvider`: `app.sessions` em prefs. Soma 1 ao abrir o app e ao voltar do segundo plano depois de 30 min ou mais.
  - `bool shouldInviteToProtect({required int sessions, required int streak, required DateTime? dismissedAt, required int dismissCount, required bool signedIn, required DateTime now})`. Devolve verdadeiro quando:
    - a pessoa não está logada;
    - e (`sessions >= 3` ou `streak >= 7`);
    - e `dismissCount < 2`;
    - e (`dismissedAt == null` ou já passaram 14 dias desde ele).
  - O cartão fica logo depois do convite de notificações. Botões "Proteger" (abre o consentimento) e "Agora não" (grava `protect.dismissedAt` e soma `protect.dismissCount`).

- [ ] **Step 1: Testes que falham**
```dart
test('shouldInviteToProtect: 2 sessões não; 3 sessões sim; sequência 7 sim; logado nunca', ...);
test('Agora não: some por 14 dias; depois do 2º Agora não, nunca mais', ...);
testWidgets('3ª abertura mostra o cartão na aba Hoje; Proteger abre o consentimento', ...);
```
- [ ] **Step 2:** Push → CI: FALHA. **Step 3:** Implementar. **Step 4:** Push → CI: PASSA.
- [ ] **Step 5:** Commit `feat: convite para proteger o progresso` + push.

---

### Task 8: Site do Sarça (início, privacidade, termos, excluir conta)

**Files:**
- Create: `site/index.html`, `site/privacidade.html`, `site/termos.html`, `site/excluir-conta.html`, `site/estilo.css`, `site/img/` (ícone e 2 telas do app), `site/Dockerfile`
- Modify: `app/lib/features/about/credits_screen.dart` e `account_screen.dart` (links para a privacidade e os termos com `url_launcher`), `app/lib/core/cloud_config.dart` (`kSiteUrl`)

**Interfaces:**
- Produces: `const kSiteUrl = 'https://<domínio gratuito do Easypanel>'`, com as páginas `/privacidade.html`, `/termos.html` e `/excluir-conta.html`.

- [ ] **Step 1: Escrever as páginas.**
  - Identidade do app: Vinho, Brasa, Chama e Cinza clara; títulos em Bricolage e texto em Atkinson, servidos do próprio site.
  - **Início:** o que é o Sarça, "sem nenhuma propaganda", botão da Play (link a preencher no Plano 8).
  - **Privacidade (LGPD):**
    - controladora e contato;
    - o que fica só no aparelho (tudo, inclusive o diário de oração);
    - o que vai para a nuvem só para quem entra com uma conta (Google ou e-mail; lista da Tarefa 5) e para quê;
    - o e-mail de quem entra por código: usado só para mandar o código e identificar a conta;
    - onde fica (Supabase, região São Paulo);
    - base legal: consentimento, inclusive para o dado sensível de convicção religiosa;
    - direitos do titular e como exercê-los;
    - exclusão;
    - sem anúncios e sem venda de dados;
    - Backup automático do Android.
  - **Termos:** uso pessoal, traduções com as licenças e as atribuições (as mesmas de Créditos), sem garantia, foro de Buritama/SP.
  - **Excluir conta:**
    - pelo app: Eu → Conta → Excluir conta;
    - sem o app: e-mail para contato@ com o assunto "Excluir minha conta do Sarça" e o e-mail usado para entrar, atendido em até 15 dias;
    - o que é apagado.

  Isso atende à exigência da Play de um link de exclusão na web.
- [ ] **Step 2:** `site/Dockerfile`: `FROM nginx:alpine` + `COPY . /usr/share/nginx/html`.
- [ ] **Step 3: Publicar no Easypanel** (projeto do dono). Serviço `sarca-site` do tipo App, a partir do repositório GitHub `ewetontoneti/sarca`, pasta `site/`, branch `main` depois do merge. Até lá, branch `plano-5`. Domínio = o gratuito do Easypanel, com HTTPS (o Easypanel emite o certificado). Feito pelo Chrome com a permissão do dono ou pelo dono com o passo a passo.
- [ ] **Step 4: Conferir.** `curl -sI <endereço>/privacidade.html` responde 200 com HTTPS válido, e as 4 páginas abrem no celular.
- [ ] **Step 5:** Teste de widget: `'Créditos e Conta têm o link da política de privacidade'` (o lançador falso recebe `kSiteUrl/privacidade.html`). Push → CI passa.
- [ ] **Step 6:** Commit `feat: site do Sarça (privacidade, termos, exclusão)` + push.

---

### Task 9: Verificação final, APK e roteiro do dono

- [ ] **Step 1:** CI verde no `plano-5`: suíte inteira, `flutter analyze` limpo e `get_advisors` sem alertas de segurança.
- [ ] **Step 2:** Revisão final do Plano 5 por um revisor novo, com foco em RLS, consentimento, o diário fora da nuvem e perda de dados. Corrigir os importantes e rodar o CI de novo.
- [ ] **Step 3:** Merge `plano-5` → `main`, etiqueta `apk-plano-5`, baixar para `C:\appbiblia\apk-teste\Sarca-teste.apk`.
- [ ] **Step 4: Roteiro para o dono no celular**
  1. Marcar 2 versículos, ler 1 capítulo, depois Eu → Conta → Entrar com o Google (ler a tela de consentimento).
  1b. Num 2º teste (ou depois de Sair), entrar com o código por e-mail: o código chega de contato@tonetisistemas.com.br em até 1 minuto.
  2. Desinstalar, instalar de novo e entrar com o mesmo Google: os destaques e o capítulo lido voltam.
  3. Se tiver um 2º celular, entrar nele e ver os mesmos destaques. Marcar um versículo lá e ver aparecer no 1º, depois de abrir o app.
  4. Modo avião: marcar um versículo; tirar do modo avião, abrir o app e ver sincronizar.
  5. Abrir o site no celular (privacidade e excluir conta).
  6. Por último: Eu → Conta → Excluir conta.
- Para o Plano 8: depois de ligar a "Assinatura de apps pelo Google Play", adicionar ao cliente Android do Google Cloud o SHA-1 da chave da Play (senão o login falha só na versão baixada da loja).
