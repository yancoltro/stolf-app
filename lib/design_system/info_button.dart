import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'art/icons.dart';
import 'buttons.dart';
import 'pressable.dart';
import 'tokens.dart';

/// Botão "i", para o que ajuda na primeira vez e depois só ocuparia espaço.
/// Abre um balão, que fecha com um toque em qualquer lugar ou com Esc.
final class InfoButton extends StatelessWidget {
  const InfoButton({
    required this.label,
    required this.title,
    required this.paragraphs,
    super.key,
  });

  /// Nome do botão para leitores de tela.
  final String label;
  final String title;
  final List<String> paragraphs;

  void _open(BuildContext context) {
    final box = context.findRenderObject()! as RenderBox;
    final anchor = box.localToGlobal(Offset.zero) & box.size;
    Navigator.of(context, rootNavigator: true).push(
      RawDialogRoute<void>(
        barrierDismissible: true,
        barrierLabel: 'Fechar',
        barrierColor: null,
        transitionDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 120),
        pageBuilder: (_, _, _) => CustomSingleChildLayout(
          delegate: _BubblePlacement(anchor),
          child: _Bubble(title: title, paragraphs: paragraphs),
        ),
        transitionBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AppIconButton(
    icon: AppIcon.info,
    label: label,
    onPressed: () => _open(context),
  );
}

/// Embaixo do botão, sem sair da tela. Sem espaço embaixo, vai para cima.
final class _BubblePlacement extends SingleChildLayoutDelegate {
  const _BubblePlacement(this.anchor);

  final Rect anchor;

  static const _maxWidth = 270.0;
  static const _margin = 16.0;
  static const _gap = 2.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: math.min(_maxWidth, constraints.maxWidth - 2 * _margin),
        maxHeight: constraints.maxHeight - 2 * _margin,
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final below = anchor.bottom + _gap;
    final fits = below + childSize.height <= size.height - _margin;
    return Offset(
      (anchor.center.dx - childSize.width / 2).clamp(
        _margin,
        size.width - _margin - childSize.width,
      ),
      fits ? below : math.max(_margin, anchor.top - _gap - childSize.height),
    );
  }

  @override
  bool shouldRelayout(_BubblePlacement old) => old.anchor != anchor;
}

final class _Bubble extends StatelessWidget {
  const _Bubble({required this.title, required this.paragraphs});

  final String title;
  final List<String> paragraphs;

  @override
  Widget build(BuildContext context) {
    final style = appText(12.5, color: AppColors.surface, height: 1.4);
    return Semantics(
      label: title,
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          boxShadow: [
            BoxShadow(
              color: Color(0x4D1E3A2A),
              offset: Offset(0, 8),
              blurRadius: 24,
            ),
          ],
        ),
        child: AppSurface(
          color: AppColors.mata,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Semantics(
              liveRegion: true,
              container: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    title,
                    style: style.copyWith(fontWeight: FontWeight.w800),
                  ),
                  for (final paragraph in paragraphs)
                    Text(paragraph, style: style),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
