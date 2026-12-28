import '../core/local_date.dart';
import 'equipment.dart';
import 'profile.dart';
import 'soil_class.dart';

final class GeoPoint {
  const GeoPoint({
    required this.latitude,
    required this.longitude,
    required this.accuracyM,
  });

  final double latitude;
  final double longitude;
  final double accuracyM;
}

/// Talhão. Não guarda os pontos: cada ponto aponta para o seu talhão.
final class Field {
  const Field({
    required this.id,
    required this.name,
    required this.createdAt,
    this.isExample = false,
  });

  final String id;
  final String name;
  final DateTime createdAt;

  /// Dados de demonstração, que podem ser removidos de uma vez.
  final bool isExample;

  Field renamed(String name) =>
      Field(id: id, name: name, createdAt: createdAt, isExample: isExample);
}

/// Ponto concluído.
final class SamplePoint {
  const SamplePoint({
    required this.id,
    required this.fieldId,
    required this.date,
    required this.number,
    required this.readings,
    required this.equipment,
    required this.finishedAt,
    this.location,
  });

  final String id;
  final String fieldId;

  /// Data da coleta a que o ponto pertence.
  final LocalDate date;

  /// Número dentro da coleta: 8 → P-08.
  final int number;
  final List<Reading> readings;

  /// Aparelho usado. Fica gravado no ponto para que uma troca de equipamento
  /// não mude resultados antigos.
  final Equipment equipment;
  final DateTime finishedAt;

  /// `null` quando o ponto foi concluído sem sinal de GPS.
  final GeoPoint? location;

  int get impacts => readings.isEmpty ? 0 : readings.last.impact;
  double get maxDepthCm => readings.isEmpty ? 0 : readings.last.depthCm;

  MeasuredProfile get profile =>
      MeasuredProfile(readings: readings, formula: formulaOf(equipment));
}

/// Coleta: os pontos de um talhão em uma data.
final class Survey {
  const Survey({required this.date, required this.points});

  final LocalDate date;
  final List<SamplePoint> points;
}

List<SamplePoint> pointsOfField(List<SamplePoint> points, String fieldId) => [
  for (final point in points)
    if (point.fieldId == fieldId) point,
];

/// Coletas de um talhão, da mais recente para a mais antiga.
List<Survey> surveysOf(List<SamplePoint> points, String fieldId) {
  final ofField = pointsOfField(points, fieldId);
  final dates = {for (final point in ofField) point.date}.toList()
    ..sort((a, b) => b.compareTo(a));
  return [
    for (final date in dates)
      Survey(
        date: date,
        points: ofField.where((point) => point.date == date).toList()
          ..sort((a, b) => a.number.compareTo(b.number)),
      ),
  ];
}

/// Próximo número de ponto na coleta daquela data.
int nextPointNumber(List<SamplePoint> points, String fieldId, LocalDate date) =>
    points
        .where((p) => p.fieldId == fieldId && p.date == date)
        .fold(0, (max, p) => p.number > max ? p.number : max) +
    1;

/// Nome automático: Talhão 1, Talhão 2, … Talhão N.
String automaticFieldName(List<Field> fields) {
  final pattern = RegExp(r'^Talhão (\d+)$');
  final highest = fields
      .map((field) => pattern.firstMatch(field.name)?[1])
      .nonNulls
      .map(int.parse)
      .fold(0, (max, n) => n > max ? n : max);
  return 'Talhão ${highest + 1}';
}

/// Talhão com o mesmo nome, sem diferenciar maiúsculas nem espaços nas pontas.
Field? fieldNamed(List<Field> fields, String name) {
  final wanted = name.trim().toLowerCase();
  return fields.where((f) => f.name.toLowerCase() == wanted).firstOrNull;
}

/// Motivo para um talhão não poder receber um nome.
enum RenameProblem { blank, taken }

/// O que impede [field] de se chamar [name], ou `null` se ele pode. Exemplos e
/// talhões do usuário não disputam nomes entre si.
RenameProblem? renameProblem(List<Field> fields, Field field, String name) {
  if (name.trim().isEmpty) return RenameProblem.blank;
  final others = [
    for (final other in fields)
      if (other.id != field.id && other.isExample == field.isExample) other,
  ];
  return fieldNamed(others, name) == null ? null : RenameProblem.taken;
}

/// Quantos pontos há em cada classe, pelo pico do perfil.
final class ClassTally {
  const ClassTally(this._counts);

  factory ClassTally.of(Iterable<SamplePoint> points) {
    final counts = <SoilClass, int>{};
    for (final point in points) {
      final peak = standardPeakOf(point.profile);
      if (peak == null) continue;
      final soilClass = classify(peak.megapascals);
      counts[soilClass] = (counts[soilClass] ?? 0) + 1;
    }
    return ClassTally(counts);
  }

  final Map<SoilClass, int> _counts;

  int operator [](SoilClass soilClass) => _counts[soilClass] ?? 0;

  int get total => _counts.values.fold(0, (sum, n) => sum + n);

  int get critical => _counts.entries
      .where((entry) => isCritical(entry.key))
      .fold(0, (sum, entry) => sum + entry.value);
}

/// Linha da listagem de relatórios.
final class FieldSummary {
  const FieldSummary({
    required this.field,
    required this.latest,
    required this.surveyCount,
    required this.pointCount,
    required this.tally,
  });

  final Field field;
  final Survey latest;
  final int surveyCount;

  /// Pontos de todas as coletas do talhão.
  final int pointCount;

  /// Classes da coleta mais recente. Misturar safras esconderia a mudança.
  final ClassTally tally;
}

/// Talhões com pelo menos um ponto, do coletado há menos tempo para o mais.
List<FieldSummary> summarizeFields(
  List<Field> fields,
  List<SamplePoint> points,
) {
  final summaries = [
    for (final field in fields)
      if (surveysOf(points, field.id) case [final latest, ...] && final all)
        FieldSummary(
          field: field,
          latest: latest,
          surveyCount: all.length,
          pointCount: all.fold(0, (sum, survey) => sum + survey.points.length),
          tally: ClassTally.of(latest.points),
        ),
  ];
  return summaries..sort((a, b) => b.latest.date.compareTo(a.latest.date));
}
