import '../core/local_date.dart';
import 'profile.dart';
import 'survey.dart';

/// Célula de uma tabela exportada.
sealed class Cell {
  const Cell();
}

final class TextCell extends Cell {
  const TextCell(this.text);
  final String text;
}

final class NumberCell extends Cell {
  const NumberCell(this.value, {this.digits = 0});
  final double value;
  final int digits;
}

final class EmptyCell extends Cell {
  const EmptyCell();
}

final class ExportTable {
  const ExportTable({required this.header, required this.rows});

  final List<String> header;
  final List<List<Cell>> rows;
}

/// O que entra na exportação.
final class ExportOptions {
  const ExportOptions({
    this.layers = true,
    this.gps = true,
    this.rawReadings = false,
  });

  /// Uma linha por camada de 5 cm, em vez de uma linha por ponto.
  final bool layers;
  final bool gps;
  final bool rawReadings;

  ExportOptions copyWith({bool? layers, bool? gps, bool? rawReadings}) =>
      ExportOptions(
        layers: layers ?? this.layers,
        gps: gps ?? this.gps,
        rawReadings: rawReadings ?? this.rawReadings,
      );
}

/// Uma coleta junto do seu talhão.
typedef FieldSurvey = ({Field field, Survey survey});

/// Coletas de uma exportação.
sealed class ExportScope {
  const ExportScope();

  List<FieldSurvey> get surveys;
}

final class SingleSurveyScope extends ExportScope {
  const SingleSurveyScope(this.survey);
  final FieldSurvey survey;

  @override
  List<FieldSurvey> get surveys => [survey];
}

final class AllSurveysScope extends ExportScope {
  const AllSurveysScope(this.surveys);

  @override
  final List<FieldSurvey> surveys;
}

/// Todas as coletas, por talhão e da mais recente para a mais antiga.
List<FieldSurvey> allSurveys(List<Field> fields, List<SamplePoint> points) => [
  for (final summary in summarizeFields(fields, points))
    for (final survey in surveysOf(points, summary.field.id))
      (field: summary.field, survey: survey),
];

/// Tabela de resultados: por camada ou resumida por ponto.
ExportTable resultsTable(ExportScope scope, ExportOptions options) =>
    ExportTable(
      header: [
        ..._surveyHeader(scope),
        'ponto',
        if (options.gps) ...['lat', 'lon'],
        ...options.layers
            ? const ['camada_cm', 'N_imp_dm', 'R_MPa']
            : const ['golpes', 'prof_max_cm', 'R_pico_MPa'],
      ],
      rows: [
        for (final item in scope.surveys)
          for (final point in item.survey.points)
            for (final values
                in options.layers ? _layerRows(point) : [_summaryRow(point)])
              [
                ..._surveyCells(scope, item),
                TextCell(_label(point)),
                if (options.gps) ..._locationCells(point),
                ...values,
              ],
      ],
    );

/// Tabela das leituras feitas no campo, golpe a golpe.
ExportTable rawReadingsTable(ExportScope scope) => ExportTable(
  header: [..._surveyHeader(scope), 'ponto', 'golpe', 'prof_cm'],
  rows: [
    for (final item in scope.surveys)
      for (final point in item.survey.points)
        for (final reading in point.readings)
          [
            ..._surveyCells(scope, item),
            TextCell(_label(point)),
            NumberCell(reading.impact.toDouble()),
            NumberCell(reading.depthCm, digits: 1),
          ],
  ],
);

/// Com várias coletas na mesma tabela, `P-01` sozinho seria ambíguo.
List<String> _surveyHeader(ExportScope scope) => switch (scope) {
  SingleSurveyScope() => const [],
  AllSurveysScope() => const ['talhao', 'data'],
};

List<Cell> _surveyCells(ExportScope scope, FieldSurvey item) => switch (scope) {
  SingleSurveyScope() => const [],
  AllSurveysScope() => [
    TextCell(item.field.name),
    TextCell(item.survey.date.iso),
  ],
};

List<List<Cell>> _layerRows(SamplePoint point) => [
  for (final layer in layersOf(point.profile))
    [
      TextCell('${_plain(layer.fromCm)}-${_plain(layer.toCm)}'),
      NumberCell(layer.impactsPerDm, digits: 1),
      NumberCell(layer.megapascals, digits: 2),
    ],
];

List<Cell> _summaryRow(SamplePoint point) => [
  NumberCell(point.impacts.toDouble()),
  NumberCell(
    point.maxDepthCm,
    digits: point.maxDepthCm == point.maxDepthCm.roundToDouble() ? 0 : 1,
  ),
  switch (standardPeakOf(point.profile)) {
    null => const EmptyCell(),
    final peak => NumberCell(peak.megapascals, digits: 2),
  },
];

List<Cell> _locationCells(SamplePoint point) => switch (point.location) {
  null => const [EmptyCell(), EmptyCell()],
  final location => [
    NumberCell(location.latitude, digits: 5),
    NumberCell(location.longitude, digits: 5),
  ],
};

String _label(SamplePoint point) =>
    'P-${point.number.toString().padLeft(2, '0')}';

String _plain(double value) => value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : value.toStringAsFixed(1);

/// CSV com separador vírgula e decimal com ponto.
String encodeCsv(ExportTable table) => [
  table.header.map(_escape).join(','),
  for (final row in table.rows) row.map(_cellText).join(','),
  '',
].join('\n');

String _cellText(Cell cell) => switch (cell) {
  TextCell(:final text) => _escape(text),
  NumberCell(:final value, :final digits) => value.toStringAsFixed(digits),
  EmptyCell() => '',
};

String _escape(String text) => text.contains(RegExp('[",\n\r]'))
    ? '"${text.replaceAll('"', '""')}"'
    : text;

/// Arquivo pronto para compartilhar.
final class ExportFile {
  const ExportFile({required this.name, required this.content});
  final String name;
  final String content;
}

List<ExportFile> exportFiles(
  ExportScope scope,
  ExportOptions options, {
  required LocalDate today,
}) => [
  ExportFile(
    name: exportFileName(scope, today: today),
    content: encodeCsv(resultsTable(scope, options)),
  ),
  if (options.rawReadings)
    ExportFile(
      name: 'leituras_brutas.csv',
      content: encodeCsv(rawReadingsTable(scope)),
    ),
];

/// `stolf_talhao3_2026-12-14.csv` ou `stolf_todas_2026-12-14.csv`.
String exportFileName(ExportScope scope, {required LocalDate today}) =>
    switch (scope) {
      SingleSurveyScope(:final survey) =>
        'stolf_${fileSlug(survey.field.name)}_${survey.survey.date.iso}.csv',
      AllSurveysScope() => 'stolf_todas_${today.iso}.csv',
    };

/// Nome sem acentos, espaços ou símbolos: `Talhão 3` → `talhao3`.
String fileSlug(String name) {
  const accents = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'é': 'e', 'è': 'e', //
    'ê': 'e', 'ë': 'e', 'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', 'ó': 'o',
    'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ú': 'u', 'ù': 'u', 'û': 'u',
    'ü': 'u', 'ç': 'c', 'ñ': 'n',
  };
  final slug = name
      .toLowerCase()
      .split('')
      .map((char) => accents[char] ?? char)
      .join()
      .replaceAll(RegExp('[^a-z0-9]'), '');
  return slug.isEmpty ? 'talhao' : slug;
}
