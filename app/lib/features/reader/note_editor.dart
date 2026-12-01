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
  return showDialog<void>(
    context: context,
    // Toque fora não fecha: o texto digitado nunca some sem querer.
    barrierDismissible: false,
    builder: (_) => _NoteEditorDialog(
      reference: reference,
      initial: initial,
      onSave: onSave,
    ),
  );
}

/// O diálogo é dono do controlador e só o descarta quando sai da árvore
/// (depois da animação de fechamento), nunca antes.
class _NoteEditorDialog extends StatefulWidget {
  const _NoteEditorDialog({
    required this.reference,
    required this.initial,
    required this.onSave,
  });

  final String reference;
  final String? initial;
  final Future<void> Function(String text) onSave;

  @override
  State<_NoteEditorDialog> createState() => _NoteEditorDialogState();
}

class _NoteEditorDialogState extends State<_NoteEditorDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial ?? '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _saveAndClose(String text) async {
    await widget.onSave(text);
    if (mounted) Navigator.of(context).pop();
  }

  bool get _changed => _controller.text.trim() != (widget.initial ?? '').trim();

  Future<void> _confirmDiscard() async {
    final l = AppLocalizations.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.discardNoteTitle),
        content: Text(l.discardNoteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(l.keepEditing),
          ),
          TextButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(l.discard),
          ),
        ],
      ),
    );
    if ((discard ?? false) && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // O voltar do Android pergunta antes de descartar um texto alterado.
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => PopScope(
        canPop: !_changed,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmDiscard();
        },
        child: _dialog(context, l),
      ),
    );
  }

  Widget _dialog(BuildContext context, AppLocalizations l) {
    return AlertDialog(
      title: Text(widget.reference),
      content: TextField(
        controller: _controller,
        autofocus: true,
        minLines: 3,
        maxLines: 8,
        maxLength: kMaxNoteLength,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: l.notePlaceholder),
      ),
      actions: [
        if (widget.initial != null)
          TextButton(
            onPressed: () => _saveAndClose(''),
            child: Text(l.deleteNote),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => _saveAndClose(_controller.text),
          child: Text(l.save),
        ),
      ],
    );
  }
}
