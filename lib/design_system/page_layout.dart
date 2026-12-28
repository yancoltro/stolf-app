import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// Largura do conteúdo, a mesma em todas as telas: ao trocar de aba, os
/// títulos e as margens ficam no lugar.
const pageMaxWidth = 1200.0;

/// Largura a partir da qual duas colunas cabem lado a lado.
const _columnsMinWidth = 720.0;

/// Espaço entre as duas colunas e entre um cartão e o de baixo.
const _columnGap = 24.0;
const _cardGap = 12.0;

/// Como uma tela distribui o conteúdo.
enum PageLayout {
  /// Uma coluna: celular, e tablet em pé.
  stacked,

  /// Duas colunas: computador, e tablet deitado.
  columns,
}

/// Distribuição para uma tela com [width] de largura, já sem o menu lateral.
PageLayout pageLayoutOf(BuildContext context, double width) =>
    width >= _columnsMinWidth && !isUpright(context)
    ? PageLayout.columns
    : PageLayout.stacked;

/// Espaço em volta do conteúdo.
EdgeInsets pagePadding(BuildContext context) => isWide(context)
    ? const EdgeInsets.symmetric(horizontal: 28, vertical: 24)
    : const EdgeInsets.fromLTRB(20, 20, 20, 16);

/// Centraliza o conteúdo na largura das telas.
final class PageWidth extends StatelessWidget {
  const PageWidth({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: pageMaxWidth),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}

/// Duas colunas lado a lado, do mesmo tamanho ou com a primeira fixa.
final class PageColumns extends StatelessWidget {
  const PageColumns({
    required this.first,
    required this.second,
    this.firstWidth,
    super.key,
  });

  final List<Widget> first;
  final List<Widget> second;
  final double? firstWidth;

  static Widget _column(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: _cardGap,
    children: children,
  );

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: _columnGap,
    children: [
      switch (firstWidth) {
        final width? => SizedBox(width: width, child: _column(first)),
        null => Expanded(child: _column(first)),
      },
      Expanded(child: _column(second)),
    ],
  );
}

/// Cartões em uma ou duas colunas, na ordem de leitura.
final class CardGrid extends StatelessWidget {
  const CardGrid({required this.layout, required this.children, super.key});

  final PageLayout layout;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = switch (layout) {
        PageLayout.stacked => constraints.maxWidth,
        PageLayout.columns => (constraints.maxWidth - _columnGap) / 2,
      };
      return Wrap(
        spacing: _columnGap,
        runSpacing: _cardGap,
        children: [
          for (final child in children)
            SizedBox(key: child.key, width: width, child: child),
        ],
      );
    },
  );
}
