import '../domain/map_metric.dart';
import '../domain/map_source.dart';

enum LegendPosition { none, top, bottom, right }

/// Linhas de referência do perfil ao vivo.
enum ReferenceLines { both, two, four, none }

extension ReferenceLineValues on ReferenceLines {
  List<int> get megapascals => switch (this) {
    ReferenceLines.both => const [2, 4],
    ReferenceLines.two => const [2],
    ReferenceLines.four => const [4],
    ReferenceLines.none => const [],
  };
}

/// Exibição do perfil ao vivo, na tela de coleta.
final class LiveChartSettings {
  const LiveChartSettings({
    this.references = ReferenceLines.both,
    this.legend = LegendPosition.bottom,
    this.showValues = true,
    this.classColors = true,
    this.verticalLines = true,
    this.showPeak = true,
  });

  final ReferenceLines references;
  final LegendPosition legend;
  final bool showValues;
  final bool classColors;
  final bool verticalLines;
  final bool showPeak;

  LiveChartSettings copyWith({
    ReferenceLines? references,
    LegendPosition? legend,
    bool? showValues,
    bool? classColors,
    bool? verticalLines,
    bool? showPeak,
  }) => LiveChartSettings(
    references: references ?? this.references,
    legend: legend ?? this.legend,
    showValues: showValues ?? this.showValues,
    classColors: classColors ?? this.classColors,
    verticalLines: verticalLines ?? this.verticalLines,
    showPeak: showPeak ?? this.showPeak,
  );
}

enum ChartType { stolf, bars }

enum VerticalLines { all, criticalOnly, none }

/// Resolução do eixo de resistência.
enum MpaStep { auto, half, one, two }

/// Exibição do gráfico do relatório. Vale para todos os pontos e talhões.
final class ReportChartSettings {
  const ReportChartSettings({
    this.type = ChartType.stolf,
    this.layerCm = 5,
    this.step = MpaStep.auto,
    this.criticalMpa = 2,
    this.verticalLines = VerticalLines.all,
    this.legend = LegendPosition.bottom,
    this.showPeak = true,
    this.classColors = true,
    this.showValues = true,
    this.horizontalLines = true,
    this.joinPoints = true,
    this.soilTexture = false,
  });

  static const layerPresetsCm = [1, 5, 10, 20];
  static const criticalPresetsMpa = [2.0, 4.0];
  static const minLayerCm = 1;
  static const maxLayerCm = 40;
  static const minCriticalMpa = 0.5;
  static const maxCriticalMpa = 10.0;

  final ChartType type;

  /// Resolução da profundidade.
  final int layerCm;
  final MpaStep step;
  final double criticalMpa;
  final VerticalLines verticalLines;
  final LegendPosition legend;
  final bool showPeak;
  final bool classColors;
  final bool showValues;
  final bool horizontalLines;
  final bool joinPoints;
  final bool soilTexture;

  ReportChartSettings copyWith({
    ChartType? type,
    int? layerCm,
    MpaStep? step,
    double? criticalMpa,
    VerticalLines? verticalLines,
    LegendPosition? legend,
    bool? showPeak,
    bool? classColors,
    bool? showValues,
    bool? horizontalLines,
    bool? joinPoints,
    bool? soilTexture,
  }) => ReportChartSettings(
    type: type ?? this.type,
    layerCm: layerCm ?? this.layerCm,
    step: step ?? this.step,
    criticalMpa: criticalMpa ?? this.criticalMpa,
    verticalLines: verticalLines ?? this.verticalLines,
    legend: legend ?? this.legend,
    showPeak: showPeak ?? this.showPeak,
    classColors: classColors ?? this.classColors,
    showValues: showValues ?? this.showValues,
    horizontalLines: horizontalLines ?? this.horizontalLines,
    joinPoints: joinPoints ?? this.joinPoints,
    soilTexture: soilTexture ?? this.soilTexture,
  );
}

final class MapSettings {
  const MapSettings({
    this.background = MapBackground.satellite,
    this.metric = const ProfilePeak(),
    this.showLegend = true,
    this.showMean = true,
  });

  /// Fundo preferido. Vale quando ele está disponível.
  final MapBackground background;
  final MapMetric metric;
  final bool showLegend;

  /// Mostra o ponto médio do talhão (M).
  final bool showMean;

  MapSettings copyWith({
    MapBackground? background,
    MapMetric? metric,
    bool? showLegend,
    bool? showMean,
  }) => MapSettings(
    background: background ?? this.background,
    metric: metric ?? this.metric,
    showLegend: showLegend ?? this.showLegend,
    showMean: showMean ?? this.showMean,
  );
}

/// Pasta padrão das planilhas no Google Drive.
const defaultDriveFolder = 'stolfapp';

final class AppSettings {
  const AppSettings({
    this.liveChart = const LiveChartSettings(),
    this.reportChart = const ReportChartSettings(),
    this.map = const MapSettings(),
    this.driveFolder = defaultDriveFolder,
  });

  final LiveChartSettings liveChart;
  final ReportChartSettings reportChart;
  final MapSettings map;

  /// Pasta de destino dentro de "Meu Drive".
  final String driveFolder;

  AppSettings copyWith({
    LiveChartSettings? liveChart,
    ReportChartSettings? reportChart,
    MapSettings? map,
    String? driveFolder,
  }) => AppSettings(
    liveChart: liveChart ?? this.liveChart,
    reportChart: reportChart ?? this.reportChart,
    map: map ?? this.map,
    driveFolder: driveFolder ?? this.driveFolder,
  );
}
