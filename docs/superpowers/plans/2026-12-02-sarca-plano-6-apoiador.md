# Sarça — Plano 6: Apoiador — Plano de implementação

> **Para agentes:** SUB-SKILL OBRIGATÓRIA: usar superpowers:executing-plans (execução direta, como nos Planos 2, 3, 4 e 7) para implementar tarefa por tarefa. Os passos usam caixas (`- [ ]`) para acompanhar.

**Objetivo:** ligar a assinatura "Apoiador" (Google Play via RevenueCat) e abrir, só para quem apoia, os 6 extras: Spurgeon, Estudo do versículo, Planos por tema, Diário de oração, imagens e temas do widget premium, temas de cor do app e selo.

**Arquitetura:** toda a loja fica atrás de uma porta (`BillingPort`) com duas versões: a real (RevenueCat) e uma "sem loja" (quando falta a chave). O estado do Apoiador vira um provider (`supporterProvider`) com cópia guardada no aparelho para funcionar sem internet. Cada extra passa por um único portão (`ensureSupporter`) que abre a tela do Apoiador quando a pessoa ainda não apoia. O conteúdo dos extras já está no app (Plano 7); este plano cria as telas.

**Tecnologia:** Flutter, Riverpod 3, go_router, drift (banco do usuário v3 → v4), shared_preferences, `purchases_flutter` (RevenueCat), flutter_local_notifications, home_widget + Kotlin.

**Spec:** `docs/superpowers/specs/2026-11-30-sarca-biblia-design.md` (seções 4, 8.2, 8.4 e 8.5) e o roteiro `docs/superpowers/plans/2026-11-30-sarca-roteiro-de-planos.md` (linha do plano 6).

## Restrições globais

- Preços: mensal **R$ 4,99** (US$ 0,99), anual **R$ 24,90** (US$ 4,99), vitalício **R$ 49,90** (US$ 9,99). O app mostra o preço que a loja devolve (`priceString`), nunca um valor fixo no código.
- **Teste grátis de 7 dias** só no mensal e no anual; o vitalício não tem teste. O teste é configurado na Play Console (oferta do plano básico), não no código.
- **Sem paywall na abertura.** A oferta aparece quando a pessoa toca num extra e, em outros pontos, **no máximo 1 vez por semana**.
- **Nada do grátis vira pago.** Nenhuma tela que hoje é grátis passa pelo portão.
- **Ao cancelar:** os extras fecham; **nenhum dado é apagado**; o diário de oração fica só para leitura e volta a ser editável ao assinar de novo; nada do grátis muda.
- **Compra sempre restaura:** botão "Restaurar compra" na tela do Apoiador e em Eu → Assinatura.
- **Diário de oração nunca vai para a nuvem** (LGPD): tabela marcada como só-local. Texto de notificação nunca mostra o conteúdo de um pedido.
- Identificador do direito no RevenueCat: `apoiador`. Pacotes: `$rc_monthly`, `$rc_annual`, `$rc_lifetime` (oferta "default").
- Chave da RevenueCat vem de `--dart-define=REVENUECAT_ANDROID_KEY=...`; sem chave, o app usa a versão "sem loja" (nunca trava).
- Pacote Android: `app.sarca.biblia`. Link de assinaturas da Play: `https://play.google.com/store/account/subscriptions?package=app.sarca.biblia`.
- Linguagem: "orar" (nunca "rezar"); Deus por "tu"/"Senhor"; o usuário pode ser "você". Botões com altura mínima de 56. Nenhum som.
- Textos de tela no `lib/l10n/app_pt.arb`; os arquivos gerados `app_localizations*.dart` estão no git e são editados à mão junto com o `.arb`.
- Testes rodam no GitHub (branch `plano-6`; cada push roda `.github/workflows/testes.yml`; acompanhar com `gh run watch <id> --exit-status`). O notebook não tem memória para testes de tela.

## Foco da revisão

1. **Apoiador sem internet:** quem pagou e abre o app offline continua com os extras (cópia local válida até a data de vencimento; vitalício para sempre). Teste na Tarefa 1.
2. **Desistir da compra** (voltar na janela da Play) não mostra erro nem muda nada. Teste na Tarefa 2.
3. **Loja indisponível** (sem chave, sem Google Play, sem internet): a tela do Apoiador mostra aviso amigável, "Restaurar" ainda tenta, nada trava. Teste na Tarefa 2.
4. **Assinatura vence com pedidos no diário:** lista visível, sem editar, nada apagado; volta a editar ao assinar. Teste na Tarefa 7.
5. **Assinatura vence com tema/modelo premium escolhido:** app, widget e imagem voltam ao padrão grátis; a escolha volta sozinha ao assinar de novo. Teste na Tarefa 8.

---

### Tarefa 1: Núcleo da assinatura (porta da loja, estado e cópia offline)

**Arquivos:**
- Criar: `app/lib/features/supporter/supporter.dart` (modelo), `app/lib/features/supporter/billing_port.dart` (porta + versão "sem loja"), `app/lib/features/supporter/revenuecat_billing.dart`, `app/lib/features/supporter/supporter_providers.dart`
- Modificar: `app/pubspec.yaml` (adicionar `purchases_flutter`, versão estável mais recente), `app/lib/main.dart` (configurar a loja ao abrir), `app/test/helpers/app_harness.dart` (parâmetro `billing`)
- Criar teste: `app/test/features/supporter/supporter_state_test.dart`, ajudante `app/test/helpers/fake_billing.dart`

**Interfaces:**
- Produz:
  - `enum SupporterPlan { monthly, annual, lifetime }`
  - `class Supporter { final bool active; final bool inTrial; final bool willRenew; final bool lifetime; final DateTime? expiresAt; final Uri? manageUrl; static const none = ...; Map<String,Object?> toJson(); factory Supporter.fromJson(...) }`
  - `class SupporterOffer { final SupporterPlan plan; final String price; final bool hasTrial; }`
  - `enum PurchaseOutcome { success, cancelled, pending, failed, unavailable }`
  - `abstract class BillingPort { Future<Supporter> status(); Stream<Supporter> get changes; Future<List<SupporterOffer>> offers(); Future<PurchaseOutcome> buy(SupporterPlan plan); Future<Supporter> restore(); }`
  - `class NoStoreBilling implements BillingPort` (status = `Supporter.none`, offers = `[]`, buy = `unavailable`, restore = `Supporter.none`)
  - `final billingProvider = Provider<BillingPort>` (RevenueCat se a chave existe, senão `NoStoreBilling`; em modo debug com `--dart-define=SUPPORTER_DEBUG=true`, uma `DebugSupporterBilling` que diz "anual ativo" — ignorada em release por `kReleaseMode`)
  - `final supporterProvider = NotifierProvider<SupporterNotifier, Supporter>`; `SupporterNotifier.refresh()`, `.restore()`, `.buy(SupporterPlan) → Future<PurchaseOutcome>`
  - `bool isSupporter(Supporter s, DateTime now)` — ativo e (vitalício ou `expiresAt` nulo ou depois de `now`)
  - Teste: `FakeBilling` com `Supporter current`, `List<SupporterOffer> offersList`, `PurchaseOutcome nextOutcome`, `int restoreCalls`, `bool throwOnStatus`.

- [ ] **Passo 1: escrever os testes que falham** em `supporter_state_test.dart`:
  - `começa sem Apoiador` → `ref.read(supporterProvider).active == false`.
  - `loja diz ativo → active true e guarda cópia` → depois de `refresh()`, prefs `supporter.cache` contém `"active":true`.
  - `sem internet usa a cópia até vencer` → prefs com cópia ativa e `expiresAt` = amanhã; `FakeBilling.throwOnStatus = true`; `isSupporter(state, hoje) == true`; com relógio depois do vencimento → `false`.
  - `vitalício offline nunca vence` → cópia `lifetime: true`, `expiresAt: null`; com loja falhando continua `true` daqui a 10 anos.
  - `NoStoreBilling não trava` → `buy(annual) == PurchaseOutcome.unavailable`, `offers()` vazio.
  - `compra bem-sucedida atualiza o estado` → `nextOutcome = success`, `FakeBilling.current` vira ativo; após `buy`, `state.active == true`.
- [ ] **Passo 2: subir no branch `plano-6` e ver falhar** no GitHub (`git push`, `gh run watch <id> --exit-status`): falha por arquivos inexistentes.
- [ ] **Passo 3: implementar.** `SupporterNotifier.build()` lê a cópia (`supporter.cache` no SharedPreferences, via `sharedPreferencesProvider`) e dispara `refresh()` sem esperar; escuta `billing.changes`. `refresh()` chama `status()`; em erro, mantém o estado da cópia. Toda mudança grava a cópia. `RevenueCatBilling`: `Purchases.configure(PurchasesConfiguration(key))`, direito `apoiador` em `customerInfo.entitlements.active`; `inTrial` = `periodType == PeriodType.trial`; `lifetime` = direito sem `expirationDate`; `manageUrl` = `customerInfo.managementURL`; `buy` procura o pacote `$rc_monthly/$rc_annual/$rc_lifetime` na oferta atual; erro `purchaseCancelledError` → `cancelled`, `paymentPendingError` → `pending`, falta de oferta/loja → `unavailable`, outros → `failed`. `hasTrial` = pacote com `introductoryPrice` ou opção grátis (conferir a API na documentação da versão instalada). `main.dart`: chave por `const String.fromEnvironment('REVENUECAT_ANDROID_KEY')`.
- [ ] **Passo 4: push e ver passar** no GitHub (todos os testes, `flutter analyze` limpo).
- [ ] **Passo 5: commit** `feat: núcleo da assinatura Apoiador (RevenueCat + cópia offline)`.

### Tarefa 2: Tela do Apoiador e portão dos extras

**Arquivos:**
- Criar: `app/lib/features/supporter/supporter_screen.dart`, `app/lib/features/supporter/supporter_gate.dart`, `app/lib/features/supporter/offer_throttle.dart`
- Modificar: `app/lib/core/router.dart` (rota `/apoiador`, fora das abas, com `?extra=`), `app/lib/features/today/today_screen.dart` (cartão semanal), `app/lib/l10n/app_pt.arb` + gerados
- Teste: `app/test/features/supporter/supporter_screen_test.dart`, `app/test/features/supporter/offer_throttle_test.dart`

**Interfaces:**
- Consome: `supporterProvider`, `billingProvider`, `SupporterOffer`, `PurchaseOutcome` (Tarefa 1).
- Produz:
  - `enum SupporterExtra { spurgeon, study, topicalPlans, prayerJournal, premiumImages, themes }` (nome usado no `?extra=`)
  - `Future<bool> ensureSupporter(BuildContext context, WidgetRef ref, SupporterExtra extra)` — `true` se já apoia; senão abre `/apoiador?extra=<name>` com `context.push` e devolve `true` só se voltou apoiando.
  - `class OfferThrottle { OfferThrottle(SharedPreferences prefs, Clock clock); bool canShowPassive(); Future<void> markShown(); }` — chave `offer.lastShownAt`; intervalo 7 dias.

- [ ] **Passo 1: testes que falham:**
  - `mostra os 6 extras, 3 preços e restaurar` → acha os 6 títulos dos extras, os 3 `priceString` do `FakeBilling`, o texto "7 dias grátis" junto do mensal e do anual (e não do vitalício), "Você ajuda a manter o app sem propaganda", botão "Restaurar compra" e o texto de cancelamento.
  - `anual vem destacado` → selo "Melhor preço" no cartão do anual e o anual já selecionado.
  - `extra tocado aparece primeiro` → com `?extra=spurgeon`, o título "Manhã e Noite com Spurgeon" aparece no topo da lista.
  - `desistir não mostra erro` → `nextOutcome = cancelled`; tocar "Assinar"; nenhum SnackBar/diálogo de erro; continua na tela.
  - `pagamento pendente avisa` → `pending` → SnackBar "Pagamento em processamento. Os extras abrem quando a loja confirmar."
  - `loja indisponível` → `offers` vazio → aviso "Não foi possível falar com a loja agora. Verifique a internet e tente de novo."; botão "Restaurar compra" continua habilitado e chama `restore`.
  - `compra concluída fecha a tela` → `success` → volta à tela anterior e SnackBar "Obrigado por apoiar o Sarça!".
  - `OfferThrottle`: `canShowPassive` true na 1ª vez; false 6 dias depois de `markShown`; true 7 dias depois.
  - `cartão semanal na Hoje` → aparece quando `canShowPassive` e não apoia; tocar "Agora não" grava `markShown` e esconde; nunca aparece para Apoiador.
- [ ] **Passo 2: push, ver falhar.**
- [ ] **Passo 3: implementar** a tela (cartões dos 3 planos com `RadioGroup`/seleção, botão "Assinar" de 56, rodapé "Cancele quando quiser na Play Store, em Assinaturas."), o portão e o cartão "Conheça o Apoiador" no fim da aba Hoje (texto curto, botões "Conhecer" e "Agora não"; conta como exibido ao aparecer). Sem paywall na abertura.
- [ ] **Passo 4: push, ver passar.**
- [ ] **Passo 5: commit** `feat: tela do Apoiador, portão dos extras e oferta semanal`.

### Tarefa 3: Eu → Assinatura, selo e aviso do 5º dia do teste

**Arquivos:**
- Criar: `app/lib/features/supporter/subscription_screen.dart`, `app/lib/features/supporter/trial_reminder.dart`
- Modificar: `app/lib/core/router.dart` (`/eu/assinatura`), `app/lib/features/shell/me_screen.dart` (item "Assinatura" e selo), `app/lib/features/notifications/notifier_port.dart` (canal `NotifChannel.supporter = 'supporter'`), `app_pt.arb` + gerados
- Teste: `app/test/features/supporter/subscription_screen_test.dart`, `app/test/features/supporter/trial_reminder_test.dart`

**Interfaces:**
- Consome: `supporterProvider`, `NotifierPort.schedule/cancel`.
- Produz: `const kTrialEndingNotifId = 9001`; `Future<void> syncTrialReminder(NotifierPort n, Supporter s, tz.TZDateTime now)`.

- [ ] **Passo 1: testes que falham:**
  - `sem Apoiador` → status "Você ainda não é Apoiador", botão "Conhecer o Apoiador" abre `/apoiador`, botão "Restaurar compra".
  - `anual ativo` → "Apoiador ativo · renova em 12/03/2027"; botão "Gerenciar ou cancelar" abre `manageUrl` (ou o link da Play das Restrições quando nulo), pelo `launcher` falso.
  - `vitalício` → "Apoiador vitalício · obrigado!" e sem botão de cancelar.
  - `em teste` → "Teste grátis · termina em 05/12/2026".
  - `selo` → na aba Eu, chip "Apoiador" visível só quando `isSupporter`.
  - `aviso do 5º dia`: `inTrial && willRenew`, vence em 7 dias → agenda id 9001 em `expiresAt − 2 dias`, título "Seu teste termina em 2 dias", corpo "Toque para ver ou cancelar sua assinatura.", rota `/eu/assinatura`, canal `supporter`.
  - `teste cancelado não avisa` → `willRenew == false` → `cancel(9001)` e nada agendado.
  - `aviso no passado não agenda` → vence em 1 dia → nada agendado.
- [ ] **Passo 2: push, ver falhar.**
- [ ] **Passo 3: implementar.** `syncTrialReminder` é chamado sempre que `supporterProvider` muda (um `ref.listen` no `app.dart`, ao lado do `DailySync`). Criar o canal `supporter` no `_initOnce` do notificador real.
- [ ] **Passo 4: push, ver passar.**
- [ ] **Passo 5: commit** `feat: tela de assinatura, selo e aviso do fim do teste`.

### Tarefa 4: Manhã e Noite com Spurgeon

**Arquivos:**
- Modificar: `app/lib/data/content/content_repository.dart` (`spurgeon`), `app/lib/features/today/today_screen.dart` (cartão), `app/lib/core/router.dart` (`/hoje/spurgeon`)
- Criar: `app/lib/features/spurgeon/spurgeon_screen.dart`
- Teste: `app/test/features/spurgeon/spurgeon_screen_test.dart`, `app/test/data/content/spurgeon_repository_test.dart`

**Interfaces:**
- Consome: `SpurgeonDay`, `SpurgeonReading`, `Footnote` (`lib/core/content/spurgeon_reading.dart`); `ensureSupporter(…, SupporterExtra.spurgeon)`; dia atual do app (mesmo provider que o devocional usa).
- Produz: `Future<SpurgeonDay?> ContentRepository.spurgeon(String dayKey)` (`dayKey` = 'AAAA-MM-DD'; usa 'MM-DD'; arquivo `assets/content/pt/spurgeon.json`).

- [ ] **Passo 1: testes que falham:**
  - repositório: `spurgeon('2027-01-01').morning.ref == 'Js 5:12'`; `spurgeon('2028-02-29')` não é nulo.
  - `cartão na Hoje` → "Manhã e Noite com Spurgeon" com ícone de cadeado quando não apoia; tocar abre `/apoiador?extra=spurgeon`.
  - `Apoiador abre a leitura` → título "Manhã", o `verseText` com a referência, os parágrafos e uma seção "Notas" com cada `[mark] text`.
  - `à noite abre na Noite` → relógio às 18h → aba "Noite" selecionada; às 9h → "Manhã". (Corte: a partir das 17h, Noite.)
  - `tela presa ao dia` → aberta às 23h59, continua no mesmo dia depois da meia-noite (mesma regra do devocional).
  - `Reportar erro` presente na leitura (reusa `report_error.dart`).
- [ ] **Passo 2: push, ver falhar.**
- [ ] **Passo 3: implementar** tela com duas abas (Manhã/Noite), fonte do leitor (`readerSettingsProvider`), botão "Compartilhar versículo" reaproveitando a folha de compartilhar.
- [ ] **Passo 4: push, ver passar.**
- [ ] **Passo 5: commit** `feat: Manhã e Noite com Spurgeon (Apoiador)`.

### Tarefa 5: Estudo do versículo (referências cruzadas + nota de contexto)

**Arquivos:**
- Modificar: `app/lib/data/content/content_repository.dart` (`contextNote`), `app/lib/features/reader/verse_actions_sheet.dart` (item "Estudar este versículo")
- Criar: `app/lib/features/study/verse_study_sheet.dart`
- Teste: `app/test/features/study/verse_study_test.dart`

**Interfaces:**
- Consome: `BibleRepository.crossRefs(book, chapter, verse) → Future<List<BibleRef>>`, `BibleRepository.chapter`, `parseReference`, `format(BibleRef)`, `ensureSupporter(…, SupporterExtra.study)`.
- Produz: `Future<String?> ContentRepository.contextNote(int book, int chapter, int verse)` — lê `assets/content/pt/notas_contexto.json` uma vez e indexa as chaves por `parseReference`.

- [ ] **Passo 1: testes que falham:**
  - `contextNote(43, 3, 16)` não é nulo; `contextNote(43, 3, 17)` é nulo (se tiver nota, escolher outro versículo sem nota no teste).
  - `item na folha do versículo` → "Estudar este versículo" com cadeado para quem não apoia; tocar abre `/apoiador?extra=study`.
  - `Apoiador vê o estudo` → título com a referência, bloco "Contexto" com a nota, lista "Veja também" com cada referência e o texto do versículo na tradução atual (até 20 itens, botão "Ver mais").
  - `sem nota` → só "Veja também"; sem referências → "Nenhuma referência para este versículo."
  - `tocar numa referência` → fecha a folha e o leitor vai ao capítulo dela.
- [ ] **Passo 2: push, ver falhar.**
- [ ] **Passo 3: implementar** como `showModalBottomSheet` rolável; créditos do OpenBible já estão em Créditos.
- [ ] **Passo 4: push, ver passar.**
- [ ] **Passo 5: commit** `feat: estudo do versículo (Apoiador)`.

### Tarefa 6: Planos por tema

**Arquivos:**
- Modificar: `app/lib/data/content/content_repository.dart` (`topicalPlans`), `app/lib/features/plans/plans_screen.dart` (seção "Planos por tema"), `app/lib/features/plans/plan_service.dart` (`completeTopicalDay`), `app/lib/features/today/today_screen.dart` (`_PlanCard` aceita plano temático), `app/lib/core/router.dart` (rotas `tema/:id` **antes** de `:plan`)
- Criar: `app/lib/features/plans/topical_plan_detail_screen.dart`, `app/lib/features/plans/topical_plan_day_screen.dart`, `app/lib/core/plans/topical_ids.dart`
- Teste: `app/test/features/plans/topical_plans_test.dart`

**Interfaces:**
- Consome: `TopicalPlan`, `TopicalPlanDay`; `UserDataRepository.startPlan/leavePlan/setPlanDayDone/watchPlanDaysDone`; `nextDayToRead`; `ProgressService.recordActivity(ActivityKind.plan)`.
- Produz:
  - `Future<List<TopicalPlan>> ContentRepository.topicalPlans()` (arquivo `planos_tematicos.json`, ordem do arquivo)
  - `String topicalEnrollmentId(String planId) => 'tema:$planId'`; `String? topicalPlanIdOf(String enrollmentPlanId)` (null se não começa com `tema:`)
  - `Future<Set<AchievementCode>> PlanService.completeTopicalDay(String enrollmentId, int day)` — grava o dia e conta a sequência; **não** marca capítulos como lidos (as passagens são trechos).
  - Rotas: `/planos/tema/:id` e `/planos/tema/:id/dia/:day`.

- [ ] **Passo 1: testes que falham:**
  - `seção aparece para todos` → na aba Planos, título "Planos por tema" e os 20 títulos, com cadeado para quem não apoia; tocar → `/apoiador?extra=topicalPlans`.
  - `Apoiador começa um plano` → detalhe mostra `intro`, nº de dias, botão "Começar"; após começar, a inscrição tem `planId == 'tema:ansiedade'`.
  - `dia mostra as passagens` → cada referência formatada com o texto dos versículos (só o trecho, ex.: Sl 94:16-22 mostra 7 versículos), o `thought` quando existe, botões "Abrir no leitor" e "Concluir dia".
  - `concluir dia` → dia gravado, sequência contada, próximo dia destacado; último dia → "Plano concluído! 🎉".
  - `Hoje mostra o plano temático` → com só uma inscrição `tema:luto`, o cartão do plano mostra o título do tema e leva ao próximo dia.
  - `planos básicos não mudam` → os 4 planos grátis abrem sem portão (teste de regressão).
  - `assinatura venceu` → inscrição e dias continuam no banco; tocar no plano abre o portão; o cartão da Hoje mostra o plano com cadeado.
- [ ] **Passo 2: push, ver falhar.**
- [ ] **Passo 3: implementar.** Para o trecho, ler `BibleRepository.chapter` e filtrar `verseStart..verseEnd`. Rotas inválidas (`id` desconhecido, dia fora do plano) redirecionam para `/planos`, como nos planos básicos.
- [ ] **Passo 4: push, ver passar.**
- [ ] **Passo 5: commit** `feat: planos por tema (Apoiador)`.

### Tarefa 7: Diário de oração (banco v4)

**Arquivos:**
- Modificar: `app/lib/data/user/user_database.dart` (tabela `PrayerRequests`, `schemaVersion => 4`, passo da migração), `app/lib/data/user/user_data_repository.dart`, `app/lib/core/router.dart` (`/eu/oracao`, `/eu/oracao/novo`, `/eu/oracao/:id`), `app/lib/features/shell/me_screen.dart` (item "Diário de oração"), `app/lib/features/notifications/daily_sync.dart` (lembrete), `notifier_port.dart` (canal `prayer`)
- Criar: `app/lib/features/prayer/prayer_list_screen.dart`, `app/lib/features/prayer/prayer_editor_screen.dart`, `app/lib/features/prayer/prayer_settings.dart`
- Gerar: `dart run drift_dev make-migrations` (esquema v4 e teste em `test/drift/`)
- Teste: `app/test/features/prayer/prayer_journal_test.dart`, `app/test/data/user/prayer_repository_test.dart`

**Interfaces:**
- Produz:
  - Tabela `PrayerRequests { id TEXT pk, title TEXT, body TEXT, answeredAt INT?, answerNote TEXT?, createdAt INT, updatedAt INT, deletedAt INT?, app TEXT default 'biblia' }`
  - `const kLocalOnlyTables = {'prayer_requests'}` em `user_database.dart` (comentário: o Plano 5 nunca sincroniza estas tabelas)
  - Repositório: `Future<String> addPrayer(String title, String body)`, `Future<void> updatePrayer(String id, {String? title, String? body})`, `Future<void> markAnswered(String id, String? note)`, `Future<void> unmarkAnswered(String id)`, `Future<void> deletePrayer(String id)` (grava `deletedAt`), `Stream<List<PrayerRow>> watchPrayers()`
  - `class PrayerReminder { final bool enabled; final int hour; final int minute; }` em prefs `prayer.reminder.*` (padrão desligado, 21:00); id de notificação `kPrayerReminderNotifId = 9002`.

- [ ] **Passo 1: testes que falham:**
  - repositório: criar, editar, marcar respondido (com nota), desmarcar, apagar (some da lista, fica com `deletedAt`).
  - migração v3 → v4 sem perder dados (teste gerado pelo `make-migrations`).
  - `sem Apoiador e sem pedidos` → tocar "Diário de oração" abre `/apoiador?extra=prayerJournal`.
  - `Apoiador` → abas "Orando" e "Respondidos"; "Novo pedido" (título obrigatório); ação "Deus respondeu ✅" pede nota opcional e move para "Respondidos" com a data.
  - `assinatura venceu com pedidos` → lista abre, sem botão de novo/editar/apagar, faixa "Seus pedidos estão guardados. Volte a ser Apoiador para editar." com botão para `/apoiador`; nenhum pedido apagado.
  - `lembrete` → ligado às 21:00 → `DailySync` agenda id 9002 no canal `prayer`, título "Hora de orar", corpo "Seus pedidos estão no diário de oração." (nunca o texto de um pedido), rota `/eu/oracao`; sem Apoiador → `cancel(9002)`.
- [ ] **Passo 2: push, ver falhar.**
- [ ] **Passo 3: implementar** (subir a versão do banco, rodar `make-migrations`, escrever o passo `from3To4` criando a tabela).
- [ ] **Passo 4: push, ver passar.**
- [ ] **Passo 5: commit** `feat: diário de oração (Apoiador, só no aparelho)`.

### Tarefa 8: Aparência — temas do app, temas do widget e imagens premium

**Arquivos:**
- Criar: `app/lib/features/appearance/appearance_settings.dart`, `app/lib/features/appearance/appearance_screen.dart`, `app/lib/features/share/share_templates_premium.dart`
- Modificar: `app/lib/core/theme/sarca_theme.dart` (`sarcaLightTheme({AppAccent accent})`, `sarcaDarkTheme({AppAccent accent})`), `app/lib/app.dart`, `app/lib/features/share/share_templates.dart` (`premium` no `ShareTemplate`), `app/lib/features/share/share_sheet.dart`, `app/lib/features/today/verse_of_day_service.dart` (manda `widget_theme`), `android/app/src/main/kotlin/app/sarca/biblia/VerseWidgetProvider.kt`, `app/lib/core/router.dart` (`/eu/aparencia`), `me_screen.dart`
- Teste: `app/test/features/appearance/appearance_test.dart`, `app/test/features/share/premium_templates_test.dart`

**Interfaces:**
- Consome: `supporterProvider`, `isSupporter`, `ensureSupporter(…, SupporterExtra.themes / premiumImages)`, `HomeWidgetPort.save/refresh`.
- Produz:
  - `enum AppAccent { sarca, oliva, oceano, lavanda, grafite }` (`sarca` = atual e grátis; os outros trocam primária/secundária mantendo contraste AA)
  - `enum WidgetTheme { brasa, areia, noite, oliva, ceu }` (`brasa` = atual e grátis)
  - `class Appearance { final AppAccent accent; final WidgetTheme widget; }`; `appearanceProvider` com prefs `appearance.accent` / `appearance.widget`; `Appearance effectiveAppearance(Appearance chosen, bool supporter)` devolve o padrão grátis quando `!supporter` (a escolha gravada não é apagada).
  - `kShareTemplates` continua com os 6 grátis; `kPremiumShareTemplates` com 34 modelos (`premium: true`), totalizando 40; `List<ShareTemplate> allShareTemplates()`.
  - Widget: chave `widget_theme` com o `name`; Kotlin aplica fundo e cores do texto por tema (padrão `brasa` quando ausente).

- [ ] **Passo 1: testes que falham:**
  - `40 modelos com ids únicos`, 6 grátis primeiro; contraste texto/fundo ≥ 4,5 em todos (usar `computeLuminance`).
  - `modelo premium sem Apoiador` → na folha de compartilhar aparece com cadeado; tocar abre `/apoiador?extra=premiumImages`.
  - `Apoiador escolhe tema do app` → em Eu → Aparência, escolher "Oliva" muda `Theme.of(context).colorScheme.primary`.
  - `assinatura venceu` → `effectiveAppearance` volta a `sarca`/`brasa`; prefs continuam com `oliva`; ao voltar a apoiar, `oliva` volta.
  - `tema do widget` → escolher "Noite" grava `widget_theme = noite` no `FakeHomeWidget` e chama `refresh`; sem Apoiador grava `brasa`.
  - `Aparência para quem não apoia` → mostra os temas com cadeado e o padrão marcado; tocar num premium abre o portão.
- [ ] **Passo 2: push, ver falhar.**
- [ ] **Passo 3: implementar.** Os 34 modelos premium saem de uma lista de paletas (fundo/gradiente, texto, destaque, fonte `Atkinson` ou `Bricolage`, alinhamento) nomeadas em português (ex.: "Aurora", "Oliveira", "Mar da Galileia"). Kotlin: `setInt(R.id.widget_root, "setBackgroundColor", cor)` e `setTextColor` nos dois textos.
- [ ] **Passo 4: push, ver passar.**
- [ ] **Passo 5: commit** `feat: temas do app e do widget e 34 imagens premium (Apoiador)`.

### Tarefa 9: Verificação final, guia da loja e APK

**Arquivos:**
- Criar: `docs/apoiador-configuracao-loja.md` (passo a passo para o dono, em português simples)
- Modificar: `.github/workflows/apk.yml` (passar `--dart-define=REVENUECAT_ANDROID_KEY=${{ secrets.REVENUECAT_ANDROID_KEY }}`, vazio se o segredo não existir)

- [ ] **Passo 1:** escrever o guia: criar conta e projeto RevenueCat ("Sarça", único para a família), ligar à Play com conta de serviço, criar na Play Console a assinatura `apoiador` com planos básicos mensal (R$ 4,99) e anual (R$ 24,90), cada um com oferta de teste de 7 dias, e o produto único `apoiador_vitalicio` (R$ 49,90); no RevenueCat, direito `apoiador` e oferta "default" com os 3 pacotes; guardar a chave pública Android no segredo `REVENUECAT_ANDROID_KEY` do GitHub. Lembrar: compras só funcionam com o app numa faixa de teste da Play (fica para o Plano 8).
- [ ] **Passo 2:** suíte inteira verde no GitHub e `flutter analyze` limpo.
- [ ] **Passo 3:** revisor novo (modelo mais capaz) sobre `main...plano-6`, com a spec e este plano; corrigir os importantes; push e ver verde.
- [ ] **Passo 4:** mesclar em `main`, etiqueta `apk-plano-6`, baixar o APK para `C:\appbiblia\apk-teste\Sarca-teste.apk` e entregar ao dono com roteiro de teste (sem chave, a tela do Apoiador mostra "loja indisponível"; para ver os extras no teste, um modo de teste só em debug: `--dart-define=SUPPORTER_DEBUG=true` força Apoiador ativo — criar na Tarefa 1 dentro de `billingProvider`, ignorado em release).
- [ ] **Passo 5:** commit, push e atualizar a memória do projeto.
