import 'package:flutter/widgets.dart';

import '../design_system/tokens.dart';

/// Espaço em volta do conteúdo, igual em todas as telas.
EdgeInsets pagePadding(BuildContext context) => isWide(context)
    ? const EdgeInsets.symmetric(horizontal: 28, vertical: 24)
    : const EdgeInsets.fromLTRB(20, 20, 20, 16);

/// Tela rolável em uma coluna. Cada item ocupa a largura toda, e o [footer]
/// fica preso embaixo.
final class PageFrame extends StatelessWidget {
  const PageFrame({required this.children, this.footer, super.key});

  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final padding = pagePadding(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: children,
            ),
          ),
        ),
        if (footer case final footer?)
          Padding(padding: padding.copyWith(top: 0, bottom: 14), child: footer),
      ],
    );
  }
}
