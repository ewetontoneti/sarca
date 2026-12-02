import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/theme/sarca_colors.dart';

/// Coluna rolável que, quando [highlightIndex] muda, rola só a si mesma (nunca
/// o PageView de fora) até o item e o destaca por [duration]; depois chama
/// [onHighlightDone].
class HighlightScrollView extends StatefulWidget {
  const HighlightScrollView({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.itemSpacing,
    this.highlightIndex,
    this.onHighlightDone,
    this.activeIndex,
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 48),
    this.footer,
  });

  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final double itemSpacing;
  final int? highlightIndex;
  final VoidCallback? onHighlightDone;

  /// Item sendo lido em voz alta: destaque contínuo, rola quando muda.
  final int? activeIndex;
  final EdgeInsets padding;

  /// Depois do último item (ex.: botão de concluir o capítulo).
  final Widget? footer;

  static const duration = Duration(seconds: 2);

  @override
  State<HighlightScrollView> createState() => _HighlightScrollViewState();
}

class _HighlightScrollViewState extends State<HighlightScrollView> {
  final _controller = ScrollController();
  final _keys = <int, GlobalKey>{};
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(HighlightScrollView old) {
    super.didUpdateWidget(old);
    if (widget.highlightIndex != old.highlightIndex) _schedule();
    final a = widget.activeIndex;
    if (a != null && a != old.activeIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollTo(a));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _schedule() {
    _timer?.cancel();
    final i = widget.highlightIndex;
    if (i == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollTo(i));
    _timer = Timer(
      HighlightScrollView.duration,
      () => widget.onHighlightDone?.call(),
    );
  }

  void _scrollTo(int i) {
    final box = _keys[i]?.currentContext?.findRenderObject();
    if (box == null || !_controller.hasClients) return;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport == null) return;
    final p = _controller.position;
    final target = viewport
        .getOffsetToReveal(box, 0.15)
        .offset
        .clamp(p.minScrollExtent, p.maxScrollExtent);
    _controller.animateTo(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final hi = widget.highlightIndex, active = widget.activeIndex;
    return SingleChildScrollView(
      controller: _controller,
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < widget.itemCount; i++)
            AnimatedContainer(
              key: _keys.putIfAbsent(i, GlobalKey.new),
              duration: const Duration(milliseconds: 400),
              margin: EdgeInsets.only(bottom: widget.itemSpacing),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: i == hi || i == active
                    ? SarcaColors.chama.withValues(alpha: 0.3)
                    : null,
                borderRadius: BorderRadius.circular(6),
              ),
              child: widget.itemBuilder(context, i),
            ),
          ?widget.footer,
        ],
      ),
    );
  }
}
