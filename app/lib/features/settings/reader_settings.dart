import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/bible/chapter_nav.dart';
import '../../core/theme/reader_palette.dart';

const kMinFontSize = 14.0;
const kMaxFontSize = 40.0;
const kDefaultFontSize = 20.0;
const kDefaultTranslation = 'blivre';
const kDefaultPosition = ChapterPos(43, 1); // João 1

class ReaderSettings {
  const ReaderSettings({
    this.fontSize = kDefaultFontSize,
    this.background = ReaderBackground.sepia,
    this.translationId = kDefaultTranslation,
    this.parallelTranslationId,
    this.lastPosition = kDefaultPosition,
  });

  final double fontSize;
  final ReaderBackground background;
  final String translationId;
  final String? parallelTranslationId;
  final ChapterPos lastPosition;

  ReaderSettings copyWith({
    double? fontSize,
    ReaderBackground? background,
    String? translationId,
    String? Function()? parallelTranslationId,
    ChapterPos? lastPosition,
  }) => ReaderSettings(
    fontSize: fontSize ?? this.fontSize,
    background: background ?? this.background,
    translationId: translationId ?? this.translationId,
    parallelTranslationId: parallelTranslationId != null
        ? parallelTranslationId()
        : this.parallelTranslationId,
    lastPosition: lastPosition ?? this.lastPosition,
  );
}

/// Sobrescrito no `main` com a instância real (e nos testes com o mock).
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider sem override'),
);

abstract final class _Keys {
  static const fontSize = 'reader.fontSize';
  static const background = 'reader.background';
  static const translation = 'reader.translation';
  static const parallel = 'reader.parallel';
  static const lastBook = 'reader.lastBook';
  static const lastChapter = 'reader.lastChapter';
}

/// Faixa 14..40 em passos de 2.
double normalizeFontSize(double v) {
  final clamped = v.clamp(kMinFontSize, kMaxFontSize);
  return ((clamped / 2).round() * 2).toDouble().clamp(
    kMinFontSize,
    kMaxFontSize,
  );
}

class ReaderSettingsNotifier extends Notifier<ReaderSettings> {
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  ReaderSettings build() {
    final p = ref.watch(sharedPreferencesProvider);
    T? read<T>(String k) {
      final v = p.get(k);
      return v is T ? v : null;
    }

    final size = read<num>(_Keys.fontSize);
    final bg = ReaderBackground.values
        .where((b) => b.name == read<String>(_Keys.background))
        .firstOrNull;
    final book = read<int>(_Keys.lastBook),
        chapter = read<int>(_Keys.lastChapter);
    final pos = book != null && chapter != null
        ? ChapterPos(book, chapter)
        : null;
    return ReaderSettings(
      fontSize: size == null
          ? kDefaultFontSize
          : normalizeFontSize(size.toDouble()),
      background: bg ?? ReaderBackground.sepia,
      translationId: read<String>(_Keys.translation) ?? kDefaultTranslation,
      parallelTranslationId: read<String>(_Keys.parallel),
      lastPosition: pos != null && isValidPos(pos) ? pos : kDefaultPosition,
    );
  }

  void setFontSize(double v) {
    final s = normalizeFontSize(v);
    state = state.copyWith(fontSize: s);
    _prefs.setDouble(_Keys.fontSize, s);
  }

  void increase() => setFontSize(state.fontSize + 2);
  void decrease() => setFontSize(state.fontSize - 2);

  void setBackground(ReaderBackground b) {
    state = state.copyWith(background: b);
    _prefs.setString(_Keys.background, b.name);
  }

  void setTranslation(String id) {
    state = state.copyWith(translationId: id);
    _prefs.setString(_Keys.translation, id);
  }

  void setParallel(String? id) {
    state = state.copyWith(parallelTranslationId: () => id);
    if (id == null) {
      _prefs.remove(_Keys.parallel);
    } else {
      _prefs.setString(_Keys.parallel, id);
    }
  }

  void setLastPosition(ChapterPos p) {
    if (!isValidPos(p) || p == state.lastPosition) return;
    state = state.copyWith(lastPosition: p);
    _prefs.setInt(_Keys.lastBook, p.book);
    _prefs.setInt(_Keys.lastChapter, p.chapter);
  }
}

final readerSettingsProvider =
    NotifierProvider<ReaderSettingsNotifier, ReaderSettings>(
      ReaderSettingsNotifier.new,
    );
