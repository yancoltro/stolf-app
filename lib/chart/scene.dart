import 'package:flutter/painting.dart';

import 'depth_window.dart';

/// Elemento desenhado no gráfico. As telas montam a cena com funções puras e
/// o pintor só percorre a lista.
sealed class ChartMark {
  const ChartMark();
}

final class BoxMark extends ChartMark {
  const BoxMark(
    this.rect, {
    this.radius = 0,
    this.fill,
    this.stroke,
    this.strokeWidth = 1,
    this.dash = const [],
  });

  final Rect rect;
  final double radius;
  final Color? fill;
  final Color? stroke;
  final double strokeWidth;
  final List<double> dash;
}

final class LineMark extends ChartMark {
  const LineMark(
    this.from,
    this.to, {
    required this.color,
    this.width = 1,
    this.dash = const [],
  });

  final Offset from;
  final Offset to;
  final Color color;
  final double width;
  final List<double> dash;
}

final class PolylineMark extends ChartMark {
  const PolylineMark(this.points, {required this.color, required this.width});

  final List<Offset> points;
  final Color color;
  final double width;
}

/// Área com hachura de solo.
final class SoilAreaMark extends ChartMark {
  const SoilAreaMark(this.outline);

  final List<Offset> outline;
}

final class DotMark extends ChartMark {
  const DotMark(
    this.center, {
    required this.radius,
    this.fill,
    this.stroke,
    this.strokeWidth = 1,
  });

  final Offset center;
  final double radius;
  final Color? fill;
  final Color? stroke;
  final double strokeWidth;
}

enum LabelAnchor { start, middle, end }

final class LabelMark extends ChartMark {
  const LabelMark(
    this.text,
    this.position, {
    this.size = 9,
    this.weight = FontWeight.w400,
    this.color = const Color(0xFF44584A),
    this.anchor = LabelAnchor.start,
    this.halo = false,
    this.vertical = false,
  });

  final String text;

  /// Ponto de ancoragem na linha de base do texto.
  final Offset position;
  final double size;
  final FontWeight weight;
  final Color color;
  final LabelAnchor anchor;

  /// Contorno branco, para o texto ser legível sobre linhas.
  final bool halo;

  /// Texto girado, lido de baixo para cima.
  final bool vertical;
}

/// Linha do balão que aparece ao tocar em uma camada.
final class TipRow {
  const TipRow({
    required this.dot,
    required this.value,
    required this.soilClass,
    this.name = '',
  });

  final Color dot;
  final String name;
  final String value;
  final String soilClass;
}

/// Balão da camada tocada. Fica centralizado na horizontal, logo abaixo da
/// faixa da camada.
final class ChartTip {
  const ChartTip({
    required this.title,
    required this.rows,
    required this.band,
    this.footnote,
  });

  final String title;
  final List<TipRow> rows;
  final Rect band;
  final String? footnote;
}

final class ChartScene {
  const ChartScene({
    required this.size,
    required this.plot,
    required this.window,
    required this.marks,
    this.tip,
  });

  final Size size;

  /// Retângulo dos dados, sem eixos nem legenda.
  final Rect plot;
  final DepthWindow window;
  final List<ChartMark> marks;
  final ChartTip? tip;

  /// Profundidade na altura [y] da cena.
  double depthAt(double y) =>
      window.fromCm + (y - plot.top) / plot.height * window.spanCm;
}

/// Largura de um texto do gráfico. É injetada para que a montagem da cena não
/// dependa do motor de texto.
typedef TextMeasure = double Function(
  String text,
  double size,
  FontWeight weight,
);
