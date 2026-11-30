import 'package:flutter/material.dart';

import '../../data/user/user_data_repository.dart';
import '../../l10n/app_localizations.dart';

/// Editor da anotação de um versículo. Salvar vazio remove a anotação.
Future<void> showNoteEditor(
  BuildContext context, {
  required String reference,
  required String? initial,
  required Future<void> Function(String text) onSave,
}) {
  final controller = TextEditingController(text: initial ?? '');
  return showDialog<void>(
    context: context,
    builder: (dialog) {
      final l = AppLocalizations.of(dialog);
      return AlertDialog(
        title: Text(reference),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 3,
          maxLines: 8,
          maxLength: kMaxNoteLength,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: l.notePlaceholder),
        ),
        actions: [
          if (initial != null)
            TextButton(
              onPressed: () async {
                await onSave('');
                if (dialog.mounted) Navigator.of(dialog).pop();
              },
              child: Text(l.deleteNote),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () async {
              await onSave(controller.text);
              if (dialog.mounted) Navigator.of(dialog).pop();
            },
            child: Text(l.save),
          ),
        ],
      );
    },
  ).whenComplete(controller.dispose);
}
