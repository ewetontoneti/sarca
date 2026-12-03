import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/prayer/prayer_database.dart';
import '../../l10n/app_localizations.dart';
import 'prayer_list_screen.dart';

/// Novo pedido ([id] nulo) ou edição de um pedido do diário.
class PrayerEditorScreen extends ConsumerStatefulWidget {
  const PrayerEditorScreen({super.key, this.id});
  final String? id;

  @override
  ConsumerState<PrayerEditorScreen> createState() => _PrayerEditorState();
}

class _PrayerEditorState extends ConsumerState<PrayerEditorScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  bool _loaded = false;
  bool _missingTitle = false;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/eu/oracao');
    }
  }

  Future<void> _run(Future<void> Function(PrayerRepository r) work) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await work(await ref.read(prayerRepositoryProvider.future));
      if (mounted) _back();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Título e texto da tela; null (e mostra o aviso) se falta o título.
  (String, String)? _fields() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _missingTitle = true);
      return null;
    }
    return (title, _body.text.trim());
  }

  Future<void> _save() async {
    final f = _fields();
    if (f == null) return;
    final (title, body) = f;
    final id = widget.id;
    await _run(
      (r) => id == null
          ? r.addPrayer(title, body)
          : r.updatePrayer(id, title: title, body: body),
    );
  }

  /// Marca/desmarca "respondido" sem perder o que foi mudado no texto.
  Future<void> _saveAnd(
    String id,
    Future<void> Function(PrayerRepository r) then,
  ) async {
    final f = _fields();
    if (f == null) return;
    final (title, body) = f;
    await _run((r) async {
      await r.updatePrayer(id, title: title, body: body);
      await then(r);
    });
  }

  Future<void> _answered(String id) async {
    // null = desistiu; texto vazio = sem nota.
    final note = await showDialog<String>(
      context: context,
      builder: (_) => const _AnswerDialog(),
    );
    if (note == null) return;
    await _saveAnd(id, (r) => r.markAnswered(id, note.isEmpty ? null : note));
  }

  Future<void> _delete(String id) async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        content: Text(l.prayerDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(d).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(d).pop(true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok == true) await _run((r) => r.deletePrayer(id));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final id = widget.id;
    final prayers = ref.watch(prayersProvider).value;
    final current = id == null
        ? null
        : prayers?.where((p) => p.id == id).firstOrNull;
    if (!_loaded && (id == null || current != null)) {
      _loaded = true;
      _title.text = current?.title ?? '';
      _body.text = current?.body ?? '';
    }
    return Scaffold(
      appBar: AppBar(title: Text(id == null ? l.prayerNew : l.prayerEdit)),
      body: id != null && current == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                TextField(
                  controller: _title,
                  autofocus: id == null,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) {
                    if (_missingTitle) setState(() => _missingTitle = false);
                  },
                  decoration: InputDecoration(
                    labelText: l.prayerTitleLabel,
                    errorText: _missingTitle ? l.prayerTitleRequired : null,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _body,
                  minLines: 3,
                  maxLines: 8,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l.prayerBodyLabel,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  onPressed: _busy ? null : _save,
                  child: Text(l.save),
                ),
                if (current != null) ...[
                  const SizedBox(height: 8),
                  if (current.answeredAt == null)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                      ),
                      onPressed: _busy ? null : () => _answered(current.id),
                      child: Text(l.prayerGodAnswered),
                    )
                  else
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                      ),
                      onPressed: _busy
                          ? null
                          : () => _saveAnd(
                              current.id,
                              (r) => r.unmarkAnswered(current.id),
                            ),
                      child: Text(l.prayerBackToPraying),
                    ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                    onPressed: _busy ? null : () => _delete(current.id),
                    icon: const Icon(Icons.delete_outline),
                    label: Text(l.prayerDelete),
                  ),
                ],
              ],
            ),
    );
  }
}

/// Pergunta como Deus respondeu (nota opcional). O campo vive enquanto a
/// janela existe, inclusive durante a animação de fechar.
class _AnswerDialog extends StatefulWidget {
  const _AnswerDialog();

  @override
  State<_AnswerDialog> createState() => _AnswerDialogState();
}

class _AnswerDialogState extends State<_AnswerDialog> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.prayerGodAnswered),
      content: TextField(
        controller: _note,
        autofocus: true,
        maxLines: 3,
        minLines: 1,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: l.prayerAnswerNoteLabel),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_note.text.trim()),
          child: Text(l.save),
        ),
      ],
    );
  }
}
