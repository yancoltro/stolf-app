import 'package:stolf_app/core/local_date.dart';
import 'package:stolf_app/domain/equipment.dart';
import 'package:stolf_app/domain/profile.dart';
import 'package:stolf_app/domain/survey.dart';
import 'package:stolf_app/state/app_event.dart';
import 'package:stolf_app/state/app_state.dart';
import 'package:stolf_app/state/reducer.dart';

/// Profundidades do ponto usado no protótipo, da leitura inicial ao golpe 9.
const sampleDepths = [
  6.0,
  10.0,
  12.5,
  14.5,
  16.0,
  17.5,
  18.5,
  20.0,
  21.5,
  23.0,
];

final sampleReadings = readingsAt(sampleDepths);

const standardFormula = ResistanceFormula(a: 5.6, b: 6.89);

final sampleProfile = MeasuredProfile(
  readings: sampleReadings,
  formula: standardFormula,
);

const homemadeSpec = EquipmentSpec(
  fallingMassKg: 3,
  restMassKg: 3.5,
  dropHeightCm: 50,
  coneDiameterMm: 13,
);

const homemade = CustomEquipment(
  id: 'caseiro',
  name: 'Stolf caseiro',
  spec: homemadeSpec,
);

final december14 = DateTime(2026, 12, 14, 8, 49);

List<Reading> readingsAt(List<double> depths) => [
  for (final (impact, depth) in depths.indexed)
    Reading(impact: impact, depthCm: depth),
];

Field field(String id, {String? name, bool isExample = false}) => Field(
  id: id,
  name: name ?? id,
  createdAt: DateTime(2026, 12, 1),
  isExample: isExample,
);

SamplePoint point({
  String? id,
  String fieldId = 'talhao-1',
  LocalDate date = const LocalDate(2026, 12, 14),
  int number = 1,
  List<double> depths = sampleDepths,
  Equipment equipment = const StandardStolf(),
  GeoPoint? location = const GeoPoint(
    latitude: -22.7251,
    longitude: -47.6493,
    accuracyM: 3,
  ),
}) => SamplePoint(
  id: id ?? '$fieldId-${date.iso}-$number',
  fieldId: fieldId,
  date: date,
  number: number,
  readings: readingsAt(depths),
  equipment: equipment,
  finishedAt: DateTime(date.year, date.month, date.day, 8, 49),
  location: location,
);

AppState initialState() =>
    firstRunState(fieldId: 'talhao-1', now: DateTime(2026, 12, 1));

AppState reduceAll(AppState state, Iterable<AppEvent> events) =>
    events.fold(state, reduce);

/// Eventos para registrar uma leitura em cada profundidade.
Iterable<AppEvent> registering(List<double> depths) => [
  for (final depth in depths) ...[DepthTyped(depth), const ReadingRegistered()],
];

/// Um ponto concluído no talhão inicial.
AppState afterSample() => reduceAll(initialState(), [
  ...registering(sampleDepths),
  PointFinished(pointId: 'p1', finishedAt: december14),
]);
