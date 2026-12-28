import 'package:flutter/widgets.dart';

import '../design_system/tokens.dart';

/// Espaço em volta do conteúdo, igual em todas as telas.
EdgeInsets pagePadding(BuildContext context) => isWide(context)
    ? const EdgeInsets.symmetric(horizontal: 28, vertical: 24)
    : const EdgeInsets.fromLTRB(20, 20, 20, 16);

/// Largura do conteúdo em uma janela com [screenWidth], igual em todas as telas
/// do app: mais larga em monitores, menor em notebooks e tablets deitados. Em
/// tablets em pé e celulares, o conteúdo ocupa a tela toda.
double pageMaxWidthFor(double screenWidth) => switch (screenWidth) {
  >= largeBreakpoint => 800,
  >= wideBreakpoint => 640,
  _ => double.infinity,
};

/// Centraliza o conteúdo de uma tela na largura comum a todas. O que sobra
/// fica dividido entre os dois lados.
final class PageWidth extends StatelessWidget {
  const PageWidth({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: pageMaxWidthFor(MediaQuery.sizeOf(context).width),
      ),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}

/// Tela rolável em uma coluna. Cada item ocupa a largura do conteúdo, e o
/// [footer] fica preso embaixo.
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
            child: PageWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: children,
              ),
            ),
          ),
        ),
        if (footer case final footer?)
          Padding(
            padding: padding.copyWith(top: 0, bottom: 14),
            child: PageWidth(child: footer),
          ),
      ],
    );
  }
}
