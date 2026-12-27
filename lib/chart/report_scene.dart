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

/// O que o gráfico do relatório mostra.
sealed class ReportSubject {
  const ReportSubject();
}

final class SingleSubject extends ReportSubject {
  const SingleSubject(this.profile);
  final Profile profile;
}

final class ComparisonSubject extends ReportSubject {
  const ComparisonSubject(this.profiles);
  final List<ComparedProfile> profiles;
}

final class ComparedProfile {
  const ComparedProfile({
    required this.name,
    required this.profile,
    required this.color,
  });

  final String name;
  final Profile profile;
  final Color color;
}

const reportMinimumSpanCm = 4.0;

const _left = 30.0;
const _axisHeight = 30.0;
const _grid = Color(0xFFE3E8DA);
const _axis = Color(0xFF9AA690);
const _plotFill = Color(0xFFFAFBF7);
const _criticalFill = Color(0xFFFBF3DF);
const _textureGrid = Color(0xFF5E4630);
const _comparisonPerRow = 5;

/// Profundidade do eixo: 40 cm, ou o necessário para o ponto mais fundo.
double reportExtentCm(Iterable<Profile> profiles) => profiles
    .map((profile) => (maxDepthOf(profile) / 10 - 1e-9).ceil() * 10.0)
    .fold(40, math.max);

/// Monta o gráfico de resistência por profundidade do relatório.
ChartScene buildReportScene({
  required ReportSubject subject,
  required ReportChartSettings settings,
  required double extentCm,
  required Size size,
  required TextMeasure measure,
  DepthWindow? window,
  double? tipDepthCm,
}) {
  final view = window ?? DepthWindow.full(extentCm);
  final thickness = settings.layerCm.toDouble();
  final series = switch (subject) {
    SingleSubject(:final profile) => [
      (
        name: '',
        color: AppColors.mata,
        layers: layersOf(profile, thicknessCm: thickness),
      ),
    ],
    ComparisonSubject(:final profiles) => [
      for (final item in profiles)
        (
          name: item.name,
          color: item.color,
          layers: layersOf(item.profile, thicknessCm: thickness),
        ),
    ],
  };
  final legend = _legendOf(subject, settings);
  final perRow = switch (subject) {
    SingleSubject() => legend.length,
    ComparisonSubject() => _comparisonPerRow,
  };
  final extraRows = (legendRowCount(legend.length, perRow) - 1) * 15.0;
  final insets = legendInsets(
    settings.legend,
    topSpace: 18 + extraRows,
    bottomSpace: 20 + extraRows,
  );
  final legendWidth = settings.legend == LegendPosition.right ? 72.0 : 0.0;
  final plot = Rect.fromLTRB(
    _left,
    insets.top + _axisHeight,
    size.width - 24 - legendWidth,
    size.height - insets.bottom - 6,
  );

  final highest = series
      .expand((s) => s.layers)
      .map((layer) => layer.megapascals)
      .fold(0.0, math.max);
  final xMax = math.max(5, highest.ceil()).toDouble();
  double x(double mpa) => plot.left + mpa / xMax * plot.width;
  double y(double cm) =>
      plot.top + (cm - view.fromCm) / view.spanCm * plot.height;

  final step = switch (settings.step) {
    MpaStep.auto => xMax > 8 ? 2.0 : 1.0,
    MpaStep.half => 0.5,
    MpaStep.one => 1.0,
    MpaStep.two => 2.0,
  };
  final critical = settings.criticalMpa;
  final showCritical = switch (settings.verticalLines) {
    VerticalLines.all || VerticalLines.criticalOnly => critical <= xMax,
    VerticalLines.none => false,
  };
  final ticks = [for (var i = 0; i * step <= xMax + 1e-9; i++) i * step];
  final pixelsPerStep = x(step) - x(0);
  final labelEvery = math.max(1, (20 / pixelsPerStep).ceil());
  final lineEvery = math.max(1, (5 / pixelsPerStep).ceil());
  bool isCriticalTick(double value) =>
      showCritical && (value - critical).abs() < 0.01;
  final verticalTicks = switch (settings.verticalLines) {
    VerticalLines.all => [
      for (final (i, value) in ticks.indexed)
        if (value > 0 && i % lineEvery == 0 && !isCriticalTick(value)) value,
    ],
    VerticalLines.criticalOnly || VerticalLines.none => const <double>[],
  };
  final depthTicks = _depthTicks(view);

  List<ChartMark> gridMarks(Color color) => [
    for (final value in verticalTicks)
      LineMark(
        Offset(x(value), plot.top),
        Offset(x(value), plot.bottom),
        color: color,
      ),
    if (settings.horizontalLines)
      for (final depth in depthTicks)
        LineMark(
          Offset(plot.left, y(depth)),
          Offset(plot.right, y(depth)),
          color: color,
        ),
  ];
  LineMark criticalLine(double opacity) => LineMark(
    Offset(x(critical), plot.top),
    Offset(x(critical), plot.bottom),
    color: AppColors.terra.withValues(alpha: opacity),
    width: 1.2,
    dash: const [3, 3],
  );

  final geometry = _Geometry(plot: plot, view: view, x: x, y: y);
  final data = switch ((subject, settings.type)) {
    (SingleSubject(), ChartType.stolf) => _stolfMarks(
      series.single.layers,
      settings,
      geometry,
      overTexture: [
        ...gridMarks(_textureGrid.withValues(alpha: 0.16)),
        if (showCritical) criticalLine(0.7),
      ],
    ),
    (SingleSubject(), ChartType.bars) => _barMarks(
      series.single.layers,
      settings,
      geometry,
    ),
    (ComparisonSubject(), ChartType.stolf) => [
      for (final item in series)
        ..._comparedLine(item.layers, item.color, settings, geometry),
    ],
    (ComparisonSubject(), ChartType.bars) => [
      for (final (index, item) in series.indexed)
        ..._comparedBars(
          item.layers,
          item.color,
          geometry,
          index: index,
          count: series.length,
        ),
    ],
  };

  final tip = tipDepthCm == null || !view.contains(tipDepthCm)
      ? null
      : _tipAt(tipDepthCm, subject, series, geometry);

  return ChartScene(
    size: size,
    plot: plot,
    window: view,
    tip: tip,
    marks: [
      BoxMark(plot, fill: _plotFill),
      if (showCritical)
        BoxMark(
          Rect.fromLTRB(x(critical), plot.top, plot.right, plot.bottom),
          fill: _criticalFill,
        ),
      ...gridMarks(_grid),
      for (final depth in depthTicks)
        LabelMark(
          compact(depth),
          Offset(plot.left - 6, y(depth) + 3),
          anchor: LabelAnchor.end,
        ),
      LineMark(plot.topLeft, plot.topRight, color: _axis),
      LineMark(plot.topLeft, plot.bottomLeft, color: _axis),
      for (final (i, value) in ticks.indexed)
        if (i % labelEvery == 0 &&
            (!showCritical || (x(value) - x(critical)).abs() > 12))
          LabelMark(
            compact(value),
            Offset(x(value), plot.top - 6),
            anchor: LabelAnchor.middle,
          ),
      if (showCritical) ...[
        LabelMark(
          compact(critical),
          Offset(x(critical), plot.top - 6),
          anchor: LabelAnchor.middle,
          weight: FontWeight.w800,
          color: AppColors.terra,
        ),
        criticalLine(1),
      ],
      ...data,
      ...legendMarks(
        legend,
        position: settings.legend,
        plot: plot,
        size: size,
        perRow: perRow,
        round: settings.type == ChartType.stolf,
        measure: measure,
      ),
      ...axisTitles(plot, titleY: insets.top + 10, depthTitleX: 10),
      if (tip != null) tipBand(tip.band),
    ],
  );
}

final class _Geometry {
  const _Geometry({
    required this.plot,
    required this.view,
    required this.x,
    required this.y,
  });

  final Rect plot;
  final DepthWindow view;
  final double Function(double mpa) x;
  final double Function(double cm) y;

  bool showsMiddleOf(Layer layer) => view.contains(layer.middleCm);

  bool overlaps(Layer layer) =>
      layer.toCm > view.fromCm + 1e-9 && layer.fromCm < view.toCm - 1e-9;

  Offset pointOf(Layer layer) =>
      Offset(x(layer.megapascals), y(layer.middleCm));

  Rect bandOf(Layer layer) => Rect.fromLTRB(
    plot.left,
    y(math.max(layer.fromCm, view.fromCm)),
    plot.right,
    y(math.min(layer.toCm, view.toCm)),
  );

  /// De quantas em quantas camadas cabe um valor sem sobrepor o seguinte.
  int labelEvery(List<Layer> layers) {
    if (layers.isEmpty) return 1;
    final gap = y(layers.first.toCm) - y(layers.first.fromCm);
    return math.max(1, (11 / gap).ceil());
  }
}

List<double> _depthTicks(DepthWindow view) {
  final step = switch (view.spanCm) {
    <= 8 => 1.0,
    <= 16 => 2.0,
    <= 30 => 5.0,
    <= 80 => 10.0,
    <= 160 => 20.0,
    _ => 50.0,
  };
  return [
    for (
      var depth = (view.fromCm / step - 1e-9).ceil() * step;
      depth <= view.toCm + 1e-9;
      depth += step
    )
      depth,
  ];
}

Color _layerColor(Layer layer, ReportChartSettings settings) =>
    settings.classColors ? classify(layer.megapascals).color : AppColors.folha;

LabelMark _valueLabel(Layer layer, Offset position) => LabelMark(
  decimal(layer.megapascals, 1),
  position,
  weight: FontWeight.w700,
  color: AppColors.mata,
  halo: true,
);

List<ChartMark> _stolfMarks(
  List<Layer> layers,
  ReportChartSettings settings,
  _Geometry geometry, {
  required List<ChartMark> overTexture,
}) {
  final visible = layers.where(geometry.showsMiddleOf).toList();
  if (visible.isEmpty) return const [];
  final points = visible.map(geometry.pointOf).toList();
  final every = geometry.labelEvery(layers);
  final peak = peakOf(layers);
  final plot = geometry.plot;
  final bottom = math.min(plot.bottom, geometry.y(layers.last.toCm));
  return [
    if (settings.soilTexture) ...[
      SoilAreaMark([
        plot.topLeft,
        Offset(points.first.dx, plot.top),
        ...points,
        Offset(points.last.dx, bottom),
        Offset(plot.left, bottom),
      ]),
      ...overTexture,
    ],
    if (settings.joinPoints && points.length > 1)
      PolylineMark(points, color: AppColors.mata, width: 1.8),
    for (final layer in visible)
      DotMark(
        geometry.pointOf(layer),
        radius: 4.5,
        fill: _layerColor(layer, settings),
        stroke: AppColors.mata,
      ),
    if (settings.showPeak && peak != null && geometry.showsMiddleOf(peak))
      DotMark(
        geometry.pointOf(peak),
        radius: 8.5,
        stroke: classify(peak.megapascals).color,
        strokeWidth: 2.5,
      ),
    if (settings.showValues)
      for (final (i, layer) in layers.indexed)
        if (i % every == 0 && geometry.showsMiddleOf(layer))
          _valueLabel(
            layer,
            geometry.pointOf(layer) +
                Offset(settings.showPeak && layer == peak ? 12 : 8, 3),
          ),
  ];
}

List<ChartMark> _barMarks(
  List<Layer> layers,
  ReportChartSettings settings,
  _Geometry geometry,
) {
  Rect bar(Layer layer) {
    final band = geometry.bandOf(layer);
    return Rect.fromLTWH(
      band.left,
      band.top + 0.5,
      math.max(1, geometry.x(layer.megapascals) - band.left),
      math.max(1, band.height - 1),
    );
  }

  final every = geometry.labelEvery(layers);
  final peak = peakOf(layers);
  return [
    for (final layer in layers)
      if (geometry.overlaps(layer))
        BoxMark(bar(layer), radius: 2, fill: _layerColor(layer, settings)),
    if (settings.showPeak && peak != null && geometry.overlaps(peak))
      BoxMark(
        bar(peak).inflate(3),
        radius: 4,
        stroke: classify(peak.megapascals).color,
        strokeWidth: 2.5,
      ),
    if (settings.showValues)
      for (final (i, layer) in layers.indexed)
        if (geometry.overlaps(layer) &&
            (i % every == 0 || bar(layer).height >= 10))
          _valueLabel(
            layer,
            bar(layer).centerRight +
                Offset(settings.showPeak && layer == peak ? 7 : 4, 3),
          ),
  ];
}

List<ChartMark> _comparedLine(
  List<Layer> layers,
  Color color,
  ReportChartSettings settings,
  _Geometry geometry,
) {
  final points = layers
      .where(geometry.showsMiddleOf)
      .map(geometry.pointOf)
      .toList();
  return [
    if (settings.joinPoints && points.length > 1)
      PolylineMark(points, color: color, width: 2),
    for (final point in points)
      DotMark(
        point,
        radius: 4,
        fill: color,
        stroke: AppColors.surface,
        strokeWidth: 1.2,
      ),
  ];
}

List<ChartMark> _comparedBars(
  List<Layer> layers,
  Color color,
  _Geometry geometry, {
  required int index,
  required int count,
}) => [
  for (final layer in layers.where(geometry.overlaps))
    if (geometry.bandOf(layer) case final band)
      BoxMark(
        Rect.fromLTWH(
          band.left,
          band.top + 0.5 + index * (band.height - 1) / count,
          math.max(1, geometry.x(layer.megapascals) - band.left),
          math.max(1, (band.height - 1) / count - 0.5),
        ),
        radius: 1.5,
        fill: color,
      ),
];

List<LegendItem> _legendOf(
  ReportSubject subject,
  ReportChartSettings settings,
) => switch (subject) {
  ComparisonSubject(:final profiles) => [
    for (final item in profiles)
      LegendItem(color: item.color, label: item.name),
  ],
  SingleSubject() when settings.classColors => classLegend,
  SingleSubject() => [
    const LegendItem(
      color: AppColors.folha,
      label: 'RP (MPa)',
      shortDetail: 'por camada',
      longDetail: 'por camada',
    ),
    ...switch (settings.verticalLines) {
      VerticalLines.all || VerticalLines.criticalOnly => [
        LegendItem(
          color: _criticalFill,
          label: 'Acima de',
          shortDetail: '${compact(settings.criticalMpa)} MPa',
          longDetail: '${compact(settings.criticalMpa)} MPa',
          outlined: true,
        ),
      ],
      VerticalLines.none => const <LegendItem>[],
    },
  ],
};

ChartTip? _tipAt(
  double depthCm,
  ReportSubject subject,
  List<({String name, Color color, List<Layer> layers})> series,
  _Geometry geometry,
) {
  final hits = [
    for (final item in series)
      if (item.layers
              .where(
                (l) =>
                    depthCm >= l.fromCm &&
                    (depthCm < l.toCm || l == item.layers.last) &&
                    depthCm <= l.toCm + 1e-9,
              )
              .firstOrNull
          case final layer?)
        (series: item, layer: layer),
  ];
  if (hits.isEmpty) return null;
  final layer = hits.first.layer;
  return ChartTip(
    title: depthRange(layer.fromCm, layer.toCm),
    band: geometry.bandOf(layer),
    rows: [
      for (final hit in hits)
        TipRow(
          dot: switch (subject) {
            SingleSubject() => classify(hit.layer.megapascals).color,
            ComparisonSubject() => hit.series.color,
          },
          name: hit.series.name,
          value: megapascals(hit.layer.megapascals),
          soilClass: classify(hit.layer.megapascals).label,
        ),
    ],
  );
}
