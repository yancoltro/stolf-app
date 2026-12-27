import 'package:flutter/widgets.dart';

import '../design_system/pressable.dart';
import 'chart_painter.dart';
import 'depth_window.dart';
import 'scene.dart';

/// Monta a cena para um tamanho, um trecho de profundidade e uma camada
/// tocada.
typedef SceneBuilder = ChartScene Function(
  Size size, {
  DepthWindow? window,
  double? tipDepthCm,
});

/// Em telas largas os textos e traços crescem junto, até uma vez e meia.
double chartScaleFor(double width) => (width / 340).clamp(1.0, 1.5);

/// Gráfico dentro de um cartão. Um toque abre a tela cheia.
final class ChartPreview extends StatelessWidget {
  const ChartPreview({
    required this.buildScene,
    required this.height,
    required this.description,
    required this.onOpen,
    super.key,
  });

  final SceneBuilder buildScene;

  /// Altura na escala do gráfico, antes da ampliação de telas largas.
  final double height;

  /// Descrição do conteúdo para leitores de tela.
  final String description;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final scale = chartScaleFor(width);
      return Pressable(
        onPressed: onOpen,
        label: '$description Abrir em tela cheia.',
        child: CustomPaint(
          size: Size(width, height * scale),
          painter: ChartPainter(buildScene(Size(width / scale, height))),
        ),
      );
    },
  );
}
