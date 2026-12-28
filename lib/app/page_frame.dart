import 'package:flutter/widgets.dart';

import '../design_system/page_layout.dart';

/// O que uma tela mostra. O [footer] fica preso embaixo.
final class PageContent {
  const PageContent({required this.children, this.footer});

  final List<Widget> children;
  final Widget? footer;
}

/// Tela rolável, com a largura e as margens de todas as outras.
final class PageFrame extends StatelessWidget {
  const PageFrame({required this.builder, super.key});

  final PageContent Function(PageLayout layout) builder;

  @override
  Widget build(BuildContext context) {
    final padding = pagePadding(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final content = builder(pageLayoutOf(context, constraints.maxWidth));
        return Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: padding,
                child: PageWidth(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: content.children,
                  ),
                ),
              ),
            ),
            if (content.footer case final footer?)
              Padding(
                padding: padding.copyWith(top: 0, bottom: 14),
                child: PageWidth(child: footer),
              ),
          ],
        );
      },
    );
  }
}
