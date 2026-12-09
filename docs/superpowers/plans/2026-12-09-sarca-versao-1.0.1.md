# Sarça 1.0.1 — Plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Objetivo:** primeira atualização depois do lançamento: boas-vindas na primeira abertura, modo culto à vista, letras pequenas maiores e "Continuar leitura" certo depois de ler pelo plano.

**Arquitetura:** a tela de boas-vindas é uma rota de topo `/boas-vindas` (fora das abas), com 3 passos num `PageView`. O roteador manda para ela só na primeira abertura, guiado por uma preferência `welcome.done`. Quem atualiza da 1.0.0 não vê as boas-vindas. Os textos novos vão no `app_pt.arb` e são gerados com `flutter gen-l10n`. Os arquivos gerados estão no git.

**Tecnologias:** Flutter 3.44.6, Riverpod, go_router (StatefulShellRoute), shared_preferences, testes de widget (`flutter test`, rodam no GitHub no ramo `versao-1.0.1`).

**Spec:** docs/superpowers/specs/2026-11-30-sarca-biblia-design.md (público 40+, letra grande, sem login obrigatório). Escopo combinado com o dono em 06/12 e 09/12/2026 (memória sarca-proximas-atualizacoes).

## Restrições gerais

- Ramo `versao-1.0.1`, que já tem a retirada do FOREGROUND_SERVICE (commit "fix(android): tira o serviço em primeiro plano…").
- Versão `1.0.1+3` no pubspec. O Android já usou o 2; o iPhone usa o número da rodada do GitHub.
- Tudo nas boas-vindas pode ser pulado. Nada é obrigatório e o login continua opcional.
- No iPhone, o botão Apple vem antes do Google (regra da App Store, já seguida em `consent_screen.dart`).
- Botões com altura mínima de 56 e áreas de toque de pelo menos 48.
- Textos sem jargão, tratando o usuário por "você". Nada de "rezar" (o verificador de conteúdo barra).
- Testes de tela pesados rodam no GitHub (o notebook tem 5,7 GB de RAM). Localmente, só `flutter analyze` e testes leves com `--concurrency=1`.

## Pontos de atenção na revisão

1. **Quem atualiza da 1.0.0 não pode cair nas boas-vindas.** Se já existe qualquer preferência gravada (`reader.lastBook`, `notif.asked` etc.), considerar a pessoa já recebida (teste na Tarefa 1).
2. **Fechar o app no meio das boas-vindas.** Na próxima abertura, as boas-vindas aparecem de novo do começo. Só "Começar", "Pular" ou o fim do passo 3 marcam como vistas (teste na Tarefa 1).
3. **Negar a permissão de aviso no passo 2.** Segue para o passo 3 sem travar. O aviso fica ligado nas preferências, como já acontece no `NotificationInviteCard` (teste na Tarefa 2).
4. **Login sem internet ou cancelado no passo 3.** Mostra o aviso que já existe (`authOffline`/`authFailed`) e continua nas boas-vindas. Depois do login, volta para `/hoje`, não para `/eu/conta` (teste na Tarefa 2).
5. **Letra no tamanho máximo.** A prévia do passo 1 e os subtítulos maiores não podem estourar a tela: o passo rola (teste na Tarefa 3).

---

### Task 1 (Tarefa 1): Boas-vindas, a base (rota, preferência e passo 1, tamanho da letra)

**Arquivos:**
- Criar: `app/lib/features/welcome/welcome_state.dart` (preferência e provider)
- Criar: `app/lib/features/welcome/welcome_screen.dart` (tela com 3 passos; aqui só o passo 1, com os passos 2 e 3 vazios)
- Modificar: `app/lib/core/router.dart` (rota `/boas-vindas` e `redirect` de topo)
- Modificar: `app/test/helpers/app_harness.dart` (`testOverrides` grava `welcome.done: true` por padrão, sem atrapalhar os testes antigos)
- Modificar: `app/integration_test/store_shots_test.dart` (mesma preferência)
- Modificar: `app/lib/l10n/app_pt.arb` + gerados
- Teste: `app/test/features/welcome/welcome_test.dart`

**Interfaces:**
- Produz: `const kWelcomeDoneKey = 'welcome.done';`
- Produz: `final welcomeDoneProvider = NotifierProvider<WelcomeDoneNotifier, bool>(...)`. O `build()` devolve `true` se `kWelcomeDoneKey` for true **ou** se as prefs já tiverem qualquer outra chave (quem atualiza da 1.0.0). O `void finish()` grava true.
- Produz: `class WelcomeScreen extends ConsumerStatefulWidget` com `PageController` e `int step` de 0 a 2, os botões "Pular" (topo, vai direto ao fim) e "Continuar" (embaixo, 56 de altura), e indicador de 3 pontos.
- Consome: `readerSettingsProvider.notifier.increase()/decrease()/setFontSize`, `kMinFontSize/kMaxFontSize` de `reader_settings.dart`.

- [ ] **Passo 1: Escrever os testes que falham** em `welcome_test.dart`:
  - `instalação nova abre nas boas-vindas`: prefs `{}` montadas **sem** o padrão do harness (passar `prefs: {}` com uma opção `welcomeDone: false` nova em `testOverrides`/`pumpUserApp`). Espera achar `l.welcomeTitle` e não achar a barra de abas.
  - `quem atualiza da 1.0.0 não vê as boas-vindas`: prefs `{'reader.lastBook': 40, 'reader.lastChapter': 2}` e `welcomeDone: false`. Espera a aba Hoje.
  - `Pular leva à aba Hoje e não volta mais`: tocar `l.welcomeSkip`, esperar Hoje e conferir `prefs.getBool('welcome.done') == true`.
  - `A+ no passo 1 aumenta a letra`: tocar no botão `l.fontIncrease` e conferir que `readerSettingsProvider.fontSize` subiu 2.
  - `fechar no meio mostra de novo`: tocar "Continuar" uma vez, remontar o app com as mesmas prefs e esperar `l.welcomeTitle`.
- [ ] **Passo 2: Rodar e ver falhar:** `flutter test test/features/welcome/welcome_test.dart` (no GitHub, com push). Esperado: FALHA (rota inexistente).
- [ ] **Passo 3: Implementar.** No router, um `redirect` de topo: `if (!ref.read(welcomeDoneProvider) && state.matchedLocation != '/boas-vindas') return '/boas-vindas';`, valendo só para a primeira navegação (guardar um `bool` no closure). Assim um link de aviso que abre `/hoje/devocional` depois das boas-vindas não fica preso. Passo 1: título `welcomeTitle` "Bem-vindo ao Sarça", texto `welcomeFontText` "Escolha o tamanho da letra que fica bom para você.", prévia do Salmo 23:1 em `fontSize` atual, botões A− e A+ (64x64), "Continuar".
- [ ] **Passo 4: Rodar os testes e ver passar**, mais a suíte inteira no GitHub (o padrão `welcome.done: true` no harness mantém os testes antigos verdes).
- [ ] **Passo 5: Commit** `feat(boas-vindas): primeira abertura com tamanho da letra`.

### Task 2 (Tarefa 2): Boas-vindas, passos 2 (versículo do dia) e 3 (entrar)

**Arquivos:**
- Modificar: `app/lib/features/welcome/welcome_screen.dart`
- Modificar: `app/lib/features/account/consent_screen.dart` (parâmetro `returnTo`)
- Modificar: `app/lib/core/router.dart` (`/boas-vindas/entrar` → `ConsentScreen(returnTo: '/hoje')`)
- Modificar: `app_pt.arb` + gerados
- Teste: `app/test/features/welcome/welcome_test.dart`

**Interfaces:**
- Consome: `notificationSettingsProvider.notifier.answerInvite({required bool accepted})`, `notifierProvider.requestPermission()` (mesma ordem do `NotificationInviteCard`, em `notification_settings_screen.dart:160`).
- Produz: `ConsentScreen({super.key, this.returnTo = '/eu/conta'})`. Depois do login ou de "Agora não", vai para `returnTo`. O e-mail continua em `/eu/conta/email`.
- Ao sair do passo 3 por qualquer caminho, chama `welcomeDoneProvider.notifier.finish()` antes do `context.go`.

- [ ] **Passo 1: Escrever os testes que falham:**
  - `passo 2: Quero receber liga o versículo do dia`: tocar `l.welcomeVerseYes`, conferir `notificationSettingsProvider.verseOn == true` e `FakeNotifier.permissionRequests == 1`, e que o passo 3 aparece.
  - `passo 2: permissão negada segue em frente`: `FakeNotifier(granted: false, grantOnRequest: false)`. Espera o passo 3 aparecer.
  - `passo 2: Agora não deixa desligado`: tocar `l.welcomeVerseNo` e conferir `verseOn == false` e `asked == true`.
  - `passo 3: entrar com Google volta para Hoje`: `FakeAuth` com usuário. Tocar `l.welcomeSignIn` e depois a chave `consent-google`. Espera a aba Hoje e `welcome.done == true`.
  - `passo 3: sem internet mostra aviso e fica`: `FakeAuth` lançando `AuthOffline`. Espera `l.authOffline` e continuar na tela de entrar.
  - `passo 3: Começar sem conta vai para Hoje`.
- [ ] **Passo 2: Rodar e ver falhar** (GitHub).
- [ ] **Passo 3: Implementar.** Textos: passo 2 `welcomeVerseTitle` "Um versículo por dia", `welcomeVerseText` "Receba um versículo de manhã, com aviso silencioso. Você muda o horário quando quiser.", botões `welcomeVerseYes` "Quero receber" e `welcomeVerseNo` "Agora não". Passo 3 `welcomeAccountTitle` "Guarde seu progresso", `welcomeAccountText` "Entre com sua conta para não perder nada se trocar de celular. É opcional: o app funciona inteiro sem conta.", botões `welcomeSignIn` "Entrar" e `welcomeStart` "Começar sem conta".
- [ ] **Passo 4: Rodar e ver passar** (arquivo + `test/features/account` no GitHub).
- [ ] **Passo 5: Commit** `feat(boas-vindas): versículo do dia e entrar com a conta`.

### Task 3 (Tarefa 3): Modo culto à vista e letras pequenas maiores

**Arquivos:**
- Modificar: `app/lib/features/reader/reader_screen.dart` (botão de ícone `Icons.church` com dica `l.worshipMode` antes do menu; sai o item `_MenuAction.worship` do menu)
- Modificar: `app/lib/features/today/today_screen.dart` (no cartão "Continuar leitura", um segundo botão "Modo culto" que leva a `/culto`)
- Modificar: `app/lib/core/theme/sarca_theme.dart` (`_textTheme`: tamanhos mínimos)
- Teste: `app/test/core/theme/sarca_theme_test.dart`, `app/test/features/worship/` e `app/test/features/reader/`

**Interfaces:**
- Em `_textTheme`, depois do `apply`: `bodyMedium` 16, `bodySmall` 15, `labelMedium` 14, `labelSmall` 13, `titleSmall` 16. Os outros tamanhos não mudam.

- [ ] **Passo 1: Escrever os testes que falham:**
  - `letras pequenas têm tamanho mínimo`: `sarcaLightTheme()` com `textTheme.bodySmall!.fontSize == 15`, `labelSmall == 13`, `bodyMedium == 16`. O mesmo para `sarcaDarkTheme()`.
  - `ícone do modo culto no leitor abre o culto`: tocar `find.byTooltip(l.worshipMode)` na aba Bíblia e esperar `WorshipModeScreen`.
  - `Hoje tem atalho do modo culto`: tocar o botão e esperar `WorshipModeScreen`.
  - `passo 1 com letra máxima rola sem estourar`: prefs com `reader.fontSize` no máximo e `welcomeDone: false`. Sem exceção de overflow (`t.takeException() == null`) e "Continuar" alcançável com `ensureVisible`.
- [ ] **Passo 2: Rodar e ver falhar** (GitHub).
- [ ] **Passo 3: Implementar.** Corrigir os testes antigos que procuravam "Modo culto" dentro do menu (procurar `worshipMode` em `test/`).
- [ ] **Passo 4: Rodar a suíte inteira no GitHub.** Letra maior pode empurrar textos em testes que tocam no fim de listas: usar `ensureVisible`, como já ensinado no ledger.
- [ ] **Passo 5: Commit** `feat: modo culto à vista e letras pequenas maiores`.

### Task 4 (Tarefa 4): "Continuar leitura" certo depois de ler pelo plano

Defeito visto pelo dono no iPhone: depois de ler Mateus 2 pelo plano, o cartão da aba Hoje mostra Mateus 1. O `plan_day_screen._openChapter` já grava a posição, então a causa ainda não foi achada. Seguir superpowers:systematic-debugging.

**Arquivos:**
- Teste: `app/test/features/reader/continue_reading_test.dart`
- Provável correção: `app/lib/features/reader/reader_screen.dart`. Suspeitos: o `PageController` criado antes, com a página antiga, que no `onPageChanged` regrava a posição velha, e o `jumpToPage` que não roda enquanto a aba Bíblia está fora da tela (`hasClients`).

- [ ] **Passo 1: Escrever o teste que reproduz:** abrir a aba Bíblia em Mateus 1 (prefs `reader.lastBook: 40, reader.lastChapter: 1`), ir para Planos, inscrever no plano "Evangelhos em 30 dias" (ou outro com Mateus 2 num dia), abrir o dia, tocar "Ler" em Mateus 2, voltar com a seta e ir para Hoje. Esperar `l.continueReading('Mateus 2')`. Variante: ler Mateus 2, deslizar para Mateus 3 e voltar. Esperar Mateus 3.
- [ ] **Passo 2: Rodar e confirmar que falha pelo motivo do relato.** Se o teste passar, tentar a ordem do vídeo: Bíblia já aberta antes, plano concluído com "Concluir dia". Anotar no ledger o que reproduziu.
- [ ] **Passo 3: Corrigir a causa** (não o sintoma). Por exemplo, ao voltar a mostrar a aba, alinhar o `PageController` com `lastPosition` antes de aceitar `onPageChanged`.
- [ ] **Passo 4: Rodar** `test/features/reader` e `test/features/plans` no GitHub.
- [ ] **Passo 5: Commit** `fix(leitor): continuar leitura mostra o capítulo lido pelo plano`.

### Task 5 (Tarefa 5): Versão, revisão e pacotes de teste

- [ ] **Passo 1:** `app/pubspec.yaml` → `version: 1.0.1+3`. Novidades da loja em `docs/loja/novidades-1.0.1.md` (até 500 letras, sem emoji para a Apple): "Boas-vindas para começar do seu jeito, modo culto mais fácil de achar, letras maiores e correções."
- [ ] **Passo 2:** revisor novo no ramo inteiro (superpowers:requesting-code-review) e corrigir o que for importante.
- [ ] **Passo 3:** etiqueta `apk-1.0.1` (APK de teste para o dono) e `apple-1.0.1-t1` (TestFlight). O dono testa as boas-vindas: precisa desinstalar e instalar de novo, ou limpar os dados do app.
- [ ] **Passo 4:** com o OK do dono, juntar em main, etiqueta `loja-1.0.1` (.aab), enviar à Play (confirmar que a declaração de serviço em primeiro plano sumiu) e à Apple (versão 1.0.1 com o build novo e as novidades). Envios só com o OK do dono.
