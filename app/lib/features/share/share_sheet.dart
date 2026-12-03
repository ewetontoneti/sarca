import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../settings/reader_settings.dart';
import '../supporter/supporter_gate.dart';
import '../supporter/supporter_providers.dart';
import 'share_service.dart';
import 'share_templates.dart';
import 'verse_image.dart';

/// Chave do último modelo usado.
const kShareTemplatePref = 'share.template';

/// Folha para compartilhar o versículo como imagem: a escolhida em destaque,
/// as miniaturas (6 grátis + 34 do Apoiador, com cadeado para quem não
/// apoia) e o botão Compartilhar.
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
  late ShareTemplate _template = effectiveShareTemplate(
    ref.read(sharedPreferencesProvider).getString(kShareTemplatePref),
    supporter: ref.read(isSupporterProvider),
  );
  bool _sharing = false;

  Future<void> _select(ShareTemplate t) async {
    if (t.premium &&
        !await ensureSupporter(context, ref, SupporterExtra.premiumImages)) {
      return;
    }
    if (!mounted) return;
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
    final supporter = ref.watch(isSupporterProvider);
    final templates = allShareTemplates();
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
                itemCount: templates.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final t = templates[i];
                  final selected = t.id == _template.id;
                  final locked = t.premium && !supporter;
                  return Semantics(
                    label: locked ? '${t.name} (${l.supporterOnly})' : t.name,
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
                          child: Stack(
                            fit: StackFit.passthrough,
                            children: [
                              _image(t),
                              if (locked)
                                Positioned(
                                  right: 4,
                                  top: 4,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.surface,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(3),
                                      child: Icon(
                                        Icons.lock_outline,
                                        size: 16,
                                        color: theme.colorScheme.onSurface,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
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
