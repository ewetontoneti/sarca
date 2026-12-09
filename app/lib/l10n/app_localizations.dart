import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('pt')];

  /// No description provided for @appTitle.
  ///
  /// In pt, this message translates to:
  /// **'Sarça'**
  String get appTitle;

  /// No description provided for @tabToday.
  ///
  /// In pt, this message translates to:
  /// **'Hoje'**
  String get tabToday;

  /// No description provided for @tabBible.
  ///
  /// In pt, this message translates to:
  /// **'Bíblia'**
  String get tabBible;

  /// No description provided for @tabPlans.
  ///
  /// In pt, this message translates to:
  /// **'Planos'**
  String get tabPlans;

  /// No description provided for @tabMe.
  ///
  /// In pt, this message translates to:
  /// **'Eu'**
  String get tabMe;

  /// No description provided for @comingSoon.
  ///
  /// In pt, this message translates to:
  /// **'Em breve'**
  String get comingSoon;

  /// No description provided for @readingSettings.
  ///
  /// In pt, this message translates to:
  /// **'Leitura'**
  String get readingSettings;

  /// No description provided for @creditsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Créditos e licenças'**
  String get creditsTitle;

  /// No description provided for @fontSize.
  ///
  /// In pt, this message translates to:
  /// **'Tamanho da letra'**
  String get fontSize;

  /// No description provided for @background.
  ///
  /// In pt, this message translates to:
  /// **'Fundo'**
  String get background;

  /// No description provided for @bgLight.
  ///
  /// In pt, this message translates to:
  /// **'Claro'**
  String get bgLight;

  /// No description provided for @bgSepia.
  ///
  /// In pt, this message translates to:
  /// **'Sépia'**
  String get bgSepia;

  /// No description provided for @bgDarkGray.
  ///
  /// In pt, this message translates to:
  /// **'Cinza-escuro'**
  String get bgDarkGray;

  /// No description provided for @bgBlack.
  ///
  /// In pt, this message translates to:
  /// **'Preto'**
  String get bgBlack;

  /// No description provided for @increaseFont.
  ///
  /// In pt, this message translates to:
  /// **'Aumentar letra'**
  String get increaseFont;

  /// No description provided for @decreaseFont.
  ///
  /// In pt, this message translates to:
  /// **'Diminuir letra'**
  String get decreaseFont;

  /// No description provided for @previewVerse.
  ///
  /// In pt, this message translates to:
  /// **'No princípio era a Palavra, e a Palavra estava com Deus, e a Palavra era Deus.'**
  String get previewVerse;

  /// No description provided for @previewReference.
  ///
  /// In pt, this message translates to:
  /// **'João 1:1'**
  String get previewReference;

  /// No description provided for @oldTestament.
  ///
  /// In pt, this message translates to:
  /// **'Antigo Testamento'**
  String get oldTestament;

  /// No description provided for @newTestament.
  ///
  /// In pt, this message translates to:
  /// **'Novo Testamento'**
  String get newTestament;

  /// No description provided for @chooseBook.
  ///
  /// In pt, this message translates to:
  /// **'Livros'**
  String get chooseBook;

  /// No description provided for @chooseChapter.
  ///
  /// In pt, this message translates to:
  /// **'Escolha o capítulo'**
  String get chooseChapter;

  /// No description provided for @chooseBookAndChapter.
  ///
  /// In pt, this message translates to:
  /// **'Escolher livro e capítulo'**
  String get chooseBookAndChapter;

  /// No description provided for @translation.
  ///
  /// In pt, this message translates to:
  /// **'Tradução'**
  String get translation;

  /// No description provided for @sideBySide.
  ///
  /// In pt, this message translates to:
  /// **'Lado a lado'**
  String get sideBySide;

  /// No description provided for @worshipMode.
  ///
  /// In pt, this message translates to:
  /// **'Modo culto'**
  String get worshipMode;

  /// No description provided for @search.
  ///
  /// In pt, this message translates to:
  /// **'Buscar'**
  String get search;

  /// No description provided for @chapterLoadError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível abrir este capítulo.'**
  String get chapterLoadError;

  /// No description provided for @tryAgain.
  ///
  /// In pt, this message translates to:
  /// **'Tentar de novo'**
  String get tryAgain;

  /// No description provided for @verseSemantics.
  ///
  /// In pt, this message translates to:
  /// **'Versículo {number}: {text}'**
  String verseSemantics(int number, String text);

  /// No description provided for @verseRangeSemantics.
  ///
  /// In pt, this message translates to:
  /// **'Versículos {start} a {end}: {text}'**
  String verseRangeSemantics(int start, int end, String text);

  /// No description provided for @moreOptions.
  ///
  /// In pt, this message translates to:
  /// **'Mais opções'**
  String get moreOptions;

  /// No description provided for @searchHint.
  ///
  /// In pt, this message translates to:
  /// **'Palavra ou referência (ex.: Jo 3:16)'**
  String get searchHint;

  /// No description provided for @searchResults.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =0{Nenhum resultado} =1{1 resultado} other{{count} resultados}}'**
  String searchResults(int count);

  /// No description provided for @goTo.
  ///
  /// In pt, this message translates to:
  /// **'Ir para {ref}'**
  String goTo(String ref);

  /// No description provided for @searchTooMany.
  ///
  /// In pt, this message translates to:
  /// **'Mostrando os {count} primeiros'**
  String searchTooMany(int count);

  /// No description provided for @clearSearch.
  ///
  /// In pt, this message translates to:
  /// **'Limpar'**
  String get clearSearch;

  /// No description provided for @exitWorship.
  ///
  /// In pt, this message translates to:
  /// **'Sair do modo culto'**
  String get exitWorship;

  /// No description provided for @previousChapter.
  ///
  /// In pt, this message translates to:
  /// **'Capítulo anterior'**
  String get previousChapter;

  /// No description provided for @nextChapter.
  ///
  /// In pt, this message translates to:
  /// **'Próximo capítulo'**
  String get nextChapter;

  /// No description provided for @bibleTranslations.
  ///
  /// In pt, this message translates to:
  /// **'Traduções da Bíblia'**
  String get bibleTranslations;

  /// No description provided for @crossRefsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Referências cruzadas'**
  String get crossRefsTitle;

  /// No description provided for @crossRefsCredit.
  ///
  /// In pt, this message translates to:
  /// **'Referências cruzadas de OpenBible.info (openbible.info/labs/cross-references), licença Creative Commons Atribuição 4.0 (CC BY 4.0) — https://creativecommons.org/licenses/by/4.0/. O app Sarça mostra só as mais votadas.'**
  String get crossRefsCredit;

  /// No description provided for @fontsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Fontes'**
  String get fontsTitle;

  /// No description provided for @fontLicense.
  ///
  /// In pt, this message translates to:
  /// **'SIL Open Font License 1.1.'**
  String get fontLicense;

  /// No description provided for @packageLicenses.
  ///
  /// In pt, this message translates to:
  /// **'Licenças dos componentes do app'**
  String get packageLicenses;

  /// No description provided for @textChanges.
  ///
  /// In pt, this message translates to:
  /// **'Alterações feitas no texto'**
  String get textChanges;

  /// No description provided for @noChanges.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma alteração.'**
  String get noChanges;

  /// No description provided for @licenseLabel.
  ///
  /// In pt, this message translates to:
  /// **'Licença: {name}'**
  String licenseLabel(String name);

  /// No description provided for @sourceLabel.
  ///
  /// In pt, this message translates to:
  /// **'Fonte: {url}'**
  String sourceLabel(String url);

  /// No description provided for @verseNotFound.
  ///
  /// In pt, this message translates to:
  /// **'Este versículo não existe nesta tradução.'**
  String get verseNotFound;

  /// No description provided for @searchError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível buscar agora.'**
  String get searchError;

  /// No description provided for @colorYellow.
  ///
  /// In pt, this message translates to:
  /// **'Amarelo'**
  String get colorYellow;

  /// No description provided for @colorGreen.
  ///
  /// In pt, this message translates to:
  /// **'Verde'**
  String get colorGreen;

  /// No description provided for @colorBlue.
  ///
  /// In pt, this message translates to:
  /// **'Azul'**
  String get colorBlue;

  /// No description provided for @colorPink.
  ///
  /// In pt, this message translates to:
  /// **'Rosa'**
  String get colorPink;

  /// No description provided for @colorOrange.
  ///
  /// In pt, this message translates to:
  /// **'Laranja'**
  String get colorOrange;

  /// No description provided for @colorPurple.
  ///
  /// In pt, this message translates to:
  /// **'Lilás'**
  String get colorPurple;

  /// No description provided for @removeHighlight.
  ///
  /// In pt, this message translates to:
  /// **'Remover destaque'**
  String get removeHighlight;

  /// No description provided for @addNote.
  ///
  /// In pt, this message translates to:
  /// **'Anotar'**
  String get addNote;

  /// No description provided for @editNote.
  ///
  /// In pt, this message translates to:
  /// **'Editar anotação'**
  String get editNote;

  /// No description provided for @deleteNote.
  ///
  /// In pt, this message translates to:
  /// **'Excluir'**
  String get deleteNote;

  /// No description provided for @notePlaceholder.
  ///
  /// In pt, this message translates to:
  /// **'Escreva sua anotação'**
  String get notePlaceholder;

  /// No description provided for @save.
  ///
  /// In pt, this message translates to:
  /// **'Salvar'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get cancel;

  /// No description provided for @favorite.
  ///
  /// In pt, this message translates to:
  /// **'Favoritar'**
  String get favorite;

  /// No description provided for @unfavorite.
  ///
  /// In pt, this message translates to:
  /// **'Remover dos favoritos'**
  String get unfavorite;

  /// No description provided for @copyVerse.
  ///
  /// In pt, this message translates to:
  /// **'Copiar'**
  String get copyVerse;

  /// No description provided for @copied.
  ///
  /// In pt, this message translates to:
  /// **'Versículo copiado'**
  String get copied;

  /// No description provided for @hasNoteSemantics.
  ///
  /// In pt, this message translates to:
  /// **'com anotação'**
  String get hasNoteSemantics;

  /// No description provided for @favoriteSemantics.
  ///
  /// In pt, this message translates to:
  /// **'favorito'**
  String get favoriteSemantics;

  /// No description provided for @markChapterDone.
  ///
  /// In pt, this message translates to:
  /// **'Concluí este capítulo'**
  String get markChapterDone;

  /// No description provided for @chapterDone.
  ///
  /// In pt, this message translates to:
  /// **'Capítulo lido'**
  String get chapterDone;

  /// No description provided for @achievementUnlocked.
  ///
  /// In pt, this message translates to:
  /// **'Conquista: {title}'**
  String achievementUnlocked(String title);

  /// No description provided for @readSemantics.
  ///
  /// In pt, this message translates to:
  /// **'lido'**
  String get readSemantics;

  /// No description provided for @achFirstChapter.
  ///
  /// In pt, this message translates to:
  /// **'Primeiro capítulo'**
  String get achFirstChapter;

  /// No description provided for @achStreak7.
  ///
  /// In pt, this message translates to:
  /// **'7 dias seguidos'**
  String get achStreak7;

  /// No description provided for @achStreak30.
  ///
  /// In pt, this message translates to:
  /// **'30 dias seguidos'**
  String get achStreak30;

  /// No description provided for @achGospels.
  ///
  /// In pt, this message translates to:
  /// **'Os quatro Evangelhos'**
  String get achGospels;

  /// No description provided for @achPsalms.
  ///
  /// In pt, this message translates to:
  /// **'Todos os Salmos'**
  String get achPsalms;

  /// No description provided for @achNewTestament.
  ///
  /// In pt, this message translates to:
  /// **'Novo Testamento completo'**
  String get achNewTestament;

  /// No description provided for @achWholeBible.
  ///
  /// In pt, this message translates to:
  /// **'A Bíblia inteira'**
  String get achWholeBible;

  /// No description provided for @myProgress.
  ///
  /// In pt, this message translates to:
  /// **'Meu progresso'**
  String get myProgress;

  /// No description provided for @streakDays.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =0{Nenhum dia seguido} =1{1 dia seguido} other{{count} dias seguidos}}'**
  String streakDays(int count);

  /// No description provided for @bestStreak.
  ///
  /// In pt, this message translates to:
  /// **'Melhor sequência: {count}'**
  String bestStreak(int count);

  /// No description provided for @graceUsed.
  ///
  /// In pt, this message translates to:
  /// **'Dia de graça usado esta semana'**
  String get graceUsed;

  /// No description provided for @graceExplain.
  ///
  /// In pt, this message translates to:
  /// **'Se um dia passar sem leitura, a sequência não se perde: cada semana tem um dia de graça automático.'**
  String get graceExplain;

  /// No description provided for @percentRead.
  ///
  /// In pt, this message translates to:
  /// **'{percent}% da Bíblia'**
  String percentRead(String percent);

  /// No description provided for @chaptersRead.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =0{Nenhum capítulo lido} =1{1 capítulo lido} other{{count} capítulos lidos}}'**
  String chaptersRead(int count);

  /// No description provided for @achievementsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Conquistas'**
  String get achievementsTitle;

  /// No description provided for @achievementDone.
  ///
  /// In pt, this message translates to:
  /// **'conquistada'**
  String get achievementDone;

  /// No description provided for @achievementLocked.
  ///
  /// In pt, this message translates to:
  /// **'bloqueada'**
  String get achievementLocked;

  /// No description provided for @achFirstChapterDesc.
  ///
  /// In pt, this message translates to:
  /// **'Conclua o seu primeiro capítulo.'**
  String get achFirstChapterDesc;

  /// No description provided for @achStreak7Desc.
  ///
  /// In pt, this message translates to:
  /// **'Leia 7 dias seguidos.'**
  String get achStreak7Desc;

  /// No description provided for @achStreak30Desc.
  ///
  /// In pt, this message translates to:
  /// **'Leia 30 dias seguidos.'**
  String get achStreak30Desc;

  /// No description provided for @achGospelsDesc.
  ///
  /// In pt, this message translates to:
  /// **'Leia Mateus, Marcos, Lucas e João inteiros.'**
  String get achGospelsDesc;

  /// No description provided for @achPsalmsDesc.
  ///
  /// In pt, this message translates to:
  /// **'Leia os 150 Salmos.'**
  String get achPsalmsDesc;

  /// No description provided for @achNewTestamentDesc.
  ///
  /// In pt, this message translates to:
  /// **'Leia de Mateus a Apocalipse.'**
  String get achNewTestamentDesc;

  /// No description provided for @achWholeBibleDesc.
  ///
  /// In pt, this message translates to:
  /// **'Leia todos os 1.189 capítulos.'**
  String get achWholeBibleDesc;

  /// No description provided for @highlightsTitle.
  ///
  /// In pt, this message translates to:
  /// **'Destaques'**
  String get highlightsTitle;

  /// No description provided for @notesTitle.
  ///
  /// In pt, this message translates to:
  /// **'Anotações'**
  String get notesTitle;

  /// No description provided for @favoritesTitle.
  ///
  /// In pt, this message translates to:
  /// **'Favoritos'**
  String get favoritesTitle;

  /// No description provided for @emptyMarks.
  ///
  /// In pt, this message translates to:
  /// **'Nada por aqui ainda. No leitor, toque num versículo para destacar, anotar ou favoritar.'**
  String get emptyMarks;

  /// No description provided for @groupLaw.
  ///
  /// In pt, this message translates to:
  /// **'Lei'**
  String get groupLaw;

  /// No description provided for @groupHistory.
  ///
  /// In pt, this message translates to:
  /// **'Históricos'**
  String get groupHistory;

  /// No description provided for @groupPoetry.
  ///
  /// In pt, this message translates to:
  /// **'Poéticos'**
  String get groupPoetry;

  /// No description provided for @groupMajorProphets.
  ///
  /// In pt, this message translates to:
  /// **'Profetas maiores'**
  String get groupMajorProphets;

  /// No description provided for @groupMinorProphets.
  ///
  /// In pt, this message translates to:
  /// **'Profetas menores'**
  String get groupMinorProphets;

  /// No description provided for @groupGospels.
  ///
  /// In pt, this message translates to:
  /// **'Evangelhos'**
  String get groupGospels;

  /// No description provided for @groupActs.
  ///
  /// In pt, this message translates to:
  /// **'Atos'**
  String get groupActs;

  /// No description provided for @groupPaul.
  ///
  /// In pt, this message translates to:
  /// **'Cartas de Paulo'**
  String get groupPaul;

  /// No description provided for @groupGeneral.
  ///
  /// In pt, this message translates to:
  /// **'Cartas gerais'**
  String get groupGeneral;

  /// No description provided for @groupRevelation.
  ///
  /// In pt, this message translates to:
  /// **'Apocalipse'**
  String get groupRevelation;

  /// No description provided for @back.
  ///
  /// In pt, this message translates to:
  /// **'Voltar'**
  String get back;

  /// No description provided for @backToReading.
  ///
  /// In pt, this message translates to:
  /// **'Voltar à leitura'**
  String get backToReading;

  /// No description provided for @discardNoteTitle.
  ///
  /// In pt, this message translates to:
  /// **'Descartar a anotação?'**
  String get discardNoteTitle;

  /// No description provided for @discardNoteBody.
  ///
  /// In pt, this message translates to:
  /// **'O texto que você escreveu será perdido.'**
  String get discardNoteBody;

  /// No description provided for @keepEditing.
  ///
  /// In pt, this message translates to:
  /// **'Continuar editando'**
  String get keepEditing;

  /// No description provided for @discard.
  ///
  /// In pt, this message translates to:
  /// **'Descartar'**
  String get discard;

  /// No description provided for @saveError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível salvar. Tente de novo.'**
  String get saveError;

  /// No description provided for @goodMorning.
  ///
  /// In pt, this message translates to:
  /// **'Bom dia'**
  String get goodMorning;

  /// No description provided for @goodAfternoon.
  ///
  /// In pt, this message translates to:
  /// **'Boa tarde'**
  String get goodAfternoon;

  /// No description provided for @goodEvening.
  ///
  /// In pt, this message translates to:
  /// **'Boa noite'**
  String get goodEvening;

  /// No description provided for @verseOfDay.
  ///
  /// In pt, this message translates to:
  /// **'Versículo do dia'**
  String get verseOfDay;

  /// No description provided for @devotionalOfDay.
  ///
  /// In pt, this message translates to:
  /// **'Devocional de hoje'**
  String get devotionalOfDay;

  /// No description provided for @readNow.
  ///
  /// In pt, this message translates to:
  /// **'Ler'**
  String get readNow;

  /// No description provided for @readToday.
  ///
  /// In pt, this message translates to:
  /// **'Lido hoje'**
  String get readToday;

  /// No description provided for @devotionalComingSoon.
  ///
  /// In pt, this message translates to:
  /// **'O devocional de hoje chega na próxima atualização.'**
  String get devotionalComingSoon;

  /// No description provided for @currentPlan.
  ///
  /// In pt, this message translates to:
  /// **'Plano atual'**
  String get currentPlan;

  /// No description provided for @planDayOf.
  ///
  /// In pt, this message translates to:
  /// **'Dia {day} de {total}'**
  String planDayOf(int day, int total);

  /// No description provided for @readPlanDay.
  ///
  /// In pt, this message translates to:
  /// **'Ler o dia {day}'**
  String readPlanDay(int day);

  /// No description provided for @choosePlan.
  ///
  /// In pt, this message translates to:
  /// **'Escolha um plano de leitura'**
  String get choosePlan;

  /// No description provided for @choosePlanHint.
  ///
  /// In pt, this message translates to:
  /// **'Ler a Bíblia aos poucos, um dia de cada vez.'**
  String get choosePlanHint;

  /// No description provided for @continueReading.
  ///
  /// In pt, this message translates to:
  /// **'Continuar leitura: {ref}'**
  String continueReading(String ref);

  /// No description provided for @application.
  ///
  /// In pt, this message translates to:
  /// **'Aplicação'**
  String get application;

  /// No description provided for @prayer.
  ///
  /// In pt, this message translates to:
  /// **'Oração'**
  String get prayer;

  /// No description provided for @markDevotionalDone.
  ///
  /// In pt, this message translates to:
  /// **'Concluí o devocional'**
  String get markDevotionalDone;

  /// No description provided for @devotionalDone.
  ///
  /// In pt, this message translates to:
  /// **'Devocional lido'**
  String get devotionalDone;

  /// No description provided for @planFinishedShort.
  ///
  /// In pt, this message translates to:
  /// **'Plano concluído'**
  String get planFinishedShort;

  /// No description provided for @planBibleYear.
  ///
  /// In pt, this message translates to:
  /// **'Bíblia em 1 ano'**
  String get planBibleYear;

  /// No description provided for @planNewTestament90.
  ///
  /// In pt, this message translates to:
  /// **'Novo Testamento em 90 dias'**
  String get planNewTestament90;

  /// No description provided for @planPsalmsProverbs31.
  ///
  /// In pt, this message translates to:
  /// **'Salmos e Provérbios em 31 dias'**
  String get planPsalmsProverbs31;

  /// No description provided for @planGospels30.
  ///
  /// In pt, this message translates to:
  /// **'Evangelhos em 30 dias'**
  String get planGospels30;

  /// No description provided for @planBibleYearDesc.
  ///
  /// In pt, this message translates to:
  /// **'De Gênesis a Apocalipse, de 3 a 4 capítulos por dia.'**
  String get planBibleYearDesc;

  /// No description provided for @planNewTestament90Desc.
  ///
  /// In pt, this message translates to:
  /// **'De Mateus a Apocalipse, cerca de 3 capítulos por dia.'**
  String get planNewTestament90Desc;

  /// No description provided for @planPsalmsProverbs31Desc.
  ///
  /// In pt, this message translates to:
  /// **'Um capítulo de Provérbios e alguns Salmos por dia, em um mês.'**
  String get planPsalmsProverbs31Desc;

  /// No description provided for @planGospels30Desc.
  ///
  /// In pt, this message translates to:
  /// **'A vida de Jesus em Mateus, Marcos, Lucas e João, 3 capítulos por dia.'**
  String get planGospels30Desc;

  /// No description provided for @planDays.
  ///
  /// In pt, this message translates to:
  /// **'{count, plural, =1{1 dia} other{{count} dias}}'**
  String planDays(int count);

  /// No description provided for @startToday.
  ///
  /// In pt, this message translates to:
  /// **'Começar hoje'**
  String get startToday;

  /// No description provided for @planProgress.
  ///
  /// In pt, this message translates to:
  /// **'Dia {day} de {total} · {percent}% concluído'**
  String planProgress(int day, int total, int percent);

  /// No description provided for @leavePlan.
  ///
  /// In pt, this message translates to:
  /// **'Sair do plano'**
  String get leavePlan;

  /// No description provided for @leavePlanConfirm.
  ///
  /// In pt, this message translates to:
  /// **'Sair deste plano?'**
  String get leavePlanConfirm;

  /// No description provided for @leavePlanKeeps.
  ///
  /// In pt, this message translates to:
  /// **'Seu progresso de leitura nos capítulos continua salvo.'**
  String get leavePlanKeeps;

  /// No description provided for @markPlanDayDone.
  ///
  /// In pt, this message translates to:
  /// **'Concluí o dia {day}'**
  String markPlanDayDone(int day);

  /// No description provided for @planDayDone.
  ///
  /// In pt, this message translates to:
  /// **'Dia concluído'**
  String get planDayDone;

  /// No description provided for @planFinished.
  ///
  /// In pt, this message translates to:
  /// **'Plano concluído! 🎉'**
  String get planFinished;

  /// No description provided for @dayN.
  ///
  /// In pt, this message translates to:
  /// **'Dia {day}'**
  String dayN(int day);

  /// No description provided for @undoPlanDayConfirm.
  ///
  /// In pt, this message translates to:
  /// **'Desfazer este dia?'**
  String get undoPlanDayConfirm;

  /// No description provided for @undoPlanDayKeeps.
  ///
  /// In pt, this message translates to:
  /// **'Os capítulos continuam marcados como lidos.'**
  String get undoPlanDayKeeps;

  /// No description provided for @undo.
  ///
  /// In pt, this message translates to:
  /// **'Desfazer'**
  String get undo;

  /// No description provided for @listenChapter.
  ///
  /// In pt, this message translates to:
  /// **'Ouvir este capítulo'**
  String get listenChapter;

  /// No description provided for @pauseVoice.
  ///
  /// In pt, this message translates to:
  /// **'Pausar'**
  String get pauseVoice;

  /// No description provided for @resumeVoice.
  ///
  /// In pt, this message translates to:
  /// **'Continuar'**
  String get resumeVoice;

  /// No description provided for @stopVoice.
  ///
  /// In pt, this message translates to:
  /// **'Parar'**
  String get stopVoice;

  /// No description provided for @voiceSpeed.
  ///
  /// In pt, this message translates to:
  /// **'Velocidade da voz'**
  String get voiceSpeed;

  /// No description provided for @voice.
  ///
  /// In pt, this message translates to:
  /// **'Voz'**
  String get voice;

  /// No description provided for @voiceDefault.
  ///
  /// In pt, this message translates to:
  /// **'Voz padrão do celular'**
  String get voiceDefault;

  /// No description provided for @voiceNeedsInternet.
  ///
  /// In pt, this message translates to:
  /// **'precisa de internet'**
  String get voiceNeedsInternet;

  /// No description provided for @listenSection.
  ///
  /// In pt, this message translates to:
  /// **'Leitura em voz alta'**
  String get listenSection;

  /// No description provided for @noVoiceTitle.
  ///
  /// In pt, this message translates to:
  /// **'Seu celular ainda não tem a voz em português'**
  String get noVoiceTitle;

  /// No description provided for @noVoiceBody.
  ///
  /// In pt, this message translates to:
  /// **'Para ouvir a Bíblia, instale a voz em português nos ajustes de voz do Android (Serviços de fala do Google → Instalar dados de voz → Português).'**
  String get noVoiceBody;

  /// No description provided for @noVoiceBodyIos.
  ///
  /// In pt, this message translates to:
  /// **'Para ouvir a Bíblia, baixe uma voz em português nos Ajustes do iPhone: Acessibilidade → Conteúdo Falado → Vozes → Português.'**
  String get noVoiceBodyIos;

  /// No description provided for @openVoiceSettings.
  ///
  /// In pt, this message translates to:
  /// **'Abrir ajustes de voz'**
  String get openVoiceSettings;

  /// No description provided for @close.
  ///
  /// In pt, this message translates to:
  /// **'Fechar'**
  String get close;

  /// No description provided for @listen.
  ///
  /// In pt, this message translates to:
  /// **'Ouvir'**
  String get listen;

  /// No description provided for @notifications.
  ///
  /// In pt, this message translates to:
  /// **'Notificações'**
  String get notifications;

  /// No description provided for @verseChannel.
  ///
  /// In pt, this message translates to:
  /// **'Versículo do dia'**
  String get verseChannel;

  /// No description provided for @devotionalChannel.
  ///
  /// In pt, this message translates to:
  /// **'Lembrete do devocional'**
  String get devotionalChannel;

  /// No description provided for @devotionalReminderFallback.
  ///
  /// In pt, this message translates to:
  /// **'Seu momento com Deus hoje'**
  String get devotionalReminderFallback;

  /// No description provided for @shareImage.
  ///
  /// In pt, this message translates to:
  /// **'Compartilhar imagem'**
  String get shareImage;

  /// No description provided for @share.
  ///
  /// In pt, this message translates to:
  /// **'Compartilhar'**
  String get share;

  /// No description provided for @reportError.
  ///
  /// In pt, this message translates to:
  /// **'Reportar erro'**
  String get reportError;

  /// No description provided for @noEmailApp.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum app de e-mail abriu. Escreva para:'**
  String get noEmailApp;

  /// No description provided for @copyEmail.
  ///
  /// In pt, this message translates to:
  /// **'Copiar e-mail'**
  String get copyEmail;

  /// No description provided for @emailCopied.
  ///
  /// In pt, this message translates to:
  /// **'E-mail copiado'**
  String get emailCopied;

  /// No description provided for @shareError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível compartilhar. Tente de novo.'**
  String get shareError;

  /// No description provided for @widgetMissing.
  ///
  /// In pt, this message translates to:
  /// **'Abra o Sarça para ver o versículo de hoje'**
  String get widgetMissing;

  /// No description provided for @atTime.
  ///
  /// In pt, this message translates to:
  /// **'Às {time}'**
  String atTime(String time);

  /// No description provided for @changeTime.
  ///
  /// In pt, this message translates to:
  /// **'Toque para mudar o horário'**
  String get changeTime;

  /// No description provided for @notificationsBlocked.
  ///
  /// In pt, this message translates to:
  /// **'As notificações estão bloqueadas neste celular'**
  String get notificationsBlocked;

  /// No description provided for @openSettings.
  ///
  /// In pt, this message translates to:
  /// **'Abrir ajustes'**
  String get openSettings;

  /// No description provided for @inviteVerseNotif.
  ///
  /// In pt, this message translates to:
  /// **'Receber o versículo do dia às 7h?'**
  String get inviteVerseNotif;

  /// No description provided for @yes.
  ///
  /// In pt, this message translates to:
  /// **'Sim'**
  String get yes;

  /// No description provided for @notNow.
  ///
  /// In pt, this message translates to:
  /// **'Agora não'**
  String get notNow;

  /// No description provided for @listenDevotional.
  ///
  /// In pt, this message translates to:
  /// **'Ouvir o devocional de hoje'**
  String get listenDevotional;

  /// No description provided for @listenTo.
  ///
  /// In pt, this message translates to:
  /// **'Ouvir {ref}'**
  String listenTo(String ref);

  /// No description provided for @supporterTitle.
  ///
  /// In pt, this message translates to:
  /// **'Seja Apoiador'**
  String get supporterTitle;

  /// No description provided for @supporterIntro.
  ///
  /// In pt, this message translates to:
  /// **'Tudo o que é essencial continua grátis para sempre. Como Apoiador, você ganha extras novos.'**
  String get supporterIntro;

  /// No description provided for @supporterHelps.
  ///
  /// In pt, this message translates to:
  /// **'Você ajuda a manter o app sem propaganda.'**
  String get supporterHelps;

  /// No description provided for @extraSpurgeon.
  ///
  /// In pt, this message translates to:
  /// **'Manhã e Noite com Spurgeon'**
  String get extraSpurgeon;

  /// No description provided for @extraSpurgeonHint.
  ///
  /// In pt, this message translates to:
  /// **'732 leituras clássicas, uma de manhã e outra à noite'**
  String get extraSpurgeonHint;

  /// No description provided for @extraStudy.
  ///
  /// In pt, this message translates to:
  /// **'Estudo do versículo'**
  String get extraStudy;

  /// No description provided for @extraStudyHint.
  ///
  /// In pt, this message translates to:
  /// **'Referências cruzadas e notas de contexto'**
  String get extraStudyHint;

  /// No description provided for @extraTopicalPlans.
  ///
  /// In pt, this message translates to:
  /// **'Planos por tema'**
  String get extraTopicalPlans;

  /// No description provided for @extraTopicalPlansHint.
  ///
  /// In pt, this message translates to:
  /// **'20 planos: ansiedade, luto, casamento e mais'**
  String get extraTopicalPlansHint;

  /// No description provided for @extraPrayerJournal.
  ///
  /// In pt, this message translates to:
  /// **'Diário de oração'**
  String get extraPrayerJournal;

  /// No description provided for @extraPrayerJournalHint.
  ///
  /// In pt, this message translates to:
  /// **'Pedidos, lembrete para orar e \"Deus respondeu ✅\"'**
  String get extraPrayerJournalHint;

  /// No description provided for @extraPremiumImages.
  ///
  /// In pt, this message translates to:
  /// **'Imagens e widget premium'**
  String get extraPremiumImages;

  /// No description provided for @extraPremiumImagesHint.
  ///
  /// In pt, this message translates to:
  /// **'34 modelos de imagem a mais e temas para o widget'**
  String get extraPremiumImagesHint;

  /// No description provided for @extraThemes.
  ///
  /// In pt, this message translates to:
  /// **'Cores do app e selo'**
  String get extraThemes;

  /// No description provided for @extraThemesHint.
  ///
  /// In pt, this message translates to:
  /// **'Temas de cor e o selo de Apoiador'**
  String get extraThemesHint;

  /// No description provided for @planMonthly.
  ///
  /// In pt, this message translates to:
  /// **'Mensal'**
  String get planMonthly;

  /// No description provided for @planAnnual.
  ///
  /// In pt, this message translates to:
  /// **'Anual'**
  String get planAnnual;

  /// No description provided for @planLifetime.
  ///
  /// In pt, this message translates to:
  /// **'Vitalício'**
  String get planLifetime;

  /// No description provided for @planMonthlyPer.
  ///
  /// In pt, this message translates to:
  /// **'{price} por mês'**
  String planMonthlyPer(String price);

  /// No description provided for @planAnnualPer.
  ///
  /// In pt, this message translates to:
  /// **'{price} por ano'**
  String planAnnualPer(String price);

  /// No description provided for @planLifetimePer.
  ///
  /// In pt, this message translates to:
  /// **'{price} uma vez só'**
  String planLifetimePer(String price);

  /// No description provided for @bestPrice.
  ///
  /// In pt, this message translates to:
  /// **'Melhor preço'**
  String get bestPrice;

  /// No description provided for @freeTrial7.
  ///
  /// In pt, this message translates to:
  /// **'7 dias grátis'**
  String get freeTrial7;

  /// No description provided for @subscribe.
  ///
  /// In pt, this message translates to:
  /// **'Assinar'**
  String get subscribe;

  /// No description provided for @restorePurchase.
  ///
  /// In pt, this message translates to:
  /// **'Restaurar compra'**
  String get restorePurchase;

  /// No description provided for @cancelAnytime.
  ///
  /// In pt, this message translates to:
  /// **'Cancele quando quiser na Play Store, em Assinaturas.'**
  String get cancelAnytime;

  /// No description provided for @cancelAnytimeIos.
  ///
  /// In pt, this message translates to:
  /// **'Cancele quando quiser nos Ajustes do iPhone, em Assinaturas.'**
  String get cancelAnytimeIos;

  /// No description provided for @autoRenewNote.
  ///
  /// In pt, this message translates to:
  /// **'A assinatura renova sozinha no fim de cada período, a menos que seja cancelada até 24 horas antes. O vitalício é pago uma vez só.'**
  String get autoRenewNote;

  /// No description provided for @extraPremiumImagesIos.
  ///
  /// In pt, this message translates to:
  /// **'Imagens premium'**
  String get extraPremiumImagesIos;

  /// No description provided for @extraPremiumImagesIosHint.
  ///
  /// In pt, this message translates to:
  /// **'34 modelos de imagem a mais para compartilhar'**
  String get extraPremiumImagesIosHint;

  /// No description provided for @storeUnavailable.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível falar com a loja agora. Verifique a internet e tente de novo.'**
  String get storeUnavailable;

  /// No description provided for @purchasePending.
  ///
  /// In pt, this message translates to:
  /// **'Pagamento em processamento. Os extras abrem quando a loja confirmar.'**
  String get purchasePending;

  /// No description provided for @purchaseFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível concluir a compra. Se houve cobrança, toque em \"Restaurar compra\".'**
  String get purchaseFailed;

  /// No description provided for @thanksSupporter.
  ///
  /// In pt, this message translates to:
  /// **'Obrigado por apoiar o Sarça!'**
  String get thanksSupporter;

  /// No description provided for @restoreNone.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma compra encontrada nesta conta Google.'**
  String get restoreNone;

  /// No description provided for @restoreDone.
  ///
  /// In pt, this message translates to:
  /// **'Compra restaurada. Obrigado por apoiar o Sarça!'**
  String get restoreDone;

  /// No description provided for @supporterInviteTitle.
  ///
  /// In pt, this message translates to:
  /// **'Conheça o Apoiador'**
  String get supporterInviteTitle;

  /// No description provided for @supporterInviteBody.
  ///
  /// In pt, this message translates to:
  /// **'Extras novos para quem quer ajudar a manter o Sarça sem propaganda.'**
  String get supporterInviteBody;

  /// No description provided for @supporterInviteOpen.
  ///
  /// In pt, this message translates to:
  /// **'Conhecer'**
  String get supporterInviteOpen;

  /// No description provided for @subscriptionTitle.
  ///
  /// In pt, this message translates to:
  /// **'Assinatura'**
  String get subscriptionTitle;

  /// No description provided for @supporterBadge.
  ///
  /// In pt, this message translates to:
  /// **'Apoiador'**
  String get supporterBadge;

  /// No description provided for @supporterOnly.
  ///
  /// In pt, this message translates to:
  /// **'Extra do Apoiador'**
  String get supporterOnly;

  /// No description provided for @subNone.
  ///
  /// In pt, this message translates to:
  /// **'Você ainda não é Apoiador'**
  String get subNone;

  /// No description provided for @subRenews.
  ///
  /// In pt, this message translates to:
  /// **'Apoiador ativo · renova em {date}'**
  String subRenews(String date);

  /// No description provided for @subEnds.
  ///
  /// In pt, this message translates to:
  /// **'Apoiador ativo · termina em {date}, sem renovar'**
  String subEnds(String date);

  /// No description provided for @subTrial.
  ///
  /// In pt, this message translates to:
  /// **'Teste grátis · termina em {date}'**
  String subTrial(String date);

  /// No description provided for @subLifetime.
  ///
  /// In pt, this message translates to:
  /// **'Apoiador vitalício · obrigado!'**
  String get subLifetime;

  /// No description provided for @subManage.
  ///
  /// In pt, this message translates to:
  /// **'Gerenciar ou cancelar'**
  String get subManage;

  /// No description provided for @subKnow.
  ///
  /// In pt, this message translates to:
  /// **'Conhecer o Apoiador'**
  String get subKnow;

  /// No description provided for @subFreeStays.
  ///
  /// In pt, this message translates to:
  /// **'Tudo o que é grátis continua grátis, assinando ou não. Se cancelar, nada seu é apagado.'**
  String get subFreeStays;

  /// No description provided for @supporterChannel.
  ///
  /// In pt, this message translates to:
  /// **'Assinatura'**
  String get supporterChannel;

  /// No description provided for @trialEndingTitle.
  ///
  /// In pt, this message translates to:
  /// **'Seu teste termina em 2 dias'**
  String get trialEndingTitle;

  /// No description provided for @trialEndingBody.
  ///
  /// In pt, this message translates to:
  /// **'Toque para ver ou cancelar sua assinatura.'**
  String get trialEndingBody;

  /// No description provided for @spurgeonMorning.
  ///
  /// In pt, this message translates to:
  /// **'Manhã'**
  String get spurgeonMorning;

  /// No description provided for @spurgeonEvening.
  ///
  /// In pt, this message translates to:
  /// **'Noite'**
  String get spurgeonEvening;

  /// No description provided for @spurgeonNotes.
  ///
  /// In pt, this message translates to:
  /// **'Notas'**
  String get spurgeonNotes;

  /// No description provided for @spurgeonCardHint.
  ///
  /// In pt, this message translates to:
  /// **'Leituras clássicas de C. H. Spurgeon (1865)'**
  String get spurgeonCardHint;

  /// No description provided for @shareVerse.
  ///
  /// In pt, this message translates to:
  /// **'Compartilhar versículo'**
  String get shareVerse;

  /// No description provided for @studyVerse.
  ///
  /// In pt, this message translates to:
  /// **'Estudar este versículo'**
  String get studyVerse;

  /// No description provided for @studyContext.
  ///
  /// In pt, this message translates to:
  /// **'Contexto'**
  String get studyContext;

  /// No description provided for @studySeeAlso.
  ///
  /// In pt, this message translates to:
  /// **'Veja também'**
  String get studySeeAlso;

  /// No description provided for @studyNoRefs.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma referência para este versículo.'**
  String get studyNoRefs;

  /// No description provided for @seeMore.
  ///
  /// In pt, this message translates to:
  /// **'Ver mais'**
  String get seeMore;

  /// No description provided for @topicalPlansTitle.
  ///
  /// In pt, this message translates to:
  /// **'Planos por tema'**
  String get topicalPlansTitle;

  /// No description provided for @openInReader.
  ///
  /// In pt, this message translates to:
  /// **'Abrir no leitor'**
  String get openInReader;

  /// No description provided for @planNotFound.
  ///
  /// In pt, this message translates to:
  /// **'Plano não encontrado.'**
  String get planNotFound;

  /// No description provided for @prayerPraying.
  ///
  /// In pt, this message translates to:
  /// **'Orando'**
  String get prayerPraying;

  /// No description provided for @prayerAnswered.
  ///
  /// In pt, this message translates to:
  /// **'Respondidos'**
  String get prayerAnswered;

  /// No description provided for @prayerNew.
  ///
  /// In pt, this message translates to:
  /// **'Novo pedido'**
  String get prayerNew;

  /// No description provided for @prayerEdit.
  ///
  /// In pt, this message translates to:
  /// **'Editar pedido'**
  String get prayerEdit;

  /// No description provided for @prayerTitleLabel.
  ///
  /// In pt, this message translates to:
  /// **'Pedido'**
  String get prayerTitleLabel;

  /// No description provided for @prayerTitleRequired.
  ///
  /// In pt, this message translates to:
  /// **'Escreva o pedido.'**
  String get prayerTitleRequired;

  /// No description provided for @prayerBodyLabel.
  ///
  /// In pt, this message translates to:
  /// **'Detalhes (opcional)'**
  String get prayerBodyLabel;

  /// No description provided for @prayerGodAnswered.
  ///
  /// In pt, this message translates to:
  /// **'Deus respondeu ✅'**
  String get prayerGodAnswered;

  /// No description provided for @prayerAnswerNoteLabel.
  ///
  /// In pt, this message translates to:
  /// **'Como Deus respondeu? (opcional)'**
  String get prayerAnswerNoteLabel;

  /// No description provided for @prayerAnsweredOn.
  ///
  /// In pt, this message translates to:
  /// **'Respondido em {date}'**
  String prayerAnsweredOn(String date);

  /// No description provided for @prayerBackToPraying.
  ///
  /// In pt, this message translates to:
  /// **'Voltar para Orando'**
  String get prayerBackToPraying;

  /// No description provided for @prayerDelete.
  ///
  /// In pt, this message translates to:
  /// **'Apagar pedido'**
  String get prayerDelete;

  /// No description provided for @prayerDeleteConfirm.
  ///
  /// In pt, this message translates to:
  /// **'Apagar este pedido?'**
  String get prayerDeleteConfirm;

  /// No description provided for @delete.
  ///
  /// In pt, this message translates to:
  /// **'Apagar'**
  String get delete;

  /// No description provided for @prayerEmptyPraying.
  ///
  /// In pt, this message translates to:
  /// **'Nenhum pedido ainda. Toque em \"Novo pedido\" para começar.'**
  String get prayerEmptyPraying;

  /// No description provided for @prayerEmptyAnswered.
  ///
  /// In pt, this message translates to:
  /// **'Quando Deus responder, marque o pedido e ele aparece aqui.'**
  String get prayerEmptyAnswered;

  /// No description provided for @prayerLocked.
  ///
  /// In pt, this message translates to:
  /// **'Seus pedidos estão guardados. Volte a ser Apoiador para editar.'**
  String get prayerLocked;

  /// No description provided for @prayerBeSupporterAgain.
  ///
  /// In pt, this message translates to:
  /// **'Voltar a ser Apoiador'**
  String get prayerBeSupporterAgain;

  /// No description provided for @prayerOnlyHere.
  ///
  /// In pt, this message translates to:
  /// **'Seus pedidos ficam só neste aparelho.'**
  String get prayerOnlyHere;

  /// No description provided for @prayerReminder.
  ///
  /// In pt, this message translates to:
  /// **'Lembrete para orar'**
  String get prayerReminder;

  /// No description provided for @prayerReminderTitle.
  ///
  /// In pt, this message translates to:
  /// **'Hora de orar'**
  String get prayerReminderTitle;

  /// No description provided for @prayerReminderBody.
  ///
  /// In pt, this message translates to:
  /// **'Seus pedidos estão no diário de oração.'**
  String get prayerReminderBody;

  /// No description provided for @prayerChannel.
  ///
  /// In pt, this message translates to:
  /// **'Lembrete de oração'**
  String get prayerChannel;

  /// No description provided for @appearanceTitle.
  ///
  /// In pt, this message translates to:
  /// **'Aparência'**
  String get appearanceTitle;

  /// No description provided for @appearanceAppColors.
  ///
  /// In pt, this message translates to:
  /// **'Cores do app'**
  String get appearanceAppColors;

  /// No description provided for @appearanceWidget.
  ///
  /// In pt, this message translates to:
  /// **'Widget da tela inicial'**
  String get appearanceWidget;

  /// No description provided for @appearanceWidgetHint.
  ///
  /// In pt, this message translates to:
  /// **'Cores do versículo do dia na tela inicial do celular.'**
  String get appearanceWidgetHint;

  /// No description provided for @accountTitle.
  ///
  /// In pt, this message translates to:
  /// **'Conta'**
  String get accountTitle;

  /// No description provided for @accountSubtitleOut.
  ///
  /// In pt, this message translates to:
  /// **'Guarde seu progresso na nuvem'**
  String get accountSubtitleOut;

  /// No description provided for @accountWhatGoes.
  ///
  /// In pt, this message translates to:
  /// **'Vão para a nuvem do Sarça: seus destaques, notas, favoritos, capítulos lidos, planos e a sequência de dias.'**
  String get accountWhatGoes;

  /// No description provided for @accountPrayerStays.
  ///
  /// In pt, this message translates to:
  /// **'Seu diário de oração nunca sai deste aparelho.'**
  String get accountPrayerStays;

  /// No description provided for @accountSignIn.
  ///
  /// In pt, this message translates to:
  /// **'Entrar'**
  String get accountSignIn;

  /// No description provided for @accountSyncNow.
  ///
  /// In pt, this message translates to:
  /// **'Sincronizar agora'**
  String get accountSyncNow;

  /// No description provided for @accountSyncing.
  ///
  /// In pt, this message translates to:
  /// **'Sincronizando…'**
  String get accountSyncing;

  /// No description provided for @accountSyncedNow.
  ///
  /// In pt, this message translates to:
  /// **'Sincronizado agora'**
  String get accountSyncedNow;

  /// No description provided for @accountSyncedAt.
  ///
  /// In pt, this message translates to:
  /// **'Sincronizado às {time}'**
  String accountSyncedAt(String time);

  /// No description provided for @accountSyncError.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível sincronizar agora'**
  String get accountSyncError;

  /// No description provided for @accountSignOut.
  ///
  /// In pt, this message translates to:
  /// **'Sair'**
  String get accountSignOut;

  /// No description provided for @accountSignedOut.
  ///
  /// In pt, this message translates to:
  /// **'Você saiu. O que está neste aparelho continua aqui.'**
  String get accountSignedOut;

  /// No description provided for @accountDelete.
  ///
  /// In pt, this message translates to:
  /// **'Excluir conta'**
  String get accountDelete;

  /// No description provided for @accountDeleteBody.
  ///
  /// In pt, this message translates to:
  /// **'Isso apaga seus dados da nuvem do Sarça. O que está neste aparelho continua aqui.'**
  String get accountDeleteBody;

  /// No description provided for @accountDeleted.
  ///
  /// In pt, this message translates to:
  /// **'Conta excluída. O que está neste aparelho continua aqui.'**
  String get accountDeleted;

  /// No description provided for @accountDeleteFailed.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível excluir agora. Tente de novo com internet.'**
  String get accountDeleteFailed;

  /// No description provided for @consentTitle.
  ///
  /// In pt, this message translates to:
  /// **'Proteja seu progresso'**
  String get consentTitle;

  /// No description provided for @consentOtherAccount.
  ///
  /// In pt, this message translates to:
  /// **'Se você entrar com outra conta, o que está neste aparelho também vai para ela.'**
  String get consentOtherAccount;

  /// No description provided for @consentPrivacy.
  ///
  /// In pt, this message translates to:
  /// **'Política de privacidade'**
  String get consentPrivacy;

  /// No description provided for @consentGoogle.
  ///
  /// In pt, this message translates to:
  /// **'Concordo e entrar com o Google'**
  String get consentGoogle;

  /// No description provided for @consentNotNow.
  ///
  /// In pt, this message translates to:
  /// **'Agora não'**
  String get consentNotNow;

  /// No description provided for @authOffline.
  ///
  /// In pt, this message translates to:
  /// **'Sem internet agora. Tente de novo daqui a pouco.'**
  String get authOffline;

  /// No description provided for @consentApple.
  ///
  /// In pt, this message translates to:
  /// **'Concordo e entrar com a Apple'**
  String get consentApple;

  /// No description provided for @consentEmail.
  ///
  /// In pt, this message translates to:
  /// **'Concordo e entrar com e-mail'**
  String get consentEmail;

  /// No description provided for @emailTitle.
  ///
  /// In pt, this message translates to:
  /// **'Entrar com e-mail'**
  String get emailTitle;

  /// No description provided for @emailLabel.
  ///
  /// In pt, this message translates to:
  /// **'Seu e-mail'**
  String get emailLabel;

  /// No description provided for @emailSend.
  ///
  /// In pt, this message translates to:
  /// **'Enviar código'**
  String get emailSend;

  /// No description provided for @emailInvalid.
  ///
  /// In pt, this message translates to:
  /// **'Confira o e-mail'**
  String get emailInvalid;

  /// No description provided for @emailCodeSent.
  ///
  /// In pt, this message translates to:
  /// **'Mandamos um código de 6 dígitos para {email}. Ele vale por 10 minutos.'**
  String emailCodeSent(String email);

  /// No description provided for @emailSpamHint.
  ///
  /// In pt, this message translates to:
  /// **'Não chegou? Olhe também a pasta de spam.'**
  String get emailSpamHint;

  /// No description provided for @emailCodeLabel.
  ///
  /// In pt, this message translates to:
  /// **'Código de 6 dígitos'**
  String get emailCodeLabel;

  /// No description provided for @emailWrongCode.
  ///
  /// In pt, this message translates to:
  /// **'Código errado ou vencido'**
  String get emailWrongCode;

  /// No description provided for @emailResend.
  ///
  /// In pt, this message translates to:
  /// **'Reenviar código'**
  String get emailResend;

  /// No description provided for @emailResendIn.
  ///
  /// In pt, this message translates to:
  /// **'Reenviar código em {seconds} s'**
  String emailResendIn(int seconds);

  /// No description provided for @emailOther.
  ///
  /// In pt, this message translates to:
  /// **'Usar outro e-mail'**
  String get emailOther;

  /// No description provided for @protectBody.
  ///
  /// In pt, this message translates to:
  /// **'Entre numa conta e seus destaques, notas e sequência ficam guardados, mesmo se você trocar de celular.'**
  String get protectBody;

  /// No description provided for @protectButton.
  ///
  /// In pt, this message translates to:
  /// **'Proteger'**
  String get protectButton;

  /// No description provided for @termsOfUse.
  ///
  /// In pt, this message translates to:
  /// **'Termos de uso'**
  String get termsOfUse;

  /// No description provided for @accountConsentNeeded.
  ///
  /// In pt, this message translates to:
  /// **'Para guardar seu progresso na nuvem, confirme que você concorda.'**
  String get accountConsentNeeded;

  /// No description provided for @accountConsentAgree.
  ///
  /// In pt, this message translates to:
  /// **'Concordo e guardar na nuvem'**
  String get accountConsentAgree;

  /// Erro inesperado ao entrar na conta (não é falta de internet).
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível entrar agora. Tente de novo daqui a pouco.'**
  String get authFailed;

  /// A folha de estudo do versículo falhou ao carregar.
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível carregar o estudo agora.'**
  String get studyLoadError;

  /// Título do 1º passo das boas-vindas.
  ///
  /// In pt, this message translates to:
  /// **'Bem-vindo ao Sarça'**
  String get welcomeTitle;

  /// Texto do passo do tamanho da letra.
  ///
  /// In pt, this message translates to:
  /// **'Escolha o tamanho da letra que fica bom para você. Dá para mudar depois em Eu → Leitura.'**
  String get welcomeFontText;

  /// Versículo de exemplo (Bíblia Livre) na prévia da letra.
  ///
  /// In pt, this message translates to:
  /// **'O SENHOR é meu pastor, nada me faltará. (Salmos 23:1)'**
  String get welcomeFontSample;

  /// Pula as boas-vindas inteiras.
  ///
  /// In pt, this message translates to:
  /// **'Pular'**
  String get welcomeSkip;

  /// Vai para o próximo passo das boas-vindas.
  ///
  /// In pt, this message translates to:
  /// **'Continuar'**
  String get welcomeContinue;

  /// Título do passo do versículo do dia.
  ///
  /// In pt, this message translates to:
  /// **'Um versículo por dia'**
  String get welcomeVerseTitle;

  /// Texto do passo do versículo do dia.
  ///
  /// In pt, this message translates to:
  /// **'Receba um versículo de manhã, com aviso silencioso. Você muda o horário quando quiser.'**
  String get welcomeVerseText;

  /// Liga o aviso do versículo do dia.
  ///
  /// In pt, this message translates to:
  /// **'Quero receber'**
  String get welcomeVerseYes;

  /// Segue sem ligar o aviso.
  ///
  /// In pt, this message translates to:
  /// **'Agora não'**
  String get welcomeVerseNo;

  /// Título do passo de entrar com a conta.
  ///
  /// In pt, this message translates to:
  /// **'Guarde seu progresso'**
  String get welcomeAccountTitle;

  /// Texto do passo de entrar com a conta.
  ///
  /// In pt, this message translates to:
  /// **'Entre com sua conta para não perder nada se trocar de celular. É opcional: o app funciona inteiro sem conta.'**
  String get welcomeAccountText;

  /// Abre a tela de entrar com a conta.
  ///
  /// In pt, this message translates to:
  /// **'Entrar'**
  String get welcomeSignIn;

  /// Termina as boas-vindas sem entrar.
  ///
  /// In pt, this message translates to:
  /// **'Começar sem conta'**
  String get welcomeStart;

  /// Leitor de tela: em que passo das boas-vindas está.
  ///
  /// In pt, this message translates to:
  /// **'Passo {step} de {total}'**
  String welcomeStepOf(int step, int total);

  /// Subtítulo do atalho do modo culto na aba Hoje.
  ///
  /// In pt, this message translates to:
  /// **'Tela acesa e letra grande para acompanhar na igreja'**
  String get worshipShortcutHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
