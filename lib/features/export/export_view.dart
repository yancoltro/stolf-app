import '../../core/format.dart';
import '../../core/local_date.dart';
import '../../domain/export_table.dart';
import '../../domain/sheet_document.dart';
import '../../state/app_state.dart';

/// Destinos mostrados na tela.
enum ExportDestination { csv, drive, pdf, stolfSheet }

/// O usuário escolhe entre uma coleta e todas.
enum ScopeChoice { single, all }

/// Coletas que podem ser exportadas. Os exemplos só entram quando não há dados
/// reais, para nunca se misturarem a eles.
List<FieldSurvey> exportableSurveys(AppState state) {
  final all = allSurveys(state.fields, state.points);
  final real = [
    for (final item in all)
      if (!item.field.isExample) item,
  ];
  return real.isEmpty ? all : real;
}

/// Coleta oferecida em primeiro lugar: a mais recente do talhão atual ou, se
/// ele ainda não tem pontos, a mais recente de todas.
FieldSurvey? suggestedSurvey(List<FieldSurvey> surveys, String currentFieldId) {
  FieldSurvey? latest(Iterable<FieldSurvey> items) => items.fold(
    null,
    (best, item) =>
        best == null || item.survey.date.compareTo(best.survey.date) > 0
        ? item
        : best,
  );
  return latest(surveys.where((item) => item.field.id == currentFieldId)) ??
      latest(surveys);
}

String singleScopeTitle(FieldSurvey item, {required LocalDate today}) =>
    '${item.field.name} · '
    '${item.survey.date == today ? 'hoje' : item.survey.date.full}';

String singleScopeSubtitle(FieldSurvey item) =>
    '${counted(item.survey.points.length, 'ponto', 'pontos')} · '
    '${item.survey.date.full}';

String allScopeSubtitle(List<FieldSurvey> surveys) {
  final points = surveys.fold(
    0,
    (sum, item) => sum + item.survey.points.length,
  );
  return '${counted(points, 'ponto', 'pontos')} · '
      '${counted(_fieldCount(surveys), 'talhão', 'talhões')}';
}

int _fieldCount(List<FieldSurvey> surveys) =>
    {for (final item in surveys) item.field.id}.length;

/// Começo do arquivo: cabeçalho e as primeiras linhas.
String csvPreview(ExportTable table, {int rows = 4}) {
  final preview = encodeCsv(
    ExportTable(header: table.header, rows: table.rows.take(rows).toList()),
  ).trimRight();
  return table.rows.length > rows ? '$preview\n…' : preview;
}

/// Planilhas enviadas ao Drive. Uma coleta leva junto as outras do mesmo
/// talhão, que são abas da mesma planilha.
List<SheetDocument> driveDocuments(
  ExportScope scope,
  List<FieldSurvey> surveys,
  ExportOptions options,
) => sheetDocuments(switch (scope) {
  SingleSurveyScope(:final survey) => [
    for (final item in surveys)
      if (item.field.id == survey.field.id) item,
  ],
  AllSurveysScope() => surveys,
}, options);

String driveResultTitle(List<SheetDocument> documents) => switch (documents) {
  [final only] =>
    '${only.title} atualizado · ${counted(only.tabs.length, 'aba', 'abas')}',
  _ => '${documents.length} planilhas atualizadas',
};
