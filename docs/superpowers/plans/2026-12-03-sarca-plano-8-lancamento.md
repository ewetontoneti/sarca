# Sarça — Plano 8: Lançamento (Android) — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (escolhido pelo dono: execução direta, testes no GitHub). Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Pôr o Sarça na Play Store: relatório de falhas, pedido de avaliação no momento certo, pacote de loja assinado, ficha com imagens, site com o link da Play, configuração do Play Console, teste fechado e lançamento gradual.

**Architecture:** Duas peças novas atrás de "portas" testáveis (como `AuthPort`/`CloudPort`): `CrashReporter` (Firebase Crashlytics) e `ReviewPrompter` (in_app_review). O pacote de loja (.aab) sai no GitHub por etiqueta `loja-*`, como os APKs de teste. As imagens da loja saem de telas reais renderizadas em teste no GitHub e montadas com PIL. O que é do Play Console é feito pelo Claude no navegador do dono, com o dono por perto para senhas e aceites.

**Tech Stack:** Flutter 3.44.6, Riverpod 3, firebase_core + firebase_crashlytics, in_app_review, GitHub Actions, Python/PIL para as artes.

**Spec:** `docs/superpowers/specs/2026-11-30-sarca-biblia-design.md` (seções 5, 8.4 "Erros e falhas", 8.7 "Loja", 9) e `docs/superpowers/plans/2026-11-30-sarca-roteiro-de-planos.md` (linha do Plano 8).

## Global Constraints

- Custo zero: Firebase no plano gratuito (Spark), só Crashlytics. **Sem Google Analytics** (métricas de instalações e ativos vêm do Play Console; conversão vem da RevenueCat).
- Título: "Sarça: Bíblia e Devocional Sem Anúncios". Descrição curta: "Bíblia offline, devocional diário e versículo no widget. Sem nenhuma propaganda."
- 8 imagens da vitrine, nesta ordem: Sem propaganda · Widget · Letra grande e modo culto · Sem internet · Devocional · Planos · Progresso salvo · WhatsApp. Estilo: [[referência visual do 'Primeiro Deus']] (fundo de cor sólida, frase grande no topo, celular com a tela real).
- Pedido de avaliação: só depois de 7 dias de sequência ou de terminar um plano. **Nunca na abertura.** Uma vez só.
- Lançamento: teste fechado curto (conta de CNPJ: o mínimo de 12 testadores/14 dias não se aplica; confirmar no Console) → produção em 20% → 100%.
- Pacote Android `app.sarca.biblia`; versão 1.0.0 (versionCode 1).
- Relatório de falhas não leva dados pessoais (sem e-mail, sem texto de anotação); desligado no modo de teste (debug).
- Tudo em pt-BR, sem jargão, para o dono.

## Review Focus

1. Erro antes do Firebase iniciar (ou Firebase ausente/sem internet): o app abre normalmente, sem travar a tela inicial.
2. Pedido de avaliação disparado duas vezes (sequência 7 e plano no mesmo dia; reinstalação com dados da nuvem): pede no máximo uma vez.
3. Pacote de loja sem a chave da RevenueCat ou com `SUPPORTER_DEBUG`: a montagem de loja tem de falhar alto, nunca publicar Apoiador grátis.
4. Pacote de loja com conteúdo incompleto: a montagem falha (já existe `--require-all`; confirmar que roda na montagem do .aab).
5. Login do Google na versão da loja (chave da Play, outra SHA-1): sem a SHA-1 da Play no Google Cloud, o login falha — passo obrigatório depois do 1º envio.

---

### Task 1: Relatório de falhas (Crashlytics)

**Files:**
- Create: `app/lib/core/crash_reporter.dart`, `app/test/core/crash_reporter_test.dart`
- Modify: `app/lib/main.dart`, `app/pubspec.yaml`, `app/android/settings.gradle.kts`, `app/android/app/build.gradle.kts`
- Create (dono autoriza; Claude cria no navegador): projeto Firebase ligado ao Google Cloud `sarca-516616`, app Android `app.sarca.biblia`, `app/android/app/google-services.json` (não é segredo; vai no git)

**Interfaces:**
- Produces: `abstract class CrashReporter { Future<void> record(Object error, StackTrace? stack, {bool fatal}); }`, `class FirebaseCrashReporter implements CrashReporter`, `class NoCrashReporter implements CrashReporter`, `final crashReporterProvider = Provider<CrashReporter>`; `void installErrorHandlers(CrashReporter r)` (liga `FlutterError.onError` e `PlatformDispatcher.instance.onError`).

- [ ] Teste `installErrorHandlers` com um `FakeCrashReporter`: `FlutterError.reportError(...)` chega como `fatal: false`… e erro em `PlatformDispatcher.onError` chega como `fatal: true` e devolve `true`. Ver falhar.
- [ ] Implementar. `main.dart`: em `kReleaseMode`, `Firebase.initializeApp()` dentro de `try` (falhou → `NoCrashReporter`, o app segue), `setCrashlyticsCollectionEnabled(kReleaseMode)`. Sem `firebase_analytics`.
- [ ] Gradle: plugins `com.google.gms.google-services` e `com.google.firebase.crashlytics`.
- [ ] Rodar o teste: PASSA. Commit `feat: relatório de falhas (Crashlytics)`.

### Task 2: Pedido de avaliação no momento certo

**Files:**
- Create: `app/lib/features/review/review_prompter.dart`, `app/test/features/review/review_prompter_test.dart`
- Modify: onde a conquista `streak7` é avisada e `plan_day_screen.dart`/`topical_plan_day_screen.dart` (plano concluído)

**Interfaces:**
- Produces: `abstract class ReviewPort { Future<bool> isAvailable(); Future<void> requestReview(); }`, `final reviewPortProvider`, `class ReviewPrompter { Future<void> maybeAsk(ReviewMoment m); }` com `enum ReviewMoment { streak7, planFinished }`; chave `review.askedAt` em shared_preferences.

- [ ] Testes: (a) `maybeAsk(streak7)` pede 1 vez; (b) segunda chamada (qualquer momento) não pede; (c) `isAvailable()` falso não grava `askedAt`; (d) abrir o app com sequência ≥ 7 já existente não pede (só o momento novo da conquista). Ver falhar.
- [ ] Implementar com `in_app_review`; esperar 2 s depois do aviso de conquista/"Plano concluído! 🎉" para não cobrir o aviso.
- [ ] Testes de tela: concluir o último dia de um plano chama `requestReview` uma vez (fake). PASSA. Commit.

### Task 3: Detalhes adiados que a pessoa sente

**Files:** os de cada item; testes ao lado dos existentes.

- [ ] Erro inesperado no login do Google mostra o aviso "Não foi possível entrar agora" (hoje não mostra nada). Teste com `FakeAuth` lançando erro genérico.
- [ ] Excluir conta com resposta perdida: se a exclusão falhar por rede, tentar `signOut` local e avisar "Se a conta já foi excluída, é só entrar de novo para conferir". Teste.
- [ ] Folha de estudo do versículo que falha para de girar e mostra "Não foi possível carregar". Teste.
- [ ] Commit `fix: avisos que faltavam (login, exclusão, estudo)`.

### Task 4: Pacote de loja (.aab) pelo GitHub

**Files:**
- Create: `.github/workflows/loja.yml`
- Modify: `docs/chave-do-app.md` (como gerar o pacote de loja)

- [ ] `loja.yml`: dispara com etiqueta `loja-*`; libera espaço; chave fixa (segredos `SARCA_*`); **falha** se `REVENUECAT_ANDROID_KEY` estiver vazio; `flutter build appbundle --release --dart-define=REVENUECAT_ANDROID_KEY=...` (sem `SUPPORTER_DEBUG`); confere que `validate_content --require-all` rodou; envia o `.aab` e o `mapping.txt` como artefatos; mostra o SHA-1 da chave de envio.
- [ ] Rodar com a etiqueta `loja-teste-1`. Esperado: artefato `Sarca-loja` com `app-release.aab`. Commit.

### Task 5: Site e privacidade

**Files:** `site/privacidade.html`, `site/index.html`, `site/img/google-play.png`

- [ ] Privacidade: parágrafo "Relatório de falhas" (Firebase Crashlytics, do Google: modelo do aparelho, versão do Android e do app, e onde o app falhou; sem nome, e-mail ou anotações; guardado pelo Google por até 90 dias) e "Pedido de avaliação" (feito pela própria Play Store).
- [ ] Início: botão oficial "Disponível no Google Play" → `https://play.google.com/store/apps/details?id=app.sarca.biblia`.
- [ ] Publicar (Easypanel reconstrói pelo ramo main) e conferir no ar. Commit.

### Task 6: Ficha da loja e imagens

**Files:**
- Create: `docs/loja/ficha.md` (título, curta, completa ≤ 4000 caracteres, novidades da versão), `app/test/store/store_screens_test.dart` (renderiza 8 telas em 1080×2340 com as fontes reais e grava PNG; só roda com `--dart-define=STORE_SHOTS=true`), `docs/loja/montar_imagens.py` (PIL: fundo, frase, moldura do celular), `docs/loja/saida/01..08.png`, `docs/loja/saida/destaque-1024x500.png`, `docs/loja/saida/icone-512.png`

- [ ] Rodar o teste de telas no GitHub (workflow manual) e baixar os PNG.
- [ ] Montar as 8 imagens + destaque + ícone. Mostrar ao dono (página privada) e ajustar.
- [ ] Commit.

### Task 7: Play Console (Claude no navegador, dono por perto)

**Files:** Create `docs/loja/play-console-passo-a-passo.md` (o que foi preenchido e por quê — serve de registro).

- [ ] Criar o app (nome, pt-BR, app grátis com compras).
- [ ] Ficha principal com os textos e imagens da Task 6.
- [ ] Questionários: classificação de conteúdo; público-alvo (13+ para fora da política de Famílias); anúncios: **não**; acesso ao app: tudo funciona sem login; app de notícias: não; segurança dos dados (e-mail e conteúdo do usuário só se entrar na conta, criptografados em trânsito, exclusão pelo app e pelo site; falhas do app; histórico de compras pela Play); serviço em primeiro plano `mediaPlayback` (vídeo do dono gravando a tela: ouvir capítulo com tela apagada).
- [ ] Produtos de assinatura e RevenueCat conforme `docs/apoiador-configuracao-loja.md`.
- [ ] Enviar o `.aab` para o teste fechado; copiar a SHA-1 da "chave de assinatura do app" da Play e criar o cliente Android dela no Google Cloud (`sarca-516616`).
- [ ] Testadores: lista de e-mails do dono.

### Task 8: Revisão final, teste fechado e lançamento

- [ ] Revisor novo (modelo mais capaz) no ramo inteiro; corrigir Crítico/Importante com teste que falha antes.
- [ ] Juntar em main; etiqueta `loja-1.0.0`; enviar ao teste fechado.
- [ ] Roteiro de teste para o dono e testadores (instalar pela Play, login Google na versão da loja, assinatura de teste com conta de testador de licença, avaliação não aparece na abertura).
- [ ] Depois do teste fechado sem falhas graves: produção em 20%, olhar Crashlytics e notas por 2–3 dias, depois 100%.
- [ ] Sugerir ao dono (decisão dele, tem custo): registro da marca "Sarça" no INPI.
