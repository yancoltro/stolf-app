import 'package:flutter/widgets.dart';

import '../tokens.dart';
import 'vector.dart';

/// Ícones do app, desenhados em uma grade de 24 × 24.
enum AppIcon {
  collect('M6 10 A6 6 0 1 0 18 10 A6 6 0 1 0 6 10 Z M12 16v6 M12 7v6'),
  reports('M3 6l6-3 6 3 6-3v15l-6 3-6-3-6 3z M9 3v15M15 6v15'),
  equipment('M3 12 A9 9 0 1 0 21 12 A9 9 0 1 0 3 12 Z M12 12l4-4'),
  export('M12 3v12M7 10l5 5 5-5M4 20h16'),
  info(
    'M2.5 12 A9.5 9.5 0 1 0 21.5 12 A9.5 9.5 0 1 0 2.5 12 Z M12 11v6',
    dot: Offset(12, 7.5),
  ),
  layers('M4 7l8-4 8 4-8 4z M4 12l8 4 8-4 M4 17l8 4 8-4'),
  chevronRight('M9 6l6 6-6 6'),
  back('M15 5l-7 7 7 7'),
  undo('M9 14L4 9l5-5 M4 9h10.5a5.5 5.5 0 0 1 0 11H11'),
  check('M5 12.5l4.5 4.5L19 7.5'),
  close('M6 6l12 12M18 6L6 18'),
  expand('M9 4H4v5M15 4h5v5M9 20H4v-5M15 20h5v-5'),
  plus('M12 5v14M5 12h14'),
  minus('M5 12h14'),
  edit('M4 20l1-4L16 5l3 3L8 19z M13.5 7.5l3 3'),
  trash('M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13M10 11v5M14 11v5'),
  drive('M8 3h8l6 10-4 7H6l-4-7z M8 3l6 10H2M16 3l-6 10 4 7'),
  folder('M3 6h7l2 2h9v11H3z'),
  sheet(
    'M6 3h12a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2z '
    'M4 9h16M4 15h16M10 3v18',
  ),
  settings(
    'M9 12 A3 3 0 1 0 15 12 A3 3 0 1 0 9 12 Z '
    'M19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 '
    '0-1.8-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 '
    '1.7 1.7 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.8 '
    '1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1.1 1.7 1.7 0 0 '
    '0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.8.3H9a1.7 1.7 0 0 '
    '0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.8-.3l.1-'
    '.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.8V9a1.7 1.7 0 0 0 1.5 1H21a'
    '2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z',
  );

  const AppIcon(this.data, {this.dot});

  final String data;

  /// Ponto cheio, como o do "i" de informação.
  final Offset? dot;
}

/// Ícone de traço.
final class AppIconView extends StatelessWidget {
  const AppIconView(
    this.icon, {
    this.size = 22,
    this.color = AppColors.mata,
    this.weight = 2,
    super.key,
  });

  final AppIcon icon;
  final double size;
  final Color color;
  final double weight;

  @override
  Widget build(BuildContext context) => VectorPicture(
    width: size,
    height: size,
    viewBox: const Rect.fromLTWH(0, 0, 24, 24),
    root: VectorGroup([
      VectorShape(icon.data, stroke: color, strokeWidth: weight),
      if (icon.dot case final dot?)
        VectorShape(circlePath(dot.dx, dot.dy, 1.4), fill: color),
    ]),
  );
}
