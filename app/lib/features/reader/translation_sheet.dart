import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../settings/reader_settings.dart';
import 'reader_providers.dart';

/// Lista as traduções do banco; tocar numa delas passa a usá-la.
Future<void> showTranslationSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => Consumer(
      builder: (context, ref, _) {
        final l = AppLocalizations.of(context);
        final list = ref.watch(translationsProvider).value ?? const [];
        final current = ref.watch(currentTranslationProvider).value?.id;
        final settings = ref.watch(readerSettingsProvider);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  l.translation,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              for (final t in list)
                ListTile(
                  title: Text(t.name),
                  subtitle: Text(t.shortName),
                  trailing: t.id == current ? const Icon(Icons.check) : null,
                  onTap: () {
                    final n = ref.read(readerSettingsProvider.notifier);
                    if (settings.parallelTranslationId == t.id &&
                        current != null) {
                      n.setParallel(current);
                    }
                    n.setTranslation(t.id);
                    Navigator.of(sheetContext).pop();
                  },
                ),
            ],
          ),
        );
      },
    ),
  );
}
