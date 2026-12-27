import 'export_table.dart';

/// Aba de uma planilha: uma coleta.
final class SheetTab {
  const SheetTab({
    required this.title,
    required this.pointCount,
    required this.table,
  });

  final String title;
  final int pointCount;
  final ExportTable table;
}

/// Planilha de um talhão.
final class SheetDocument {
  const SheetDocument({
    required this.fieldId,
    required this.title,
    required this.tabs,
  });

  final String fieldId;
  final String title;
  final List<SheetTab> tabs;
}

/// Uma planilha por talhão e uma aba por coleta.
List<SheetDocument> sheetDocuments(
  List<FieldSurvey> surveys,
  ExportOptions options,
) {
  final fieldIds = {for (final item in surveys) item.field.id};
  return [
    for (final id in fieldIds)
      if (surveys.where((item) => item.field.id == id).toList()
          case final ofField)
        SheetDocument(
          fieldId: id,
          title: ofField.first.field.name,
          tabs: [
            for (final item in ofField) ...[
              SheetTab(
                title: item.survey.date.full,
                pointCount: item.survey.points.length,
                table: resultsTable(SingleSurveyScope(item), options),
              ),
              if (options.rawReadings)
                SheetTab(
                  title: '${item.survey.date.full} · leituras',
                  pointCount: item.survey.points.length,
                  table: rawReadingsTable(SingleSurveyScope(item)),
                ),
            ],
          ],
        ),
  ];
}
