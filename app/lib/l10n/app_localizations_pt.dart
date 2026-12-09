// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'Sarça';

  @override
  String get tabToday => 'Hoje';

  @override
  String get tabBible => 'Bíblia';

  @override
  String get tabPlans => 'Planos';

  @override
  String get tabMe => 'Eu';

  @override
  String get comingSoon => 'Em breve';

  @override
  String get readingSettings => 'Leitura';

  @override
  String get creditsTitle => 'Créditos e licenças';

  @override
  String get fontSize => 'Tamanho da letra';

  @override
  String get background => 'Fundo';

  @override
  String get bgLight => 'Claro';

  @override
  String get bgSepia => 'Sépia';

  @override
  String get bgDarkGray => 'Cinza-escuro';

  @override
  String get bgBlack => 'Preto';

  @override
  String get increaseFont => 'Aumentar letra';

  @override
  String get decreaseFont => 'Diminuir letra';

  @override
  String get previewVerse =>
      'No princípio era a Palavra, e a Palavra estava com Deus, e a Palavra era Deus.';

  @override
  String get previewReference => 'João 1:1';

  @override
  String get oldTestament => 'Antigo Testamento';

  @override
  String get newTestament => 'Novo Testamento';

  @override
  String get chooseBook => 'Livros';

  @override
  String get chooseChapter => 'Escolha o capítulo';

  @override
  String get chooseBookAndChapter => 'Escolher livro e capítulo';

  @override
  String get translation => 'Tradução';

  @override
  String get sideBySide => 'Lado a lado';

  @override
  String get worshipMode => 'Modo culto';

  @override
  String get search => 'Buscar';

  @override
  String get chapterLoadError => 'Não foi possível abrir este capítulo.';

  @override
  String get tryAgain => 'Tentar de novo';

  @override
  String verseSemantics(int number, String text) {
    return 'Versículo $number: $text';
  }

  @override
  String verseRangeSemantics(int start, int end, String text) {
    return 'Versículos $start a $end: $text';
  }

  @override
  String get moreOptions => 'Mais opções';

  @override
  String get searchHint => 'Palavra ou referência (ex.: Jo 3:16)';

  @override
  String searchResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count resultados',
      one: '1 resultado',
      zero: 'Nenhum resultado',
    );
    return '$_temp0';
  }

  @override
  String goTo(String ref) {
    return 'Ir para $ref';
  }

  @override
  String searchTooMany(int count) {
    return 'Mostrando os $count primeiros';
  }

  @override
  String get clearSearch => 'Limpar';

  @override
  String get exitWorship => 'Sair do modo culto';

  @override
  String get previousChapter => 'Capítulo anterior';

  @override
  String get nextChapter => 'Próximo capítulo';

  @override
  String get bibleTranslations => 'Traduções da Bíblia';

  @override
  String get crossRefsTitle => 'Referências cruzadas';

  @override
  String get crossRefsCredit =>
      'Referências cruzadas de OpenBible.info (openbible.info/labs/cross-references), licença Creative Commons Atribuição 4.0 (CC BY 4.0) — https://creativecommons.org/licenses/by/4.0/. O app Sarça mostra só as mais votadas.';

  @override
  String get fontsTitle => 'Fontes';

  @override
  String get fontLicense => 'SIL Open Font License 1.1.';

  @override
  String get packageLicenses => 'Licenças dos componentes do app';

  @override
  String get textChanges => 'Alterações feitas no texto';

  @override
  String get noChanges => 'Nenhuma alteração.';

  @override
  String licenseLabel(String name) {
    return 'Licença: $name';
  }

  @override
  String sourceLabel(String url) {
    return 'Fonte: $url';
  }

  @override
  String get verseNotFound => 'Este versículo não existe nesta tradução.';

  @override
  String get searchError => 'Não foi possível buscar agora.';

  @override
  String get colorYellow => 'Amarelo';

  @override
  String get colorGreen => 'Verde';

  @override
  String get colorBlue => 'Azul';

  @override
  String get colorPink => 'Rosa';

  @override
  String get colorOrange => 'Laranja';

  @override
  String get colorPurple => 'Lilás';

  @override
  String get removeHighlight => 'Remover destaque';

  @override
  String get addNote => 'Anotar';

  @override
  String get editNote => 'Editar anotação';

  @override
  String get deleteNote => 'Excluir';

  @override
  String get notePlaceholder => 'Escreva sua anotação';

  @override
  String get save => 'Salvar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get favorite => 'Favoritar';

  @override
  String get unfavorite => 'Remover dos favoritos';

  @override
  String get copyVerse => 'Copiar';

  @override
  String get copied => 'Versículo copiado';

  @override
  String get hasNoteSemantics => 'com anotação';

  @override
  String get favoriteSemantics => 'favorito';

  @override
  String get markChapterDone => 'Concluí este capítulo';

  @override
  String get chapterDone => 'Capítulo lido';

  @override
  String achievementUnlocked(String title) {
    return 'Conquista: $title';
  }

  @override
  String get readSemantics => 'lido';

  @override
  String get achFirstChapter => 'Primeiro capítulo';

  @override
  String get achStreak7 => '7 dias seguidos';

  @override
  String get achStreak30 => '30 dias seguidos';

  @override
  String get achGospels => 'Os quatro Evangelhos';

  @override
  String get achPsalms => 'Todos os Salmos';

  @override
  String get achNewTestament => 'Novo Testamento completo';

  @override
  String get achWholeBible => 'A Bíblia inteira';

  @override
  String get myProgress => 'Meu progresso';

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias seguidos',
      one: '1 dia seguido',
      zero: 'Nenhum dia seguido',
    );
    return '$_temp0';
  }

  @override
  String bestStreak(int count) {
    return 'Melhor sequência: $count';
  }

  @override
  String get graceUsed => 'Dia de graça usado esta semana';

  @override
  String get graceExplain =>
      'Se um dia passar sem leitura, a sequência não se perde: cada semana tem um dia de graça automático.';

  @override
  String percentRead(String percent) {
    return '$percent% da Bíblia';
  }

  @override
  String chaptersRead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count capítulos lidos',
      one: '1 capítulo lido',
      zero: 'Nenhum capítulo lido',
    );
    return '$_temp0';
  }

  @override
  String get achievementsTitle => 'Conquistas';

  @override
  String get achievementDone => 'conquistada';

  @override
  String get achievementLocked => 'bloqueada';

  @override
  String get achFirstChapterDesc => 'Conclua o seu primeiro capítulo.';

  @override
  String get achStreak7Desc => 'Leia 7 dias seguidos.';

  @override
  String get achStreak30Desc => 'Leia 30 dias seguidos.';

  @override
  String get achGospelsDesc => 'Leia Mateus, Marcos, Lucas e João inteiros.';

  @override
  String get achPsalmsDesc => 'Leia os 150 Salmos.';

  @override
  String get achNewTestamentDesc => 'Leia de Mateus a Apocalipse.';

  @override
  String get achWholeBibleDesc => 'Leia todos os 1.189 capítulos.';

  @override
  String get highlightsTitle => 'Destaques';

  @override
  String get notesTitle => 'Anotações';

  @override
  String get favoritesTitle => 'Favoritos';

  @override
  String get emptyMarks =>
      'Nada por aqui ainda. No leitor, toque num versículo para destacar, anotar ou favoritar.';

  @override
  String get groupLaw => 'Lei';

  @override
  String get groupHistory => 'Históricos';

  @override
  String get groupPoetry => 'Poéticos';

  @override
  String get groupMajorProphets => 'Profetas maiores';

  @override
  String get groupMinorProphets => 'Profetas menores';

  @override
  String get groupGospels => 'Evangelhos';

  @override
  String get groupActs => 'Atos';

  @override
  String get groupPaul => 'Cartas de Paulo';

  @override
  String get groupGeneral => 'Cartas gerais';

  @override
  String get groupRevelation => 'Apocalipse';

  @override
  String get back => 'Voltar';

  @override
  String get backToReading => 'Voltar à leitura';

  @override
  String get discardNoteTitle => 'Descartar a anotação?';

  @override
  String get discardNoteBody => 'O texto que você escreveu será perdido.';

  @override
  String get keepEditing => 'Continuar editando';

  @override
  String get discard => 'Descartar';

  @override
  String get saveError => 'Não foi possível salvar. Tente de novo.';

  @override
  String get goodMorning => 'Bom dia';

  @override
  String get goodAfternoon => 'Boa tarde';

  @override
  String get goodEvening => 'Boa noite';

  @override
  String get verseOfDay => 'Versículo do dia';

  @override
  String get devotionalOfDay => 'Devocional de hoje';

  @override
  String get readNow => 'Ler';

  @override
  String get readToday => 'Lido hoje';

  @override
  String get devotionalComingSoon =>
      'O devocional de hoje chega na próxima atualização.';

  @override
  String get currentPlan => 'Plano atual';

  @override
  String planDayOf(int day, int total) {
    return 'Dia $day de $total';
  }

  @override
  String readPlanDay(int day) {
    return 'Ler o dia $day';
  }

  @override
  String get choosePlan => 'Escolha um plano de leitura';

  @override
  String get choosePlanHint => 'Ler a Bíblia aos poucos, um dia de cada vez.';

  @override
  String continueReading(String ref) {
    return 'Continuar leitura: $ref';
  }

  @override
  String get application => 'Aplicação';

  @override
  String get prayer => 'Oração';

  @override
  String get markDevotionalDone => 'Concluí o devocional';

  @override
  String get devotionalDone => 'Devocional lido';

  @override
  String get planFinishedShort => 'Plano concluído';

  @override
  String get planBibleYear => 'Bíblia em 1 ano';

  @override
  String get planNewTestament90 => 'Novo Testamento em 90 dias';

  @override
  String get planPsalmsProverbs31 => 'Salmos e Provérbios em 31 dias';

  @override
  String get planGospels30 => 'Evangelhos em 30 dias';

  @override
  String get planBibleYearDesc =>
      'De Gênesis a Apocalipse, de 3 a 4 capítulos por dia.';

  @override
  String get planNewTestament90Desc =>
      'De Mateus a Apocalipse, cerca de 3 capítulos por dia.';

  @override
  String get planPsalmsProverbs31Desc =>
      'Um capítulo de Provérbios e alguns Salmos por dia, em um mês.';

  @override
  String get planGospels30Desc =>
      'A vida de Jesus em Mateus, Marcos, Lucas e João, 3 capítulos por dia.';

  @override
  String planDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias',
      one: '1 dia',
    );
    return '$_temp0';
  }

  @override
  String get startToday => 'Começar hoje';

  @override
  String planProgress(int day, int total, int percent) {
    return 'Dia $day de $total · $percent% concluído';
  }

  @override
  String get leavePlan => 'Sair do plano';

  @override
  String get leavePlanConfirm => 'Sair deste plano?';

  @override
  String get leavePlanKeeps =>
      'Seu progresso de leitura nos capítulos continua salvo.';

  @override
  String markPlanDayDone(int day) {
    return 'Concluí o dia $day';
  }

  @override
  String get planDayDone => 'Dia concluído';

  @override
  String get planFinished => 'Plano concluído! 🎉';

  @override
  String dayN(int day) {
    return 'Dia $day';
  }

  @override
  String get undoPlanDayConfirm => 'Desfazer este dia?';

  @override
  String get undoPlanDayKeeps => 'Os capítulos continuam marcados como lidos.';

  @override
  String get undo => 'Desfazer';

  @override
  String get listenChapter => 'Ouvir este capítulo';

  @override
  String get pauseVoice => 'Pausar';

  @override
  String get resumeVoice => 'Continuar';

  @override
  String get stopVoice => 'Parar';

  @override
  String get voiceSpeed => 'Velocidade da voz';

  @override
  String get voice => 'Voz';

  @override
  String get voiceDefault => 'Voz padrão do celular';

  @override
  String get voiceNeedsInternet => 'precisa de internet';

  @override
  String get listenSection => 'Leitura em voz alta';

  @override
  String get noVoiceTitle => 'Seu celular ainda não tem a voz em português';

  @override
  String get noVoiceBody =>
      'Para ouvir a Bíblia, instale a voz em português nos ajustes de voz do Android (Serviços de fala do Google → Instalar dados de voz → Português).';

  @override
  String get noVoiceBodyIos =>
      'Para ouvir a Bíblia, baixe uma voz em português nos Ajustes do iPhone: Acessibilidade → Conteúdo Falado → Vozes → Português.';

  @override
  String get openVoiceSettings => 'Abrir ajustes de voz';

  @override
  String get close => 'Fechar';

  @override
  String get listen => 'Ouvir';

  @override
  String get notifications => 'Notificações';

  @override
  String get verseChannel => 'Versículo do dia';

  @override
  String get devotionalChannel => 'Lembrete do devocional';

  @override
  String get devotionalReminderFallback => 'Seu momento com Deus hoje';

  @override
  String get shareImage => 'Compartilhar imagem';

  @override
  String get share => 'Compartilhar';

  @override
  String get reportError => 'Reportar erro';

  @override
  String get noEmailApp => 'Nenhum app de e-mail abriu. Escreva para:';

  @override
  String get copyEmail => 'Copiar e-mail';

  @override
  String get emailCopied => 'E-mail copiado';

  @override
  String get shareError => 'Não foi possível compartilhar. Tente de novo.';

  @override
  String get widgetMissing => 'Abra o Sarça para ver o versículo de hoje';

  @override
  String atTime(String time) {
    return 'Às $time';
  }

  @override
  String get changeTime => 'Toque para mudar o horário';

  @override
  String get notificationsBlocked =>
      'As notificações estão bloqueadas neste celular';

  @override
  String get openSettings => 'Abrir ajustes';

  @override
  String get inviteVerseNotif => 'Receber o versículo do dia às 7h?';

  @override
  String get yes => 'Sim';

  @override
  String get notNow => 'Agora não';

  @override
  String get listenDevotional => 'Ouvir o devocional de hoje';

  @override
  String listenTo(String ref) {
    return 'Ouvir $ref';
  }

  @override
  String get supporterTitle => 'Seja Apoiador';

  @override
  String get supporterIntro =>
      'Tudo o que é essencial continua grátis para sempre. Como Apoiador, você ganha extras novos.';

  @override
  String get supporterHelps => 'Você ajuda a manter o app sem propaganda.';

  @override
  String get extraSpurgeon => 'Manhã e Noite com Spurgeon';

  @override
  String get extraSpurgeonHint =>
      '732 leituras clássicas, uma de manhã e outra à noite';

  @override
  String get extraStudy => 'Estudo do versículo';

  @override
  String get extraStudyHint => 'Referências cruzadas e notas de contexto';

  @override
  String get extraTopicalPlans => 'Planos por tema';

  @override
  String get extraTopicalPlansHint =>
      '20 planos: ansiedade, luto, casamento e mais';

  @override
  String get extraPrayerJournal => 'Diário de oração';

  @override
  String get extraPrayerJournalHint =>
      'Pedidos, lembrete para orar e \"Deus respondeu ✅\"';

  @override
  String get extraPremiumImages => 'Imagens e widget premium';

  @override
  String get extraPremiumImagesHint =>
      '34 modelos de imagem a mais e temas para o widget';

  @override
  String get extraThemes => 'Cores do app e selo';

  @override
  String get extraThemesHint => 'Temas de cor e o selo de Apoiador';

  @override
  String get planMonthly => 'Mensal';

  @override
  String get planAnnual => 'Anual';

  @override
  String get planLifetime => 'Vitalício';

  @override
  String planMonthlyPer(String price) {
    return '$price por mês';
  }

  @override
  String planAnnualPer(String price) {
    return '$price por ano';
  }

  @override
  String planLifetimePer(String price) {
    return '$price uma vez só';
  }

  @override
  String get bestPrice => 'Melhor preço';

  @override
  String get freeTrial7 => '7 dias grátis';

  @override
  String get subscribe => 'Assinar';

  @override
  String get restorePurchase => 'Restaurar compra';

  @override
  String get cancelAnytime =>
      'Cancele quando quiser na Play Store, em Assinaturas.';

  @override
  String get cancelAnytimeIos =>
      'Cancele quando quiser nos Ajustes do iPhone, em Assinaturas.';

  @override
  String get autoRenewNote =>
      'A assinatura renova sozinha no fim de cada período, a menos que seja cancelada até 24 horas antes. O vitalício é pago uma vez só.';

  @override
  String get extraPremiumImagesIos => 'Imagens premium';

  @override
  String get extraPremiumImagesIosHint =>
      '34 modelos de imagem a mais para compartilhar';

  @override
  String get storeUnavailable =>
      'Não foi possível falar com a loja agora. Verifique a internet e tente de novo.';

  @override
  String get purchasePending =>
      'Pagamento em processamento. Os extras abrem quando a loja confirmar.';

  @override
  String get purchaseFailed =>
      'Não foi possível concluir a compra. Se houve cobrança, toque em \"Restaurar compra\".';

  @override
  String get thanksSupporter => 'Obrigado por apoiar o Sarça!';

  @override
  String get restoreNone => 'Nenhuma compra encontrada nesta conta Google.';

  @override
  String get restoreDone => 'Compra restaurada. Obrigado por apoiar o Sarça!';

  @override
  String get supporterInviteTitle => 'Conheça o Apoiador';

  @override
  String get supporterInviteBody =>
      'Extras novos para quem quer ajudar a manter o Sarça sem propaganda.';

  @override
  String get supporterInviteOpen => 'Conhecer';

  @override
  String get subscriptionTitle => 'Assinatura';

  @override
  String get supporterBadge => 'Apoiador';

  @override
  String get supporterOnly => 'Extra do Apoiador';

  @override
  String get subNone => 'Você ainda não é Apoiador';

  @override
  String subRenews(String date) {
    return 'Apoiador ativo · renova em $date';
  }

  @override
  String subEnds(String date) {
    return 'Apoiador ativo · termina em $date, sem renovar';
  }

  @override
  String subTrial(String date) {
    return 'Teste grátis · termina em $date';
  }

  @override
  String get subLifetime => 'Apoiador vitalício · obrigado!';

  @override
  String get subManage => 'Gerenciar ou cancelar';

  @override
  String get subKnow => 'Conhecer o Apoiador';

  @override
  String get subFreeStays =>
      'Tudo o que é grátis continua grátis, assinando ou não. Se cancelar, nada seu é apagado.';

  @override
  String get supporterChannel => 'Assinatura';

  @override
  String get trialEndingTitle => 'Seu teste termina em 2 dias';

  @override
  String get trialEndingBody => 'Toque para ver ou cancelar sua assinatura.';

  @override
  String get spurgeonMorning => 'Manhã';

  @override
  String get spurgeonEvening => 'Noite';

  @override
  String get spurgeonNotes => 'Notas';

  @override
  String get spurgeonCardHint => 'Leituras clássicas de C. H. Spurgeon (1865)';

  @override
  String get shareVerse => 'Compartilhar versículo';

  @override
  String get studyVerse => 'Estudar este versículo';

  @override
  String get studyContext => 'Contexto';

  @override
  String get studySeeAlso => 'Veja também';

  @override
  String get studyNoRefs => 'Nenhuma referência para este versículo.';

  @override
  String get seeMore => 'Ver mais';

  @override
  String get topicalPlansTitle => 'Planos por tema';

  @override
  String get openInReader => 'Abrir no leitor';

  @override
  String get planNotFound => 'Plano não encontrado.';

  @override
  String get prayerPraying => 'Orando';

  @override
  String get prayerAnswered => 'Respondidos';

  @override
  String get prayerNew => 'Novo pedido';

  @override
  String get prayerEdit => 'Editar pedido';

  @override
  String get prayerTitleLabel => 'Pedido';

  @override
  String get prayerTitleRequired => 'Escreva o pedido.';

  @override
  String get prayerBodyLabel => 'Detalhes (opcional)';

  @override
  String get prayerGodAnswered => 'Deus respondeu ✅';

  @override
  String get prayerAnswerNoteLabel => 'Como Deus respondeu? (opcional)';

  @override
  String prayerAnsweredOn(String date) {
    return 'Respondido em $date';
  }

  @override
  String get prayerBackToPraying => 'Voltar para Orando';

  @override
  String get prayerDelete => 'Apagar pedido';

  @override
  String get prayerDeleteConfirm => 'Apagar este pedido?';

  @override
  String get delete => 'Apagar';

  @override
  String get prayerEmptyPraying =>
      'Nenhum pedido ainda. Toque em \"Novo pedido\" para começar.';

  @override
  String get prayerEmptyAnswered =>
      'Quando Deus responder, marque o pedido e ele aparece aqui.';

  @override
  String get prayerLocked =>
      'Seus pedidos estão guardados. Volte a ser Apoiador para editar.';

  @override
  String get prayerBeSupporterAgain => 'Voltar a ser Apoiador';

  @override
  String get prayerOnlyHere => 'Seus pedidos ficam só neste aparelho.';

  @override
  String get prayerReminder => 'Lembrete para orar';

  @override
  String get prayerReminderTitle => 'Hora de orar';

  @override
  String get prayerReminderBody => 'Seus pedidos estão no diário de oração.';

  @override
  String get prayerChannel => 'Lembrete de oração';

  @override
  String get appearanceTitle => 'Aparência';

  @override
  String get appearanceAppColors => 'Cores do app';

  @override
  String get appearanceWidget => 'Widget da tela inicial';

  @override
  String get appearanceWidgetHint =>
      'Cores do versículo do dia na tela inicial do celular.';

  @override
  String get accountTitle => 'Conta';

  @override
  String get accountSubtitleOut => 'Guarde seu progresso na nuvem';

  @override
  String get accountWhatGoes =>
      'Vão para a nuvem do Sarça: seus destaques, notas, favoritos, capítulos lidos, planos e a sequência de dias.';

  @override
  String get accountPrayerStays =>
      'Seu diário de oração nunca sai deste aparelho.';

  @override
  String get accountSignIn => 'Entrar';

  @override
  String get accountSyncNow => 'Sincronizar agora';

  @override
  String get accountSyncing => 'Sincronizando…';

  @override
  String get accountSyncedNow => 'Sincronizado agora';

  @override
  String accountSyncedAt(String time) {
    return 'Sincronizado às $time';
  }

  @override
  String get accountSyncError => 'Não foi possível sincronizar agora';

  @override
  String get accountSignOut => 'Sair';

  @override
  String get accountSignedOut =>
      'Você saiu. O que está neste aparelho continua aqui.';

  @override
  String get accountDelete => 'Excluir conta';

  @override
  String get accountDeleteBody =>
      'Isso apaga seus dados da nuvem do Sarça. O que está neste aparelho continua aqui.';

  @override
  String get accountDeleted =>
      'Conta excluída. O que está neste aparelho continua aqui.';

  @override
  String get accountDeleteFailed =>
      'Não foi possível excluir agora. Tente de novo com internet.';

  @override
  String get consentTitle => 'Proteja seu progresso';

  @override
  String get consentOtherAccount =>
      'Se você entrar com outra conta, o que está neste aparelho também vai para ela.';

  @override
  String get consentPrivacy => 'Política de privacidade';

  @override
  String get consentGoogle => 'Concordo e entrar com o Google';

  @override
  String get consentNotNow => 'Agora não';

  @override
  String get authOffline => 'Sem internet agora. Tente de novo daqui a pouco.';

  @override
  String get consentApple => 'Concordo e entrar com a Apple';

  @override
  String get consentEmail => 'Concordo e entrar com e-mail';

  @override
  String get emailTitle => 'Entrar com e-mail';

  @override
  String get emailLabel => 'Seu e-mail';

  @override
  String get emailSend => 'Enviar código';

  @override
  String get emailInvalid => 'Confira o e-mail';

  @override
  String emailCodeSent(String email) {
    return 'Mandamos um código de 6 dígitos para $email. Ele vale por 10 minutos.';
  }

  @override
  String get emailSpamHint => 'Não chegou? Olhe também a pasta de spam.';

  @override
  String get emailCodeLabel => 'Código de 6 dígitos';

  @override
  String get emailWrongCode => 'Código errado ou vencido';

  @override
  String get emailResend => 'Reenviar código';

  @override
  String emailResendIn(int seconds) {
    return 'Reenviar código em $seconds s';
  }

  @override
  String get emailOther => 'Usar outro e-mail';

  @override
  String get protectBody =>
      'Entre numa conta e seus destaques, notas e sequência ficam guardados, mesmo se você trocar de celular.';

  @override
  String get protectButton => 'Proteger';

  @override
  String get termsOfUse => 'Termos de uso';

  @override
  String get accountConsentNeeded =>
      'Para guardar seu progresso na nuvem, confirme que você concorda.';

  @override
  String get accountConsentAgree => 'Concordo e guardar na nuvem';

  @override
  String get authFailed =>
      'Não foi possível entrar agora. Tente de novo daqui a pouco.';

  @override
  String get studyLoadError => 'Não foi possível carregar o estudo agora.';

  @override
  String get welcomeTitle => 'Bem-vindo ao Sarça';

  @override
  String get welcomeFontText =>
      'Escolha o tamanho da letra que fica bom para você. Dá para mudar depois em Eu → Leitura.';

  @override
  String get welcomeFontSample =>
      'O SENHOR é meu pastor, nada me faltará. (Salmos 23:1)';

  @override
  String get welcomeSkip => 'Pular';

  @override
  String get welcomeContinue => 'Continuar';

  @override
  String get welcomeVerseTitle => 'Um versículo por dia';

  @override
  String get welcomeVerseText =>
      'Receba um versículo de manhã, com aviso silencioso. Você muda o horário quando quiser.';

  @override
  String get welcomeVerseYes => 'Quero receber';

  @override
  String get welcomeVerseNo => 'Agora não';

  @override
  String get welcomeAccountTitle => 'Guarde seu progresso';

  @override
  String get welcomeAccountText =>
      'Entre com sua conta para não perder nada se trocar de celular. É opcional: o app funciona inteiro sem conta.';

  @override
  String get welcomeSignIn => 'Entrar';

  @override
  String get welcomeStart => 'Começar sem conta';

  @override
  String welcomeStepOf(int step, int total) {
    return 'Passo $step de $total';
  }

  @override
  String get worshipShortcutHint =>
      'Tela acesa e letra grande para acompanhar na igreja';
}
