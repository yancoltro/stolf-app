import 'package:flutter/widgets.dart';

import '../design_system/tokens.dart';

/// Página rolável com largura máxima. Um [footer] fica preso embaixo.
final class PageFrame extends StatelessWidget {
  const PageFrame({
    required this.children,
    this.footer,
    this.maxWidth = 640,
    super.key,
  });

  final List<Widget> children;
  final Widget? footer;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final side = isWide(context) ? 28.0 : 20.0;
    Widget framed(Widget child) => Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(side, 20, side, 16),
            child: framed(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: children,
              ),
            ),
          ),
        ),
        if (footer case final footer?)
          Padding(
            padding: EdgeInsets.fromLTRB(side, 0, side, 14),
            child: framed(SizedBox(width: double.infinity, child: footer)),
          ),
      ],
    );
  }
}
