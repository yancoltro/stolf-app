import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import '../design_system/art/dash_path.dart';
import '../design_system/tokens.dart';
import 'scene.dart';

/// Mede textos com o motor do Flutter.
double measureText(String text, double size, FontWeight weight) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: appText(size, weight: weight, tabular: true),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// Desenha uma cena. Não conhece dados nem regras do gráfico.
final class ChartPainter extends CustomPainter {
  const ChartPainter(this.scene);

  final ChartScene scene;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / scene.size.width);
    for (final mark in scene.marks) {
      _paintMark(canvas, mark);
    }
  }

  void _paintMark(Canvas canvas, ChartMark mark) => switch (mark) {
    final BoxMark box => _paintBox(canvas, box),
    final LineMark line => _strokePath(
      canvas,
      Path()
        ..moveTo(line.from.dx, line.from.dy)
        ..lineTo(line.to.dx, line.to.dy),
      _stroke(line.color, line.width),
      line.dash,
    ),
    final PolylineMark line => canvas.drawPath(
      Path()..addPolygon(line.points, false),
      _stroke(line.color, line.width)..strokeJoin = StrokeJoin.round,
    ),
    final SoilAreaMark area => _paintSoil(canvas, area),
    final DotMark dot => _paintDot(canvas, dot),
    final LabelMark label => _paintLabel(canvas, label),
  };

  void _paintBox(Canvas canvas, BoxMark box) {
    final shape = RRect.fromRectAndRadius(
      box.rect,
      Radius.circular(box.radius),
    );
    if (box.fill case final fill?) {
      canvas.drawRRect(shape, Paint()..color = fill);
    }
    if (box.stroke case final stroke?) {
      _strokePath(
        canvas,
        Path()..addRRect(shape),
        _stroke(stroke, box.strokeWidth),
        box.dash,
      );
    }
  }

  void _paintDot(Canvas canvas, DotMark dot) {
    if (dot.fill case final fill?) {
      canvas.drawCircle(dot.center, dot.radius, Paint()..color = fill);
    }
    if (dot.stroke case final stroke?) {
      canvas.drawCircle(
        dot.center,
        dot.radius,
        _stroke(stroke, dot.strokeWidth),
      );
    }
  }

  void _paintSoil(Canvas canvas, SoilAreaMark area) {
    final path = Path()..addPolygon(area.outline, true);
    final bounds = path.getBounds();
    canvas
      ..drawPath(path, Paint()..color = const Color(0xFFF1E7D9))
      ..save()
      ..clipPath(path);
    final hatch = _stroke(AppColors.terra.withValues(alpha: 0.5), 1.4);
    const spacing = 6 * math.sqrt2;
    for (
      var start = bounds.left - bounds.height;
      start < bounds.right;
      start += spacing
    ) {
      canvas.drawLine(
        Offset(start, bounds.bottom),
        Offset(start + bounds.height, bounds.top),
        hatch,
      );
    }
    canvas.restore();
  }

  void _paintLabel(Canvas canvas, LabelMark label) {
    void draw(TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: label.text, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      final dx = switch (label.anchor) {
        LabelAnchor.start => 0.0,
        LabelAnchor.middle => -painter.width / 2,
        LabelAnchor.end => -painter.width,
      };
      final dy = -painter.computeDistanceToActualBaseline(
        TextBaseline.alphabetic,
      );
      painter
        ..paint(canvas, Offset(dx, dy))
        ..dispose();
    }

    final style = appText(
      label.size,
      weight: label.weight,
      color: label.color,
      tabular: true,
    );
    canvas
      ..save()
      ..translate(label.position.dx, label.position.dy);
    if (label.vertical) canvas.rotate(-math.pi / 2);
    if (label.halo) {
      draw(
        TextStyle(
          fontFamily: style.fontFamily,
          fontSize: style.fontSize,
          fontWeight: style.fontWeight,
          fontFeatures: style.fontFeatures,
          foreground: _stroke(AppColors.surface, 2.5)
            ..strokeJoin = StrokeJoin.round,
        ),
      );
    }
    draw(style);
    canvas.restore();
  }

  static Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;

  static void _strokePath(
    Canvas canvas,
    Path path,
    Paint paint,
    List<double> dash,
  ) => canvas.drawPath(dash.isEmpty ? path : dashPath(path, dash), paint);

  @override
  bool shouldRepaint(ChartPainter oldDelegate) => oldDelegate.scene != scene;
}
