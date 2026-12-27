import 'package:flutter/painting.dart';

import '../design_system/tokens.dart';
import '../domain/soil_class.dart';
import '../state/settings.dart';
import 'legend.dart';
import 'scene.dart';

/// Títulos dos eixos: resistência no topo e profundidade na lateral.
List<ChartMark> axisTitles(
  Rect plot, {
  required double titleY,
  required double depthTitleX,
}) => [
  LabelMark(
    'Resistência (MPa)',
    Offset(plot.center.dx, titleY),
    anchor: LabelAnchor.middle,
    weight: FontWeight.w800,
  ),
  LabelMark(
    'Profundidade (cm)',
    Offset(depthTitleX, plot.center.dy),
    anchor: LabelAnchor.middle,
    weight: FontWeight.w800,
    vertical: true,
  ),
];

/// Legenda das classes de resistência.
final classLegend = [
  for (final soilClass in SoilClass.values)
    LegendItem(
      color: soilClass.color,
      label: soilClass.label,
      shortDetail: soilClass.shortRange,
      longDetail: soilClass.longRange,
    ),
];

/// Legenda na posição escolhida pelo usuário.
List<ChartMark> legendMarks(
  List<LegendItem> items, {
  required LegendPosition position,
  required Rect plot,
  required Size size,
  required int perRow,
  required bool round,
  required TextMeasure measure,
}) => switch (position) {
  LegendPosition.none => const [],
  LegendPosition.top => horizontalLegend(
    items,
    centerX: size.width / 2,
    top: 2,
    perRow: perRow,
    round: round,
    measure: measure,
  ),
  LegendPosition.bottom => horizontalLegend(
    items,
    centerX: size.width / 2,
    top: plot.bottom + 10,
    perRow: perRow,
    round: round,
    measure: measure,
  ),
  LegendPosition.right => verticalLegend(
    items,
    left: plot.right + 20,
    top: plot.top + 6,
    availableHeight: plot.height - 6,
    round: round,
  ),
};

/// Faixa que destaca a camada tocada.
ChartMark tipBand(Rect band) => BoxMark(
  band,
  fill: AppColors.mata.withValues(alpha: 0.07),
  stroke: AppColors.mata.withValues(alpha: 0.35),
  dash: const [2, 2],
);
