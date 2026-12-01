# Sarça — Plano 4: Voz, notificações, widget e compartilhar — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Dar ao app as quatro portas de hábito e de crescimento que faltam: ouvir a Bíblia e o devocional com a voz do celular (inclusive com a tela apagada), o versículo do dia na notificação e no widget da tela inicial, o versículo como imagem para o WhatsApp em 6 modelos, e o botão "reportar erro".

**Architecture:** Cada recurso do aparelho fica atrás de uma interface Dart pequena com uma implementação real e uma falsa para os testes, como já é feito com `ScreenAwake` (`lib/features/worship/screen_awake.dart`). A voz roda num serviço em primeiro plano (`audio_service`), que mantém o app vivo com a tela apagada e mostra os controles na notificação de mídia. As notificações são locais e agendadas para os próximos 30 dias, cada uma com o texto do seu dia. O widget é Kotlin com RemoteViews e lê os versículos dos próximos 60 dias que o app grava pelo `home_widget`. A imagem é um widget Flutter desenhado fora da tela e salvo em PNG.

**Tech Stack:** Flutter 3.44, flutter_riverpod, go_router, shared_preferences (já existentes); novos: `flutter_tts` 4.2.x, `audio_service` 0.18.x, `audio_session` 0.2.x, `flutter_local_notifications` 23.x, `timezone` 0.11.x, `flutter_timezone` 5.x, `home_widget` 0.10.x, `share_plus` 13.x, `url_launcher` 6.3.x, `package_info_plus` (versão já resolvida no projeto). Kotlin (widget).

**Spec:** `docs/superpowers/specs/2026-11-30-sarca-biblia-design.md`, seções 2 (objetivos 2 e 4), 3 ("Voz humana gravada" fora), 4 (notificação invasiva e som inesperado), 8.2 (grátis: leitura em voz alta, versículo do dia no widget e na notificação, compartilhar em 6 modelos, reportar erro), 8.4 (notificações, widget, TTS) e 8.6 (aba Hoje: bloco "Ouvir"). Roteiro: `docs/superpowers/plans/2026-11-30-sarca-roteiro-de-planos.md`, linha 4. Plano anterior: `docs/superpowers/plans/2026-12-01-sarca-plano-3-conteudo-hoje.md`.

## Global Constraints

- **Nenhum som inesperado.** A voz só começa por um toque da pessoa. Os canais de notificação são silenciosos (`playSound: false`, `enableVibration: false`) e de importância padrão, que não aparece por cima de outros apps (nada de `Importance.high`, `fullScreenIntent` ou heads-up).
- **Modo culto é zero som:** o botão de ouvir não aparece lá, e entrar no modo culto para a voz que estiver tocando.
- Leitura em voz alta: voz do próprio celular, velocidade ajustável (0,5×, 0,75×, 1×, 1,25×, 1,5× e 2×; padrão 1×), destaque do versículo sendo lido e continuidade com a tela apagada.
- Notificações: versículo do dia no horário escolhido (padrão **7h**) e lembrete do devocional (padrão **desligado**, 20h quando ligado). Locais, configuráveis e desligáveis uma a uma. O lembrete do diário de oração é do Apoiador e fica para o Plano 6.
- Alarmes **inexatos** (`AndroidScheduleMode.inexactAllowWhileIdle`): o app não pede a permissão de alarme exato.
- Compartilhar: 6 modelos grátis, imagem 1080 × 1350 px, sempre com a referência, a sigla da tradução e a marca "Sarça".
- O texto do versículo vem sempre do banco da Bíblia, nunca digitado, para a imagem e a notificação não terem citação errada.
- Vocabulário: "orar", "Senhor"; nada de "rezar". Nenhum texto de interface fora do ARB (`lib/l10n/app_pt.arb`).
- Botões com pelo menos 56 dp e rótulos para o TalkBack.
- Tudo funciona sem internet (a voz usa o motor do aparelho; se a voz em português não estiver instalada, o app explica como instalar).
- Nos testes, nenhuma chamada a canal de plataforma: `testOverrides` (`test/helpers/app_harness.dart`) passa a incluir as versões falsas de voz, notificações e widget.
- Commits com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. `git push` ao fim de cada tarefa.
- Máquina com 5,7 GB de RAM: `flutter test --concurrency=1`, nunca junto com uma geração do app. **O APK de teste só é gerado na Tarefa 8**, depois da revisão final (pedido do dono).

## Review Focus

1. **Ligação, fone desconectado ou outro app de áudio durante a leitura:** a voz pausa e não volta sozinha no meio da ligação; ao tocar em continuar, retoma no mesmo versículo. → teste na Tarefa 2 (eventos falsos de interrupção e de "ficou barulhento").
2. **Celular sem voz em português (ou sem motor de voz):** o toque em "Ouvir" mostra a explicação e o botão para abrir os ajustes de voz do Android; nunca fica em silêncio sem dizer nada nem trava. → teste na Tarefa 1 e na Tarefa 2.
3. **Horário de verão e mudança de fuso:** em Lisboa (Portugal é mercado), a notificação das 7h continua às 7h locais depois da troca de horário de 29/03/2026; se a pessoa viaja e o fuso muda, o app reagenda ao voltar do segundo plano. → teste na Tarefa 4.
4. **Modo culto:** entrar no modo culto com a voz tocando para a voz; dentro dele não há botão de ouvir. → teste na Tarefa 2.
5. **Versículo muito longo na imagem** (Et 8:9, o mais longo da Bíblia): a letra diminui até caber nos 6 modelos, sem estourar nem cortar a referência; a letra nunca fica menor que 34 px. → teste na Tarefa 6.

---

## Estrutura de arquivos

```
app/
├─ android/app/src/main/
│  ├─ AndroidManifest.xml          permissões, serviço de áudio, receptores, widget
│  ├─ kotlin/app/sarca/MainActivity.kt          AudioServiceActivity + canal app.sarca/system
│  ├─ kotlin/app/sarca/VerseWidgetProvider.kt   widget (RemoteViews)
│  └─ res/layout/verse_widget.xml, res/xml/verse_widget_info.xml
└─ lib/
   ├─ core/app_info.dart                     kSupportEmail, versão do app
   ├─ features/listen/
   │  ├─ speaker.dart                        Speaker (interface), FlutterTtsSpeaker, pickVoice
   │  ├─ listen_settings.dart                velocidade e voz (SharedPreferences)
   │  ├─ read_aloud_controller.dart          fila de falas, estado, pausa, interrupções
   │  ├─ sarca_audio_handler.dart            audio_service (primeiro plano, notificação de mídia)
   │  ├─ listen_sources.dart                 falas de um capítulo e de um devocional
   │  └─ player_bar.dart                     barra "Ouvindo…" acima das abas
   ├─ features/today/verse_of_day_service.dart   versículo de qualquer dia (refatorado do provider)
   ├─ features/notifications/
   │  ├─ notification_settings.dart          liga/desliga e horários
   │  ├─ notification_schedule.dart          cálculo puro das datas (timezone)
   │  ├─ notifier_port.dart                  interface + FlutterLocalNotifier
   │  ├─ daily_sync.dart                     reagenda notificações e widget
   │  └─ notification_settings_screen.dart
   ├─ features/widget/home_widget_port.dart  interface + implementação home_widget
   ├─ features/share/
   │  ├─ share_templates.dart                os 6 modelos
   │  ├─ verse_image.dart                    VerseImage (widget) + fitFontSize
   │  └─ share_service.dart                  desenha PNG e chama share_plus
   └─ features/report/report_error.dart      monta o e-mail e abre o app de e-mail
```

---

### Task 1: Voz — motor, escolha da voz, velocidade e fila de leitura

**Files:**
- Create: `lib/features/listen/speaker.dart`, `listen_settings.dart`, `read_aloud_controller.dart`
- Modify: `pubspec.yaml` (`flutter_tts`, `audio_session`), `test/helpers/app_harness.dart` (override com `FakeSpeaker`)
- Test: `test/features/listen/read_aloud_controller_test.dart`, `test/features/listen/speaker_test.dart`, `test/helpers/fake_speaker.dart`

**Interfaces:**
- Produces:
  - `abstract class Speaker { Future<bool> hasPortugueseVoice(); Future<List<TtsVoice>> voices(); Future<void> configure({required double speed, String? voiceName}); Future<void> speak(String text); Future<void> stop(); Stream<void> get completions; Stream<Object> get errors; }` — `speak` fala uma frase; `completions` emite quando ela termina.
  - `class TtsVoice { String name; String locale; bool networkRequired; int quality; }`
  - `TtsVoice? pickVoice(List<TtsVoice> voices, {String? preferred})`: a `preferred` se ainda existir; senão a de maior `quality` com locale pt-BR (aceitar `pt-BR`, `pt_BR`, `por-BRA`, sem diferenciar maiúsculas) e sem rede; senão pt-BR com rede; senão pt-PT; senão `null`.
  - `double ttsRate(double speed) => (speed * 0.5).clamp(0.0, 1.0)` (no flutter_tts do Android, 0,5 é a velocidade normal).
  - `const kListenSpeeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];` `class ListenSettings { double speed; String? voiceName; }` + `listenSettingsProvider` (Notifier, chaves `listen.speed`, `listen.voice`), no mesmo padrão de `ReaderSettingsNotifier`.
  - `class Utterance { String id; String text; }` (`id` do capítulo: `'v<versículo>'`; do devocional: `'titulo'`, `'p0'`…)
  - `enum ListenStatus { idle, playing, paused, noVoice }`
  - `class ListenState { ListenStatus status; String? sourceId; String? title; int index; String? currentId; }` (`sourceId` ex.: `'cap:43:3'`, `'dev:12-03'`)
  - `class ReadAloudController` (`Notifier<ListenState>`, `readAloudProvider`): `Future<void> play({required String sourceId, required String title, required List<Utterance> items, int startAt = 0, Future<void> Function()? onFinished})`, `pause()`, `resume()`, `stop()`, `setSpeed(double)`. Fala um item por vez e avança em cada `completions`; `pause` guarda o índice e para o motor; `resume` refala o item atual do começo. Ao terminar o último item chama `onFinished` e volta a `idle`. Sem voz em português → estado `noVoice`, nada é falado.
  - Interrupções: `ReadAloudController` recebe `Stream<AudioInterruption>` (do `audio_session`: início de interrupção e "ficou barulhento"/fone desconectado) por um provider `audioInterruptionsProvider`; qualquer um deles → `pause()`. O fim da interrupção **não** retoma sozinho.
  - `speakerProvider = Provider<Speaker>((_) => FlutterTtsSpeaker())`; `FlutterTtsSpeaker` usa `setLanguage('pt-BR')`, `awaitSpeakCompletion(false)`, `setCompletionHandler`, `setErrorHandler`, `getVoices` (lendo `quality` e `network_required` quando vierem; ausentes → 300 e false).

- [ ] **Step 1: Testes que falham**
```dart
test('pickVoice: prefere pt-BR local de maior qualidade', ...);       // [pt-BR rede q500, pt-BR local q400, pt-PT local q500] → pt-BR local q400
test('pickVoice: mantém a voz escolhida se ainda existir; senão cai na melhor', ...);
test('pickVoice: só pt-PT → pt-PT; nenhuma portuguesa → null', ...);
test('ttsRate: 1× → 0.5; 2× → 1.0; 0.5× → 0.25', ...);
test('play fala os itens em ordem e chama onFinished no fim', ...);   // FakeSpeaker.spoken == ['a','b','c']; status idle
test('pause guarda o índice; resume refala o item atual', ...);
test('stop limpa a fila e volta a idle', ...);
test('sem voz em português: status noVoice e nada é falado', ...);
test('interrupção (ligação) pausa; fim da interrupção não retoma', ...);
test('fone desconectado pausa', ...);
test('setSpeed grava a preferência e reconfigura o motor', ...);
test('play de outra fonte troca a fila (para a anterior)', ...);
```
- [ ] **Step 2:** `flutter test --concurrency=1 test/features/listen`. Esperado: FALHA (arquivos não existem).
- [ ] **Step 3:** Implementar as Interfaces. `FakeSpeaker` em `test/helpers/` guarda `spoken`, `configured`, completa cada fala quando o teste chama `finishCurrent()` e tem `portuguese = true/false`. Acrescentar o override em `testOverrides`.
- [ ] **Step 4:** Rodar os testes: PASSA. `flutter analyze`: sem avisos.
- [ ] **Step 5: Commit** `feat: voz — motor, escolha da voz, velocidade e fila de leitura` + push.

---

### Task 2: Ouvir o capítulo no leitor, com a tela apagada

**Files:**
- Create: `lib/features/listen/sarca_audio_handler.dart`, `listen_sources.dart`, `player_bar.dart`
- Modify: `pubspec.yaml` (`audio_service`), `lib/main.dart` (`AudioService.init`), `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/kotlin/app/sarca/MainActivity.kt`, `lib/features/reader/reader_screen.dart` (botão "Ouvir" na barra), `lib/features/reader/verse_list.dart` (destaque do versículo falado), `lib/features/shell/home_shell.dart` (`PlayerBar` acima das abas), `lib/features/worship/worship_mode_screen.dart` (para a voz ao entrar), `lib/features/settings/reader_settings_screen.dart` (velocidade e voz), `lib/l10n/app_pt.arb`
- Test: `test/features/listen/reader_listen_test.dart`, `test/features/listen/listen_sources_test.dart`

**Interfaces:**
- Consumes: `ReadAloudController`, `readAloudProvider`, `ListenState`, `Utterance`, `kListenSpeeds`, `listenSettingsProvider` (Tarefa 1); `ProgressService.completeChapter(ChapterPos)`; `bibleRepository.chapter(translationId, pos)`; `bookByNumber`.
- Produces:
  - `List<Utterance> chapterUtterances(String bookName, int chapter, List<Verse> verses)`: primeiro item `id 'titulo'`, texto `'<Livro>, capítulo <n>.'`; depois um item por bloco (`id 'v<verse>'`, texto do bloco).
  - `Future<void> listenToChapter(WidgetRef ref, ChapterPos pos)`: monta as falas na tradução atual e chama `play(sourceId: 'cap:<book>:<chapter>', ...)` com `onFinished` que marca o capítulo como lido (`completeChapter`, que já conta a sequência) e continua no próximo capítulo (`nextChapter`), parando depois de Apocalipse 22.
  - `listeningVerseProvider = Provider<({ChapterPos pos, int verse})?>`: o versículo sendo falado agora, derivado de `ListenState` (`sourceId` `cap:` e `currentId` `v<n>`).
  - `SarcaAudioHandler extends BaseAudioHandler`: espelha o `ListenState` em `playbackState` e `mediaItem` (título "João 3"), e os botões da notificação de mídia chamam `pause`/`resume`/`stop`. `AudioService.init(builder: ..., config: AudioServiceConfig(androidNotificationChannelId: 'app.sarca.audio', androidNotificationChannelName: <texto do ARB não disponível aqui: usar 'Leitura em voz alta'>, androidNotificationOngoing: true, androidStopForegroundOnPause: true))`.
- Android: `MainActivity` passa a estender `com.ryanheise.audioservice.AudioServiceActivity`. Manifesto: `WAKE_LOCK`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`; `<service android:name="com.ryanheise.audioservice.AudioService" android:foregroundServiceType="mediaPlayback" android:exported="true">` com o intent-filter `android.media.browse.MediaBrowserService`; `<receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver" android:exported="true">` com `android.intent.action.MEDIA_BUTTON`. No mesmo `MainActivity`, um `MethodChannel('app.sarca/system')` com o método `openTtsSettings` (abre `com.android.settings.TTS_SETTINGS`; se não existir, `Settings.ACTION_SETTINGS`).
- Interface: botão "Ouvir" (ícone `headphones`, rótulo "Ouvir este capítulo") na barra do leitor, ao lado da busca. O versículo falado ganha fundo cor Chama clara e a lista rola até ele (mesmo mecanismo do `pendingVerseProvider`). `PlayerBar` (altura 64, acima da `NavigationBar`, só quando `status` é `playing` ou `paused`): título, Pausar/Continuar, velocidade (abre a lista `kListenSpeeds`), Parar. `noVoice` → diálogo "Seu celular ainda não tem a voz em português" com o botão "Abrir ajustes de voz" (`openTtsSettings`). Ajustes de leitura ganham "Velocidade da voz" e "Voz" (lista das vozes portuguesas, mostrando "precisa de internet" nas que precisam).

- [ ] **Step 1: Testes que falham**
```dart
test('chapterUtterances: título + um item por bloco (18-19 vira um só)', ...);
testWidgets('tocar em Ouvir fala o capítulo e destaca o versículo falado', ...);
testWidgets('fim do capítulo marca como lido e continua no próximo', ...);  // Jo 3 → lido; sourceId 'cap:43:4'
testWidgets('Apocalipse 22 termina e não continua', ...);
testWidgets('PlayerBar aparece tocando, some no Parar; Pausar/Continuar alternam', ...);
testWidgets('sem voz em português abre o diálogo com "Abrir ajustes de voz"', ...);
testWidgets('entrar no modo culto para a voz; modo culto não tem botão Ouvir', ...);
testWidgets('trocar a velocidade na PlayerBar grava 1,5×', ...);
```
- [ ] **Step 2:** Rodar `flutter test --concurrency=1 test/features/listen`. Esperado: FALHA.
- [ ] **Step 3:** Implementar. Nos testes, o `SarcaAudioHandler` não é iniciado (o `AudioService.init` fica só no `main`); o controller funciona sem ele.
- [ ] **Step 4:** Rodar os testes de `test/features/listen`, `test/features/reader` e `test/features/worship`: PASSAM. `flutter analyze`: sem avisos.
- [ ] **Step 5: Commit** `feat: ouvir o capítulo com destaque do versículo e tela apagada` + push.

---

### Task 3: Ouvir na aba Hoje e no devocional

**Files:**
- Modify: `lib/features/listen/listen_sources.dart`, `lib/features/today/today_screen.dart` (bloco "Ouvir"), `lib/features/today/devotional_screen.dart` (botão "Ouvir"), `lib/l10n/app_pt.arb`
- Test: `test/features/today/listen_today_test.dart`

**Interfaces:**
- Consumes: `ReadAloudController`, `listenToChapter` (Tarefas 1–2); `todayDevotionalProvider`; `readerSettingsProvider` (`lastPosition`).
- Produces: `List<Utterance> devotionalUtterances(Devotional d)`: `titulo` (título), `versiculo` (texto do versículo-chave e a referência por extenso, ex.: "Lamentações 3, versículos 22 e 23"), `p0…pN` (parágrafos), `aplicacao`, `oracao` (precedida de "Oração."). `sourceId 'dev:<MM-DD>'`. Ouvir o devocional até o fim **não** marca como lido (a pessoa ainda toca em "Concluí").
- Bloco "Ouvir" na aba Hoje (depois de "Continuar leitura", como pede a seção 8.6): "Ouvir o devocional de hoje" (se houver) e "Ouvir <Livro> <cap>" (o capítulo de `lastPosition`). Tocando, mostra Pausar no lugar enquanto aquela fonte toca.

- [ ] **Step 1: Testes que falham**
```dart
test('devotionalUtterances: título, versículo por extenso, parágrafos, aplicação e oração na ordem', ...);
testWidgets('Hoje tem o bloco Ouvir com o devocional e o capítulo atual', ...);
testWidgets('dia sem devocional: o bloco mostra só o capítulo', ...);
testWidgets('Ouvir no devocional fala o texto e não marca como lido', ...);
```
- [ ] **Step 2:** Rodar `flutter test --concurrency=1 test/features/today`. Esperado: FALHA.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** Rodar os testes: PASSAM. `flutter analyze`.
- [ ] **Step 5: Commit** `feat: ouvir o devocional e o capítulo pela aba Hoje` + push.

---

### Task 4: Notificações do versículo do dia e do devocional

**Files:**
- Create: `lib/features/today/verse_of_day_service.dart`, `lib/features/notifications/notification_settings.dart`, `notification_schedule.dart`, `notifier_port.dart`, `daily_sync.dart`, `notification_settings_screen.dart`
- Modify: `lib/features/today/today_providers.dart` (`verseOfDayProvider` passa a usar o serviço), `pubspec.yaml`, `android/app/build.gradle.kts` (`isCoreLibraryDesugaringEnabled = true` + `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")`, exigido pelo plugin), `AndroidManifest.xml` (`POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, os dois receptores `ScheduledNotificationReceiver` e `ScheduledNotificationBootReceiver`), `lib/main.dart`, `lib/app.dart` (abre a rota do toque), `lib/core/router.dart` (`/eu/notificacoes`), `lib/features/shell/me_screen.dart`, `lib/features/today/today_screen.dart` (convite), `lib/features/today/devotional_screen.dart` (cancela o lembrete de hoje ao concluir), `test/helpers/app_harness.dart`, `lib/l10n/app_pt.arb`
- Test: `test/features/notifications/notification_schedule_test.dart`, `daily_sync_test.dart`, `notification_settings_screen_test.dart`, `test/features/today/verse_of_day_service_test.dart`

**Interfaces:**
- Consumes: `ContentRepository.verseOfDay`, `ContentRepository.devotional`, `contentDayKey`, `currentDayProvider`, `currentTranslationProvider`, `devotionalReadTodayProvider`.
- Produces:
  - `class VerseOfDayService { Future<VerseOfDay> forDay(String mmdd, String translationId); }` + provider. É o corpo atual do `verseOfDayProvider` (blocos combinados, volta à BLIVRE) movido para cá; o `verseOfDayProvider` passa a chamar `forDay(todayKey, current.id)`. Os testes atuais do versículo do dia continuam passando sem mudança.
  - `class NotificationSettings { bool verseOn; int verseMinutes; bool devotionalOn; int devotionalMinutes; bool asked; }` (minutos desde 0h; padrões `verseOn: true`, `420`, `devotionalOn: false`, `1200`, `asked: false`) + `notificationSettingsProvider` (chaves `notif.*`).
  - `List<tz.TZDateTime> nextOccurrences(tz.TZDateTime now, int minutes, {int days = 30})`: os próximos `days` horários locais `minutes` a partir de agora (se o de hoje já passou, começa amanhã). Usa `tz.TZDateTime(location, y, m, d, h, min)` dia a dia, nunca `add(Duration(days: 1))`, para o horário de verão não deslocar a hora.
  - `abstract class NotifierPort { Future<bool> requestPermission(); Future<bool> permissionGranted(); Future<void> cancelAll(); Future<void> cancel(int id); Future<void> schedule({required int id, required tz.TZDateTime at, required String channel, required String title, required String body, required String route}); Future<String?> launchRoute(); Stream<String> get taps; }` + `FlutterLocalNotifier` (canais `verse` "Versículo do dia" e `devotional` "Lembrete do devocional", importância padrão, sem som e sem vibração, ícone monocromático já existente) + `FakeNotifier` nos testes.
  - IDs: versículo `1000 + i`, devocional `2000 + i` (`i` = 0..29, na ordem das datas).
  - `class DailySync { Future<void> run(); }` + `dailySyncProvider`: lê as configurações, a tradução atual e o dia; se a permissão não foi dada, não agenda nada; senão `cancelAll` e agenda os 30 versículos (título "Versículo do dia", corpo "<texto> — <ref> (<sigla>)", rota `/hoje`) e, se ligado, os 30 lembretes do devocional (título "Devocional de hoje", corpo = título do devocional daquele dia, ou "Seu momento com Deus hoje" se o dia não tiver devocional; rota `/hoje/devocional`), pulando o de hoje se o devocional de hoje já foi lido. Também chama o widget (Tarefa 5 preenche; aqui um `HomeWidgetPort` falso que não faz nada não é necessário — a chamada entra na Tarefa 5).
  - Quando roda: ao abrir o app, quando `currentDayProvider` muda (já muda ao voltar do segundo plano), quando a tradução muda, quando as configurações mudam e ao concluir o devocional. No `main`, `tz.initializeTimeZones()` e `tz.setLocalLocation(tz.getLocation(await FlutterTimezone.getLocalTimezone()))`; ao voltar do segundo plano, conferir o fuso de novo e reagendar se mudou.
  - Toque na notificação: `launchRoute()` no início e `taps` depois → `router.go(rota)`.
- Interface: em Eu → "Notificações": dois interruptores com o horário de cada um (`showTimePicker`, 24 h). Se a permissão estiver negada, aparece o aviso "As notificações estão bloqueadas no Android" com o botão "Abrir ajustes" (`openNotificationSettings` no canal `app.sarca/system` da Tarefa 2). Na aba Hoje, enquanto `asked == false` e a permissão não foi dada, um cartão discreto: "Receber o versículo do dia às 7h?" com "Sim" (pede a permissão; `asked = true`) e "Agora não" (`asked = true`, `verseOn = false`). Nunca é pedido na primeira abertura antes de a pessoa ver a aba Hoje, e nunca de novo depois de respondido.

- [ ] **Step 1: Testes que falham**
```dart
test('nextOccurrences: 7h, agora 06:59 → começa hoje; agora 07:00 → começa amanhã', ...);
test('nextOccurrences em Lisboa atravessa 29/03/2026 e continua às 7h locais', ...);
test('nextOccurrences em São Paulo atravessa 31/12 → 01/01 sem pular dia', ...);
test('VerseOfDayService.forDay: mesmo resultado do provider de hoje para 12-25 (Lc 2:11)', ...);
test('DailySync agenda 30 versículos com o texto de cada dia e a sigla', ...);
test('DailySync com lembrete do devocional: 30 lembretes; o de hoje some se já foi lido', ...);
test('DailySync sem permissão não agenda nada; versículo desligado não agenda versículo', ...);
test('DailySync reagenda ao trocar a tradução (texto passa a ser da NBV)', ...);
testWidgets('convite na aba Hoje: Sim pede permissão e some; Agora não desliga e some', ...);
testWidgets('tela Notificações: mudar o horário para 06:30 reagenda; permissão negada mostra o aviso', ...);
testWidgets('toque numa notificação do devocional abre /hoje/devocional', ...);
```
- [ ] **Step 2:** Rodar `flutter test --concurrency=1 test/features/notifications test/features/today`. Esperado: FALHA.
- [ ] **Step 3:** Implementar. O `FakeNotifier` entra no `testOverrides` com a permissão dada por padrão.
- [ ] **Step 4:** Rodar os testes: PASSAM. `flutter analyze`.
- [ ] **Step 5: Commit** `feat: notificações silenciosas do versículo do dia e do devocional` + push.

---

### Task 5: Widget do versículo do dia na tela inicial

**Files:**
- Create: `lib/features/widget/home_widget_port.dart`, `android/app/src/main/kotlin/app/sarca/VerseWidgetProvider.kt`, `android/app/src/main/res/layout/verse_widget.xml`, `android/app/src/main/res/xml/verse_widget_info.xml`, `android/app/src/main/res/drawable/verse_widget_bg.xml`
- Modify: `pubspec.yaml` (`home_widget`), `AndroidManifest.xml` (receptor do widget), `lib/features/notifications/daily_sync.dart` (grava o widget), `lib/app.dart` (toque no widget → `/hoje`), `test/helpers/app_harness.dart`, `lib/l10n/app_pt.arb`, `android/app/src/main/res/values/strings.xml` (nome e descrição do widget)
- Test: `test/features/widget/widget_sync_test.dart`

**Interfaces:**
- Consumes: `VerseOfDayService.forDay`, `DailySync` (Tarefa 4).
- Produces:
  - `abstract class HomeWidgetPort { Future<void> save(Map<String, String> data); Future<void> refresh(); Stream<void> get opened; }` + implementação com `HomeWidget.saveWidgetData`/`HomeWidget.updateWidget(qualifiedAndroidName: 'app.sarca.VerseWidgetProvider')`/`HomeWidget.widgetClicked` + `FakeHomeWidget`.
  - Dados gravados pelo `DailySync` (sempre, mesmo sem permissão de notificação): para os próximos 60 dias, `vod_<AAAA-MM-DD>_text` e `vod_<AAAA-MM-DD>_ref` (`"João 3:16 · BLIVRE"`, referência por extenso com `format` + sigla); e `vod_missing` = "Abra o Sarça para ver o versículo de hoje".
- Kotlin: `VerseWidgetProvider : HomeWidgetProvider` lê a data local de hoje (`SimpleDateFormat("yyyy-MM-dd", Locale.US)`), mostra `vod_<hoje>_text` e `_ref`, ou `vod_missing` se não houver. Fundo Vinho `#2A0D12` com cantos de 24 dp, texto Cinza clara `#FBEEE3`, referência Chama `#FFD27A`. Toque abre o app (`HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("sarca://hoje"))`). `updatePeriodMillis = 3600000` (relê a data a cada hora, então vira o dia em até 1 h mesmo sem abrir o app); `minWidth 250dp`, `minHeight 110dp`, redimensionável; `previewLayout` = o próprio layout; `maxLines` 6 com reticências no fim.

- [ ] **Step 1: Testes que falham**
```dart
test('DailySync grava 60 dias com texto e referência por extenso + sigla', ...);   // '2026-12-25' → Lc 2:11, "Lucas 2:11 · BLIVRE"
test('DailySync grava o widget mesmo com as notificações negadas', ...);
test('trocar a tradução regrava o widget na NBV', ...);
testWidgets('toque no widget abre a aba Hoje', ...);
```
- [ ] **Step 2:** Rodar `flutter test --concurrency=1 test/features/widget`. Esperado: FALHA.
- [ ] **Step 3:** Implementar o lado Dart e o Kotlin. O Kotlin não tem teste automático (a máquina não aguenta os testes do Gradle); ele é conferido pelo dono no celular (Tarefa 8) — por isso a lógica fica toda no Dart e o Kotlin só lê a chave do dia.
- [ ] **Step 4:** Rodar os testes: PASSAM. `flutter analyze`.
- [ ] **Step 5: Commit** `feat: widget do versículo do dia na tela inicial` + push.

---

### Task 6: Compartilhar o versículo como imagem (6 modelos)

**Files:**
- Create: `lib/features/share/share_templates.dart`, `verse_image.dart`, `share_service.dart`, `share_sheet.dart`
- Modify: `pubspec.yaml` (`share_plus`), `lib/features/reader/verse_actions_sheet.dart` ("Compartilhar imagem"), `lib/features/today/verse_of_day_card.dart` (botão "Compartilhar", 56 dp), `test/helpers/app_harness.dart`, `lib/l10n/app_pt.arb`
- Test: `test/features/share/verse_image_test.dart`, `test/features/share/share_flow_test.dart`

**Interfaces:**
- Produces:
  - `class ShareTemplate { String id; String name; Color background; Gradient? gradient; Color text; Color accent; String fontFamily; TextAlign align; }` e `const kShareTemplates` com 6 modelos, nesta ordem: `brasa` (degradê Vinho → `#5A1A22`, texto Cinza clara, referência Chama), `areia` (Cinza clara, texto Vinho, referência Brasa), `sepia` (fundo sépia do leitor, texto marrom escuro), `noite` (preto `#121212`, texto Cinza clara, referência Chama), `chama` (degradê Brasa → Chama, texto Vinho), `simples` (branco, texto `#222222`, referência Vinho). Texto em Atkinson Hyperlegible; marca "Sarça" com o ícone da chama (`assets/brand/`) no rodapé.
  - `double fitFontSize(String text, {required double maxWidth, required double maxHeight, required String fontFamily, double max = 72, double min = 34})`: maior tamanho (passo de 2) em que o `TextPainter` cabe; se nem 34 couber, devolve 34 e o texto é cortado com "…" no fim (a referência nunca é cortada).
  - `class VerseImage extends StatelessWidget` (1080 × 1350 lógicos, `pixelRatio 1`): texto entre aspas, referência por extenso + sigla, marca.
  - `abstract class ShareService { Future<void> shareVerseImage({required String text, required String reference, required ShareTemplate template}); }` + `RealShareService` (desenha `VerseImage` fora da tela com `RenderRepaintBoundary.toImage`, grava PNG no diretório temporário e chama `SharePlus.instance.share(ShareParams(files: [XFile(path)], text: '<referência> — app Sarça'))`) + `FakeShareService`.
  - `share_sheet.dart`: `showShareSheet(context, ref, {text, reference})`: as 6 miniaturas lado a lado (rolagem horizontal), a escolhida em destaque e o botão "Compartilhar". Lembra o último modelo usado (`share.template`).
- O texto é o do bloco tocado no leitor, na tradução da tela; no versículo do dia, o mesmo texto do cartão.

- [ ] **Step 1: Testes que falham**
```dart
test('kShareTemplates tem 6 modelos com ids únicos', ...);
test('fitFontSize: versículo curto (Jo 11:35) usa 72', ...);
test('fitFontSize: Et 8:9 (texto real do banco) cabe nos 6 modelos com ≥ 34', ...);
testWidgets('VerseImage mostra texto, "Lucas 2:11 · BLIVRE" e a marca, sem overflow', ...);
testWidgets('ações do versículo → Compartilhar imagem abre os 6 modelos; Compartilhar chama o serviço com o modelo escolhido', ...);
testWidgets('cartão do versículo do dia tem Compartilhar com o texto do cartão', ...);
testWidgets('o último modelo usado vem selecionado na próxima vez', ...);
```
- [ ] **Step 2:** Rodar `flutter test --concurrency=1 test/features/share`. Esperado: FALHA.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** Rodar os testes: PASSAM. `flutter analyze`.
- [ ] **Step 5: Commit** `feat: versículo como imagem em 6 modelos` + push.

---

### Task 7: Reportar erro

**Files:**
- Create: `lib/core/app_info.dart`, `lib/features/report/report_error.dart`
- Modify: `pubspec.yaml` (`url_launcher`, `package_info_plus`), `AndroidManifest.xml` (`<queries>` com `<intent><action android:name="android.intent.action.SENDTO"/><data android:scheme="mailto"/></intent>`), `lib/features/reader/verse_actions_sheet.dart`, `lib/features/today/devotional_screen.dart`, `lib/l10n/app_pt.arb`
- Test: `test/features/report/report_error_test.dart`

**Interfaces:**
- Produces:
  - `const kSupportEmail = '<e-mail informado pelo dono antes da execução>';`
  - `Uri reportErrorUri({required String where, required String quoted, required String appVersion})`: `mailto:` com assunto `"Sarça — erro em <where>"` e corpo `"Onde: <where>\nTexto: <quoted>\n\nO que está errado?\n\n\n— Sarça <appVersion>"`, com `Uri(scheme: 'mailto', path: kSupportEmail, query: ...)` codificado (acentos e quebras de linha preservados).
  - `Future<void> reportError(BuildContext context, {required String where, required String quoted})`: abre o app de e-mail com `launchUrl`; se nenhum app abrir, mostra um diálogo com o endereço e o botão "Copiar e-mail".
- Onde aparece: ações do versículo ("Reportar erro", `where` = `"João 3:16 (BLIVRE)"`) e o fim do devocional (`where` = `"Devocional de 03/12 — <título>"`, `quoted` = versículo-chave).

- [ ] **Step 1: Testes que falham**
```dart
test('reportErrorUri: destinatário, assunto e corpo com acentos e quebras de linha', ...);
testWidgets('ações do versículo → Reportar erro chama o lançador com a referência e a sigla', ...);
testWidgets('sem app de e-mail: diálogo com o endereço e Copiar e-mail', ...);
testWidgets('devocional tem Reportar erro no fim', ...);
```
- [ ] **Step 2:** Rodar `flutter test --concurrency=1 test/features/report`. Esperado: FALHA.
- [ ] **Step 3:** Implementar. O lançador fica atrás de um provider (`urlLauncherProvider = Provider<Future<bool> Function(Uri)>`) para o teste trocar.
- [ ] **Step 4:** Rodar os testes: PASSAM. `flutter analyze`.
- [ ] **Step 5: Commit** `feat: reportar erro em versículos e devocionais` + push.

---

### Task 8: Verificação final e APK

- [ ] **Step 1:** `flutter test --concurrency=1` (suíte inteira) e `flutter analyze`: tudo passa, sem avisos.
- [ ] **Step 2:** Revisão final do Plano 4 por um revisor novo; corrigir os importantes e rodar a suíte de novo.
- [ ] **Step 3:** `flutter build apk --debug` (a tarefa `validateContent` continua passando), copiar para `C:\appbiblia\apk-teste\Sarca-teste.apk`, `gradlew --stop`.
- [ ] **Step 4: Commit + push.** Roteiro para o dono no celular:
  1. No leitor, tocar em "Ouvir", apagar a tela e ver se continua; pausar pela notificação; trocar a velocidade.
  2. Na aba Hoje, tocar em "Ouvir o devocional".
  3. Aceitar o convite do versículo às 7h; em Eu → Notificações, pôr o horário 2 minutos à frente e esperar a notificação (sem som).
  4. Pôr o widget na tela inicial (segurar na tela → Widgets → Sarça) e tocar nele.
  5. Compartilhar um versículo como imagem no WhatsApp, testando 2 modelos.
  6. Tocar em "Reportar erro" e ver o e-mail montado.
- Observação para o Plano 8 (loja): o serviço em primeiro plano de mídia exige, na Play Console, a declaração do tipo `mediaPlayback` com um vídeo curto mostrando a leitura em voz alta.
