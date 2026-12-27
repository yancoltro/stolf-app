import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../core/format.dart';
import '../design_system/tokens.dart';
import '../domain/profile.dart';
import '../domain/soil_class.dart';
import '../state/settings.dart';
import 'axis.dart';
import 'depth_window.dart';
import 'legend.dart';
import 'scene.dart';

/// Maior resistência representada na largura do perfil ao vivo.
const liveMaximumMpa = 6;

/// Menor trecho visível com zoom.
const liveMinimumSpanCm = 5.0;

const _left = 44.0;
const _axisHeight = 28.0;
const _emptyRow = Color(0xFFE9EEE2);

/// Profundidade total do perfil ao vivo: 60 cm, ou mais se a haste passou.
double liveExtentCm(double maxDepthCm) =>
    math.max(12, (maxDepthCm / standardLayerCm).ceil()) * standardLayerCm;

/// Monta o perfil ao vivo: uma barra por camada de 5 cm.
ChartScene buildLiveScene({
  required MeasuredProfile profile,
  required LiveChartSettings settings,
  required Size size,
  required TextMeasure measure,
  DepthWindow? window,
  double? tipDepthCm,
}) {
  final maxDepth = maxDepthOf(profile);
  final extent = liveExtentCm(maxDepth);
  final view = window ?? DepthWindow.full(extent);
  final insets = legendInsets(settings.legend, topSpace: 18, bottomSpace: 18);
  final legendWidth = settings.legend == LegendPosition.right ? 62.0 : 0.0;
  final plot = Rect.fromLTRB(
    _left,
    insets.top + _axisHeight,
    size.width - 32 - legendWidth,
    size.height - insets.bottom - 6,
  );
  double x(double mpa) =>
      plot.left + math.min(mpa, liveMaximumMpa) / liveMaximumMpa * plot.width;
  double y(double cm) =>
      plot.top + (cm - view.fromCm) / view.spanCm * plot.height;

  final layers = completeLayersOf(profile);
  final rowHeight = standardLayerCm / view.spanCm * plot.height;
  final labelEvery = (12 / rowHeight).ceil();
  final rowCount = (extent / standardLayerCm).round();
  final references = settings.references.megapascals;

  final rows = <ChartMark>[];
  for (var i = 0; i < rowCount; i++) {
    final from = i * standardLayerCm;
    final to = from + standardLayerCm;
    if (to <= view.fromCm + 1e-9 || from >= view.toCm - 1e-9) continue;
    final top = y(math.max(from, view.fromCm));
    final height = y(math.min(to, view.toCm)) - top;
    final layer = i < layers.length ? layers[i] : null;
    final width = layer == null
        ? plot.width
        : math.max(3.0, x(layer.megapascals) - plot.left);
    final textY = top + height / 2 + 3.2;
    rows.add(
      BoxMark(
        Rect.fromLTWH(
          plot.left,
          top,
          width,
          math.max(1, height - (height > 6 ? 2 : 1)),
        ),
        radius: 2,
        fill: switch (layer) {
          null => _emptyRow,
          Layer(:final megapascals) =>
            settings.classColors
                ? classify(megapascals).color
                : AppColors.folha,
        },
      ),
    );
    if (i % labelEvery == 0 && from >= view.fromCm - 1e-9) {
      rows.add(
        LabelMark(
          compact(from),
          Offset(plot.left - 6, textY),
          anchor: LabelAnchor.end,
        ),
      );
    }
    if (layer != null && settings.showValues && height >= 7) {
      rows.add(
        LabelMark(
          decimal(layer.megapascals, 1),
          Offset(plot.left + width + 4, textY),
          weight: FontWeight.w700,
          color: AppColors.mata,
          halo: true,
        ),
      );
    }
  }

  final legend = settings.classColors
      ? classLegend
      : const [
          LegendItem(
            color: AppColors.folha,
            label: 'RP (MPa)',
            shortDetail: 'por camada',
            longDetail: 'por camada',
          ),
        ];

  final tipLayer = tipDepthCm == null || !view.contains(tipDepthCm)
      ? null
      : layers
            .where((l) => tipDepthCm >= l.fromCm && tipDepthCm < l.toCm)
            .firstOrNull;
  final tip = tipLayer == null
      ? null
      : ChartTip(
          title: depthRange(tipLayer.fromCm, tipLayer.toCm),
          rows: [
            TipRow(
              dot: classify(tipLayer.megapascals).color,
              value: megapascals(tipLayer.megapascals),
              soilClass: classify(tipLayer.megapascals).label,
            ),
          ],
          footnote: 'N = ${decimal(tipLayer.impactsPerDm, 1)} golpes/dm',
          band: Rect.fromLTRB(
            plot.left,
            y(math.max(tipLayer.fromCm, view.fromCm)),
            plot.right,
            y(math.min(tipLayer.toCm, view.toCm)),
          ),
        );

  return ChartScene(
    size: size,
    plot: plot,
    window: view,
    tip: tip,
    marks: [
      ...axisTitles(plot, titleY: insets.top + 9, depthTitleX: 14),
      for (var mpa = 0; mpa <= liveMaximumMpa; mpa++)
        LabelMark(
          '$mpa',
          Offset(x(mpa.toDouble()), plot.top - 5),
          anchor: LabelAnchor.middle,
          weight: references.contains(mpa) ? FontWeight.w800 : FontWeight.w400,
          color: references.contains(mpa)
              ? _referenceStyle(mpa).color
              : AppColors.textMuted,
        ),
      // As linhas ficam atrás dos valores e à frente das barras.
      ...rows.whereType<BoxMark>(),
      if (settings.verticalLines)
        for (var mpa = 0; mpa <= liveMaximumMpa; mpa++)
          if (!references.contains(mpa))
            LineMark(
              Offset(x(mpa.toDouble()), plot.top - 2),
              Offset(x(mpa.toDouble()), plot.bottom),
              color: AppColors.mata.withValues(alpha: 0.13),
            ),
      for (final mpa in references)
        LineMark(
          Offset(x(mpa.toDouble()), plot.top - 2),
          Offset(x(mpa.toDouble()), plot.bottom),
          color: _referenceStyle(mpa).color,
          dash: _referenceStyle(mpa).dash,
          width: 1.2,
        ),
      ...rows.whereType<LabelMark>(),
      ...legendMarks(
        legend,
        position: settings.legend,
        plot: plot,
        size: size,
        perRow: 5,
        round: false,
        measure: measure,
      ),
      if (tip != null) tipBand(tip.band),
    ],
  );
}

({Color color, List<double> dash}) _referenceStyle(int mpa) => mpa >= 4
    ? (color: AppColors.warning, dash: const [1.5, 2.5])
    : (color: AppColors.terra, dash: const [3, 3]);
