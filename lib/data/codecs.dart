/// Conversão entre o domínio e JSON. Só funções puras.
///
/// Um registro que não puder ser lido gera [FormatException]: descartar em
/// silêncio um ponto coletado no campo seria pior do que avisar.
library;

import '../core/local_date.dart';
import '../domain/equipment.dart';
import '../domain/map_metric.dart';
import '../domain/map_source.dart';
import '../domain/profile.dart';
import '../domain/survey.dart';
import '../state/app_state.dart';
import '../state/settings.dart';

typedef Json = Map<String, Object?>;

// Talhão

Json encodeField(Field field) => {
  'id': field.id,
  'name': field.name,
  'createdAt': _encodeMoment(field.createdAt),
  if (field.isExample) 'isExample': true,
};

Field decodeField(Json json) => Field(
  id: _text(json, 'id'),
  name: _text(json, 'name'),
  createdAt: _moment(json, 'createdAt'),
  isExample: json['isExample'] == true,
);

// Equipamento

Json encodeEquipment(Equipment equipment) => switch (equipment) {
  StandardStolf() => {'kind': 'standard'},
  CustomEquipment(:final id, :final name, :final spec) => {
    'kind': 'custom',
    'id': id,
    'name': name,
    'fallingMassKg': spec.fallingMassKg,
    'restMassKg': spec.restMassKg,
    'dropHeightCm': spec.dropHeightCm,
    'coneDiameterMm': spec.coneDiameterMm,
  },
};

Equipment decodeEquipment(Json json) => switch (json['kind']) {
  'standard' => const StandardStolf(),
  'custom' => decodeCustomEquipment(json),
  final other => throw FormatException('Equipamento desconhecido: $other'),
};

CustomEquipment decodeCustomEquipment(Json json) => CustomEquipment(
  id: _text(json, 'id'),
  name: _text(json, 'name'),
  spec: EquipmentSpec(
    fallingMassKg: _number(json, 'fallingMassKg'),
    restMassKg: _number(json, 'restMassKg'),
    dropHeightCm: _number(json, 'dropHeightCm'),
    coneDiameterMm: _number(json, 'coneDiameterMm'),
  ),
);

// Ponto

Json encodePoint(SamplePoint point) => {
  'id': point.id,
  'fieldId': point.fieldId,
  'date': point.date.iso,
  'number': point.number,
  'readings': encodeReadings(point.readings),
  'equipment': encodeEquipment(point.equipment),
  'finishedAt': _encodeMoment(point.finishedAt),
  if (point.location case final location?)
    'location': {
      'latitude': location.latitude,
      'longitude': location.longitude,
      'accuracyM': location.accuracyM,
    },
};

SamplePoint decodePoint(Json json) => SamplePoint(
  id: _text(json, 'id'),
  fieldId: _text(json, 'fieldId'),
  date:
      LocalDate.tryParse(_text(json, 'date')) ??
      (throw FormatException('Data inválida: ${json['date']}')),
  number: _number(json, 'number').round(),
  readings: decodeReadings(json['readings']),
  equipment: decodeEquipment(_object(json, 'equipment')),
  finishedAt: _moment(json, 'finishedAt'),
  location: json['location'] == null
      ? null
      : _decodeLocation(_object(json, 'location')),
);

GeoPoint _decodeLocation(Json json) => GeoPoint(
  latitude: _number(json, 'latitude'),
  longitude: _number(json, 'longitude'),
  accuracyM: _number(json, 'accuracyM'),
);

/// Leituras como pares `[golpe, cm]`, para ocupar pouco espaço.
List<Object?> encodeReadings(List<Reading> readings) => [
  for (final reading in readings) [reading.impact, reading.depthCm],
];

List<Reading> decodeReadings(Object? json) => switch (json) {
  final List<Object?> list => [
    for (final item in list)
      switch (item) {
        [final num impact, final num depth] => Reading(
          impact: impact.toInt(),
          depthCm: depth.toDouble(),
        ),
        _ => throw FormatException('Leitura inválida: $item'),
      },
  ],
  _ => throw const FormatException('Leituras ausentes'),
};

// Etapa da coleta

Json encodeStage(CollectStage stage) => switch (stage) {
  Collecting(:final readings, :final depthCm) => {
    'kind': 'collecting',
    'readings': encodeReadings(readings),
    'depthCm': depthCm,
  },
  PointSaved(:final pointId) => {'kind': 'saved', 'pointId': pointId},
};

CollectStage decodeStage(Json json) => switch (json['kind']) {
  'collecting' => Collecting(
    readings: decodeReadings(json['readings']),
    depthCm: _number(json, 'depthCm'),
  ),
  'saved' => PointSaved(_text(json, 'pointId')),
  final other => throw FormatException('Etapa desconhecida: $other'),
};

// Preferências
//
// Aqui um valor desconhecido volta ao padrão: perder uma preferência de
// exibição não justifica impedir o app de abrir.

Json encodeSettings(AppSettings settings) => {
  'driveFolder': settings.driveFolder,
  'liveChart': {
    'references': settings.liveChart.references.name,
    'legend': settings.liveChart.legend.name,
    'showValues': settings.liveChart.showValues,
    'classColors': settings.liveChart.classColors,
    'verticalLines': settings.liveChart.verticalLines,
    'showPeak': settings.liveChart.showPeak,
  },
  'reportChart': {
    'type': settings.reportChart.type.name,
    'layerCm': settings.reportChart.layerCm,
    'step': settings.reportChart.step.name,
    'criticalMpa': settings.reportChart.criticalMpa,
    'verticalLines': settings.reportChart.verticalLines.name,
    'legend': settings.reportChart.legend.name,
    'showPeak': settings.reportChart.showPeak,
    'classColors': settings.reportChart.classColors,
    'showValues': settings.reportChart.showValues,
    'horizontalLines': settings.reportChart.horizontalLines,
    'joinPoints': settings.reportChart.joinPoints,
    'soilTexture': settings.reportChart.soilTexture,
  },
  'map': {
    'background': settings.map.background.name,
    'metric': _encodeMetric(settings.map.metric),
    'showLegend': settings.map.showLegend,
    'showMean': settings.map.showMean,
  },
};

AppSettings decodeSettings(Json json) {
  const base = AppSettings();
  final live = _objectOrEmpty(json['liveChart']);
  final report = _objectOrEmpty(json['reportChart']);
  final map = _objectOrEmpty(json['map']);
  return AppSettings(
    driveFolder: switch (json['driveFolder']) {
      final String name when name.trim().isNotEmpty => name,
      _ => base.driveFolder,
    },
    liveChart: LiveChartSettings(
      references: _choice(
        ReferenceLines.values,
        live['references'],
        base.liveChart.references,
      ),
      legend: _choice(
        LegendPosition.values,
        live['legend'],
        base.liveChart.legend,
      ),
      showValues: _flag(live['showValues'], base.liveChart.showValues),
      classColors: _flag(live['classColors'], base.liveChart.classColors),
      verticalLines: _flag(live['verticalLines'], base.liveChart.verticalLines),
      showPeak: _flag(live['showPeak'], base.liveChart.showPeak),
    ),
    reportChart: ReportChartSettings(
      type: _choice(ChartType.values, report['type'], base.reportChart.type),
      layerCm: _bounded(
        report['layerCm'],
        base.reportChart.layerCm.toDouble(),
        ReportChartSettings.minLayerCm.toDouble(),
        ReportChartSettings.maxLayerCm.toDouble(),
      ).round(),
      step: _choice(MpaStep.values, report['step'], base.reportChart.step),
      criticalMpa: _bounded(
        report['criticalMpa'],
        base.reportChart.criticalMpa,
        ReportChartSettings.minCriticalMpa,
        ReportChartSettings.maxCriticalMpa,
      ),
      verticalLines: _choice(
        VerticalLines.values,
        report['verticalLines'],
        base.reportChart.verticalLines,
      ),
      legend: _choice(
        LegendPosition.values,
        report['legend'],
        base.reportChart.legend,
      ),
      showPeak: _flag(report['showPeak'], base.reportChart.showPeak),
      classColors: _flag(report['classColors'], base.reportChart.classColors),
      showValues: _flag(report['showValues'], base.reportChart.showValues),
      horizontalLines: _flag(
        report['horizontalLines'],
        base.reportChart.horizontalLines,
      ),
      joinPoints: _flag(report['joinPoints'], base.reportChart.joinPoints),
      soilTexture: _flag(report['soilTexture'], base.reportChart.soilTexture),
    ),
    map: MapSettings(
      background: _choice(
        MapBackground.values,
        map['background'],
        base.map.background,
      ),
      metric: _decodeMetric(_objectOrEmpty(map['metric'])),
      showLegend: _flag(map['showLegend'], base.map.showLegend),
      showMean: _flag(map['showMean'], base.map.showMean),
    ),
  );
}

Json _encodeMetric(MapMetric metric) => switch (metric) {
  ProfilePeak() => {'kind': 'peak'},
  TopsoilPeak() => {'kind': 'topsoil'},
  SubsoilPeak() => {'kind': 'subsoil'},
  CustomRangePeak(:final fromCm, :final toCm) => {
    'kind': 'custom',
    'fromCm': fromCm,
    'toCm': toCm,
  },
  ProfileMean() => {'kind': 'mean'},
};

MapMetric _decodeMetric(Json json) => switch (json) {
  {'kind': 'topsoil'} => const TopsoilPeak(),
  {'kind': 'subsoil'} => const SubsoilPeak(),
  {'kind': 'mean'} => const ProfileMean(),
  {'kind': 'custom', 'fromCm': final num from, 'toCm': final num to}
      when from < to =>
    CustomRangePeak(fromCm: from.toDouble(), toCm: to.toDouble()),
  _ => const ProfilePeak(),
};

// Leitura de valores

String _encodeMoment(DateTime moment) => moment.toUtc().toIso8601String();

DateTime _moment(Json json, String key) =>
    (DateTime.tryParse(_text(json, key)) ??
            (throw FormatException('Horário inválido em $key: ${json[key]}')))
        .toLocal();

String _text(Json json, String key) => switch (json[key]) {
  final String value => value,
  final other => throw FormatException('$key deveria ser texto: $other'),
};

double _number(Json json, String key) => switch (json[key]) {
  final num value => value.toDouble(),
  final other => throw FormatException('$key deveria ser número: $other'),
};

Json _object(Json json, String key) => switch (json[key]) {
  final Map<Object?, Object?> value => value.cast<String, Object?>(),
  final other => throw FormatException('$key deveria ser objeto: $other'),
};

Json _objectOrEmpty(Object? json) =>
    json is Map ? json.cast<String, Object?>() : const {};

T _choice<T extends Enum>(List<T> values, Object? name, T fallback) =>
    values.where((value) => value.name == name).firstOrNull ?? fallback;

bool _flag(Object? json, bool fallback) => json is bool ? json : fallback;

double _bounded(Object? json, double fallback, double min, double max) =>
    json is num && json >= min && json <= max ? json.toDouble() : fallback;
