import 'dart:math' as math;

import '../core/local_date.dart';
import 'equipment.dart';
import 'profile.dart';
import 'survey.dart';

/// Talhões de demonstração, com os valores do protótipo.
({List<Field> fields, List<SamplePoint> points}) exampleData() {
  final fields = [
    for (final example in _examples)
      Field(
        id: 'exemplo-${example.slug}',
        name: '${example.name} (exemplo)',
        createdAt: _moment(example.surveys.last.date, 7, 30),
        isExample: true,
      ),
  ];
  final points = [
    for (final example in _examples)
      for (final survey in example.surveys)
        for (final (index, base) in example.points.indexed)
          _examplePoint(example, survey, index, base),
  ];
  return (fields: fields, points: points);
}

typedef _Survey = ({LocalDate date, double factor});
typedef _Point = ({double east, double south, List<double> mpa});
typedef _Example = ({
  String slug,
  String name,
  double latitude,
  double longitude,
  List<_Survey> surveys,
  List<_Point> points,
});

// As coordenadas caem em lavouras de verdade, para o mapa mostrar terreno.
const _examples = <_Example>[
  (
    slug: 'talhao3',
    name: 'Talhão 3',
    latitude: -22.8032,
    longitude: -47.6552,
    surveys: [
      (date: LocalDate(2026, 12, 14), factor: 1),
      (date: LocalDate(2026, 6, 2), factor: 0.78),
    ],
    points: [
      (east: 70, south: 70, mpa: [0.6, 1.2, 1.9, 2.6, 2.4, 2.0, 1.7, 1.5]),
      (east: 160, south: 60, mpa: [0.6, 0.9, 1.3, 1.6, 1.8, 1.7, 1.5, 1.4]),
      (east: 260, south: 55, mpa: [0.7, 1.8, 3.1, 4.4, 3.8, 2.9, 2.2, 2.0]),
      (east: 290, south: 150, mpa: [0.6, 1.1, 1.5, 2.2, 2.8, 3.1, 2.6, 2.3]),
      (east: 200, south: 165, mpa: [0.6, 0.8, 1.0, 1.2, 1.4, 1.5, 1.5, 1.6]),
      (east: 110, south: 175, mpa: [0.8, 2.0, 3.3, 3.6, 3.0, 2.4, 2.1, 1.9]),
      (east: 55, south: 160, mpa: [0.6, 1.4, 2.3, 2.9, 2.5, 2.1, 1.8, 1.7]),
      (east: 210, south: 80, mpa: [0.55, 1.9, 3.25, 4.6, 3.9, 3.0, 2.5, 2.2]),
    ],
  ),
  (
    slug: 'varzea-norte',
    name: 'Várzea norte',
    latitude: -22.7935,
    longitude: -47.6398,
    surveys: [(date: LocalDate(2026, 12, 10), factor: 1)],
    points: [
      (east: 40, south: 40, mpa: [0.6, 0.7, 0.9, 0.9, 0.8, 0.8, 0.8, 0.8]),
      (east: 110, south: 45, mpa: [0.6, 0.8, 1.1, 1.4, 1.3, 1.2, 1.1, 1.0]),
      (east: 190, south: 38, mpa: [0.6, 0.9, 1.3, 1.7, 1.6, 1.4, 1.2, 1.1]),
      (east: 270, south: 50, mpa: [0.7, 1.2, 1.8, 2.4, 2.2, 1.8, 1.5, 1.4]),
      (east: 60, south: 110, mpa: [0.6, 0.7, 0.8, 0.9, 0.9, 0.8, 0.8, 0.7]),
      (east: 135, south: 118, mpa: [0.6, 0.9, 1.2, 1.5, 1.4, 1.3, 1.1, 1.0]),
      (east: 210, south: 105, mpa: [0.6, 1.0, 1.5, 1.9, 1.7, 1.5, 1.3, 1.2]),
      (east: 285, south: 120, mpa: [0.7, 1.4, 2.1, 2.7, 2.5, 2.0, 1.7, 1.5]),
      (east: 45, south: 185, mpa: [0.6, 0.7, 0.8, 0.8, 0.9, 0.8, 0.7, 0.7]),
      (east: 120, south: 180, mpa: [0.6, 0.8, 1.2, 1.6, 1.5, 1.3, 1.2, 1.1]),
      (east: 200, south: 190, mpa: [0.6, 1.0, 1.4, 1.8, 1.7, 1.5, 1.3, 1.2]),
      (east: 280, south: 182, mpa: [0.7, 1.3, 2.0, 2.5, 2.3, 1.9, 1.6, 1.4]),
    ],
  ),
];

SamplePoint _examplePoint(
  _Example example,
  _Survey survey,
  int index,
  _Point base,
) => SamplePoint(
  id: 'exemplo-${example.slug}-${survey.date.iso}-${index + 1}',
  fieldId: 'exemplo-${example.slug}',
  date: survey.date,
  number: index + 1,
  readings: readingsFor([for (final mpa in base.mpa) mpa * survey.factor]),
  equipment: const StandardStolf(),
  finishedAt: _moment(survey.date, 8, 12 + index * 17),
  // Um passo do desenho do protótipo equivale a cerca de 1 metro.
  location: GeoPoint(
    latitude: example.latitude - base.south / 111320,
    longitude:
        example.longitude +
        base.east / (111320 * math.cos(example.latitude * math.pi / 180)),
    accuracyM: 3,
  ),
);

DateTime _moment(LocalDate date, int hour, int minute) =>
    DateTime(date.year, date.month, date.day, hour, minute);

/// Leituras de campo que resultam, com boa aproximação, nas resistências
/// pedidas para cada camada de 5 cm.
List<Reading> readingsFor(List<double> megapascalsByLayer) {
  final formula = formulaOf(const StandardStolf());
  final impactsByLayer = [
    for (final mpa in megapascalsByLayer)
      math.max(0.0, (mpa / mpaPerKgfCm2 - formula.a) / formula.b) *
          standardLayerCm /
          10,
  ];
  final cumulative = [0.0];
  for (final impacts in impactsByLayer) {
    cumulative.add(cumulative.last + impacts);
  }
  final readings = [const Reading(impact: 0, depthCm: 3)];
  for (var impact = 1; impact <= cumulative.last.ceil(); impact++) {
    final layer = cumulative.indexWhere((total) => total >= impact);
    final depth = layer <= 0
        ? standardLayerCm * megapascalsByLayer.length
        : standardLayerCm *
              (layer -
                  (cumulative[layer] - impact) / impactsByLayer[layer - 1]);
    readings.add(
      Reading(
        impact: impact,
        depthCm: math.max(readings.last.depthCm, (depth * 2).round() / 2),
      ),
    );
  }
  return readings;
}
