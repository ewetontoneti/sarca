import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../settings/reader_settings.dart';
import 'share_service.dart';
import 'share_templates.dart';
import 'verse_image.dart';

/// Chave do último modelo usado.
const kShareTemplatePref = 'share.template';

/// Folha para compartilhar o versículo como imagem: a escolhida em destaque,
/// as 6 miniaturas lado a lado e o botão Compartilhar.
Future<void> showShareSheet(
  BuildContext context, {
  required String text,
  required String reference,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => ShareSheet(text: text, reference: reference),
);

class ShareSheet extends ConsumerStatefulWidget {
  const ShareSheet({super.key, required this.text, required this.reference});

  final String text;
  final String reference;

  @override
  ConsumerState<ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends ConsumerState<ShareSheet> {
  final _imageKey = GlobalKey();
  late ShareTemplate _template = shareTemplateById(
    ref.read(sharedPreferencesProvider).getString(kShareTemplatePref),
  );
  bool _sharing = false;

  void _select(ShareTemplate t) {
    setState(() => _template = t);
    ref.read(sharedPreferencesProvider).setString(kShareTemplatePref, t.id);
  }

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      await ref
          .read(shareServiceProvider)
          .shareVerseImage(
            text: widget.text,
            reference: widget.reference,
            template: _template,
            render: () => captureBoundary(_imageKey),
          );
    } catch (_) {
      if (mounted) {
        final l = AppLocalizations.of(context);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.shareError)));
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Widget _image(ShareTemplate t, {Key? key}) => FittedBox(
    child: RepaintBoundary(
      key: key,
      child: VerseImage(
        text: widget.text,
        reference: widget.reference,
        template: t,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final previewHeight = min(MediaQuery.sizeOf(context).height * 0.32, 360.0);
    // Rola se não couber (tela pequena ou letra do aparelho grande).
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.shareImage, style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            SizedBox(
              height: previewHeight,
              child: Center(
                child: AspectRatio(
                  aspectRatio: kVerseImageSize.aspectRatio,
                  child: _image(_template, key: _imageKey),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 104,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: kShareTemplates.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final t = kShareTemplates[i];
                  final selected = t.id == _template.id;
                  return Semantics(
                    label: t.name,
                    button: true,
                    selected: selected,
                    excludeSemantics: true,
                    child: InkWell(
                      key: ValueKey('template-${t.id}'),
                      enableFeedback: false,
                      onTap: () => _select(t),
                      child: Container(
                        width: 80,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            width: 3,
                            color: selected
                                ? theme.colorScheme.primary
                                : Colors.transparent,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: _image(t),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: _sharing ? null : _share,
              icon: const Icon(Icons.share),
              label: Text(l.share),
            ),
          ],
        ),
      ),
    );
  }
}
