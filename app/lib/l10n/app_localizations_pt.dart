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
  String get chooseChapter => 'Capítulos';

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
}
