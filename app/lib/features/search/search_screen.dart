import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/bible/bible_ref.dart';
import '../../core/bible/chapter_nav.dart';
import '../../data/content/bible_repository.dart';
import '../../l10n/app_localizations.dart';
import '../reader/reader_providers.dart';
import '../settings/reader_settings.dart';

/// Busca por palavra (FTS) ou por referência ("Jo 3:16").
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  static const debounce = Duration(milliseconds: 300);
  static const maxShown = kSearchLimit;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final _text = TextEditingController(text: ref.read(lastSearchProvider));
  Timer? _debounce;
  late String _query = ref.read(lastSearchProvider).trim();

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(SearchScreen.debounce, () {
      if (!mounted) return;
      ref.read(lastSearchProvider.notifier).set(value);
      setState(() => _query = value.trim());
    });
  }

  void _open(ChapterPos pos, int? verse) {
    ref.read(readerSettingsProvider.notifier).setLastPosition(pos);
    if (verse != null) ref.read(pendingVerseProvider.notifier).set(pos, verse);
    ref.read(readerReturnProvider.notifier).set('/biblia/busca');
    context.go('/biblia');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final translation = ref.watch(currentTranslationProvider).value;
    final reference = parseReference(_query);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _text,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l.searchHint,
            border: InputBorder.none,
          ),
          onChanged: _onChanged,
          onSubmitted: (v) {
            _debounce?.cancel();
            setState(() => _query = v.trim());
          },
        ),
        actions: [
          if (_text.text.isNotEmpty)
            IconButton(
              tooltip: l.clearSearch,
              icon: const Icon(Icons.close),
              onPressed: () {
                _text.clear();
                _onChanged('');
              },
            ),
        ],
      ),
      body: _query.isEmpty || translation == null
          ? const SizedBox.shrink()
          : _results(l, translation.id, reference),
    );
  }

  /// Atalho de referência + contagem + resultados, montados sob demanda.
  Widget _results(
    AppLocalizations l,
    String translationId,
    BibleRef? reference,
  ) {
    final header = <Widget>[
      if (reference != null)
        ListTile(
          leading: const Icon(Icons.arrow_forward),
          title: Text(l.goTo(format(reference))),
          subtitle:
              ref
                      .watch(verseExistsProvider((translationId, reference)))
                      .value ==
                  false
              ? Text(l.verseNotFound)
              : null,
          onTap: () => _open(
            ChapterPos(reference.book, reference.chapter),
            reference.verseStart,
          ),
        ),
    ];
    final result = ref.watch(searchResultsProvider((translationId, _query)));
    final hits = result.value?.hits ?? const <SearchHit>[];
    header.add(
      result.when(
        loading: () => const LinearProgressIndicator(),
        error: (_, _) => ListTile(title: Text(l.searchError)),
        data: (r) => ListTile(
          title: Text(l.searchResults(r.total)),
          subtitle: r.total > SearchScreen.maxShown
              ? Text(l.searchTooMany(SearchScreen.maxShown))
              : null,
        ),
      ),
    );
    return ListView.builder(
      itemCount: header.length + hits.length,
      itemBuilder: (context, i) {
        if (i < header.length) return header[i];
        final hit = hits[i - header.length];
        return ListTile(
          title: Text(
            format(BibleRef(hit.book, hit.chapter, hit.verse, hit.verseEnd)),
          ),
          subtitle: Text.rich(highlightSpans(hit.snippet)),
          onTap: () => _open(ChapterPos(hit.book, hit.chapter), hit.verse),
        );
      },
    );
  }
}

/// Converte o snippet com marcadores em spans, com os termos em negrito.
TextSpan highlightSpans(String snippet) {
  final spans = <TextSpan>[];
  final parts = snippet.split(kHitStart);
  if (parts.first.isNotEmpty) spans.add(TextSpan(text: parts.first));
  for (final part in parts.skip(1)) {
    final end = part.indexOf(kHitEnd);
    if (end < 0) {
      spans.add(TextSpan(text: part));
      continue;
    }
    spans.add(
      TextSpan(
        text: part.substring(0, end),
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
    final rest = part.substring(end + 1);
    if (rest.isNotEmpty) spans.add(TextSpan(text: rest));
  }
  return TextSpan(children: spans);
}
