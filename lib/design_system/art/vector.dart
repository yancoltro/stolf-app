import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:path_parsing/path_parsing.dart';

/// Elemento de uma ilustração vetorial.
///
/// As ilustrações são árvores imutáveis. Uma animação é uma função que devolve
/// a árvore de cada instante.
sealed class VectorNode {
  const VectorNode();
}

final class VectorGroup extends VectorNode {
  const VectorGroup(
    this.children, {
    this.dx = 0,
    this.dy = 0,
    this.scaleX = 1,
    this.scaleY = 1,
    this.rotation = 0,
    this.origin = Offset.zero,
    this.opacity = 1,
    this.clip,
  });

  final List<VectorNode> children;
  final double dx;
  final double dy;
  final double scaleX;
  final double scaleY;

  /// Em graus.
  final double rotation;

  /// Ponto fixo da escala e da rotação.
  final Offset origin;
  final double opacity;
  final String? clip;
}

final class VectorShape extends VectorNode {
  const VectorShape(
    this.data, {
    this.fill,
    this.stroke,
    this.strokeWidth = 1,
    this.reveal = 1,
  });

  /// Caminho no formato do atributo `d` do SVG.
  final String data;
  final Color? fill;
  final Color? stroke;
  final double strokeWidth;

  /// Parte do traço já desenhada, de 0 a 1.
  final double reveal;
}

final Map<String, Path> _pathCache = {};

/// Converte um caminho SVG. O resultado é reaproveitado, já que as animações
/// pedem os mesmos caminhos a cada quadro.
Path svgPath(String data) => _pathCache.putIfAbsent(data, () {
  final proxy = _PathBuilder();
  writeSvgPathDataToPath(data, proxy);
  return proxy.path;
});

final class _PathBuilder extends PathProxy {
  final Path path = Path();

  @override
  void close() => path.close();

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
}

/// Círculo no formato de caminho.
String circlePath(double cx, double cy, double r) => ellipsePath(cx, cy, r, r);

String ellipsePath(double cx, double cy, double rx, double ry) =>
    'M${cx - rx} $cy A$rx $ry 0 1 0 ${cx + rx} $cy '
    'A$rx $ry 0 1 0 ${cx - rx} $cy Z';

String rectPath(double x, double y, double width, double height) =>
    'M$x $y h$width v$height h${-width} Z';

final class VectorPainter extends CustomPainter {
  const VectorPainter(this.root, this.viewBox);

  final VectorNode root;
  final Rect viewBox;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / viewBox.width, size.height / viewBox.height)
      ..translate(-viewBox.left, -viewBox.top);
    _paint(canvas, root);
  }

  void _paint(Canvas canvas, VectorNode node) {
    switch (node) {
      case final VectorGroup group:
        if (group.opacity <= 0) return;
        if (group.opacity < 1) {
          canvas.saveLayer(
            null,
            Paint()..color = Color.fromRGBO(0, 0, 0, group.opacity),
          );
        } else {
          canvas.save();
        }
        canvas
          ..translate(group.dx, group.dy)
          ..translate(group.origin.dx, group.origin.dy)
          ..rotate(group.rotation * math.pi / 180)
          ..scale(group.scaleX, group.scaleY)
          ..translate(-group.origin.dx, -group.origin.dy);
        if (group.clip case final clip?) canvas.clipPath(svgPath(clip));
        for (final child in group.children) {
          _paint(canvas, child);
        }
        canvas.restore();
      case final VectorShape shape:
        final path = svgPath(shape.data);
        if (shape.fill case final fill?) {
          canvas.drawPath(path, Paint()..color = fill);
        }
        if (shape.stroke case final stroke? when shape.reveal > 0) {
          canvas.drawPath(
            shape.reveal >= 1 ? path : _revealed(path, shape.reveal),
            Paint()
              ..color = stroke
              ..style = PaintingStyle.stroke
              ..strokeWidth = shape.strokeWidth
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round,
          );
        }
    }
  }

  static Path _revealed(Path path, double fraction) {
    final result = Path();
    for (final metric in path.computeMetrics()) {
      result.addPath(
        metric.extractPath(0, metric.length * fraction),
        Offset.zero,
      );
    }
    return result;
  }

  @override
  bool shouldRepaint(VectorPainter oldDelegate) =>
      oldDelegate.root != root || oldDelegate.viewBox != viewBox;
}

/// Ilustração vetorial com tamanho fixo.
final class VectorPicture extends StatelessWidget {
  const VectorPicture({
    required this.root,
    required this.viewBox,
    required this.width,
    required this.height,
    super.key,
  });

  final VectorNode root;
  final Rect viewBox;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, height),
    painter: VectorPainter(root, viewBox),
  );
}

/// Quadro de uma animação. A [curve] vale deste quadro até o seguinte.
final class Keyframe {
  const Keyframe(this.at, this.value, [this.curve = Curves.linear]);

  final double at;
  final double value;
  final Curve curve;
}

/// Valor da animação no andamento [progress], de 0 a 1.
double interpolate(double progress, List<Keyframe> frames) {
  if (progress <= frames.first.at) return frames.first.value;
  for (var i = 1; i < frames.length; i++) {
    final from = frames[i - 1];
    final to = frames[i];
    if (progress < to.at) {
      final local = (progress - from.at) / (to.at - from.at);
      return from.value + (to.value - from.value) * from.curve.transform(local);
    }
  }
  return frames.last.value;
}

/// Andamento de um trecho que começa em [delay] e dura [duration] segundos.
double progressAt(
  double seconds, {
  required double delay,
  required double duration,
}) => ((seconds - delay) / duration).clamp(0.0, 1.0);
