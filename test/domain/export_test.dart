import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/core/local_date.dart';
import 'package:stolf_app/domain/export_table.dart';
import 'package:stolf_app/domain/survey.dart';
import 'package:stolf_app/features/export/export_view.dart';
import 'package:stolf_app/state/app_state.dart';

import '../support/fixtures.dart';

void main() {
  const today = LocalDate(2026, 12, 14);
  final first = field('talhao-1', name: 'Talhão 3');
  final second = field('b', name: 'Várzea, norte');
  final points = [
    point(number: 1),
    point(number: 2, location: null),
    point(date: const LocalDate(2026, 6, 2), number: 1),
    point(fieldId: 'b', date: const LocalDate(2026, 12, 10), number: 1),
  ];
  final surveys = allSurveys([first, second], points);
  final single = SingleSurveyScope(surveys.first);

  List<String> csv(ExportTable table) => encodeCsv(table).trim().split('\n');

  group('CSV de resultados', () {
    test('uma linha por camada de 5 cm, com ponto decimal', () {
      final lines = csv(resultsTable(single, const ExportOptions()));
      expect(lines.first, 'ponto,lat,lon,camada_cm,N_imp_dm,R_MPa');
      expect(lines[1], 'P-01,-22.72510,-47.64930,0-5,0.0,0.55');
      expect(lines, hasLength(1 + 2 * 4));
    });

    test('ponto sem GPS deixa as coordenadas vazias', () {
      final lines = csv(resultsTable(single, const ExportOptions()));
      expect(lines[5], startsWith('P-02,,,0-5,'));
    });

    test('resumo por ponto e sem coordenadas', () {
      final lines = csv(
        resultsTable(single, const ExportOptions(layers: false, gps: false)),
      );
      expect(lines.first, 'ponto,golpes,prof_max_cm,R_pico_MPa');
      expect(lines[1], matches(RegExp(r'^P-01,9,23,5\.\d\d$')));
    });

    test('todas as coletas identificam talhão e data', () {
      final lines = csv(
        resultsTable(AllSurveysScope(surveys), const ExportOptions(gps: false)),
      );
      expect(lines.first, startsWith('talhao,data,ponto,'));
      expect(lines[1], startsWith('Talhão 3,2026-12-14,P-01,'));
      expect(lines.last, startsWith('"Várzea, norte",2026-12-10,P-01,'));
    });

    test('aspas no nome são escapadas', () {
      final scope = AllSurveysScope([
        (
          field: field('x', name: 'Área "A"'),
          survey: Survey(date: today, points: [point()]),
        ),
      ]);
      expect(
        csv(resultsTable(scope, const ExportOptions()))[1],
        startsWith('"Área ""A""",'),
      );
    });
  });

  test('leituras brutas têm todos os golpes, a partir do 0', () {
    final lines = csv(rawReadingsTable(single));
    expect(lines.first, 'ponto,golpe,prof_cm');
    expect(lines[1], 'P-01,0,6.0');
    expect(lines[10], 'P-01,9,23.0');
  });

  group('arquivos', () {
    test('nome com talhão e data, sem acentos', () {
      expect(
        exportFileName(single, today: today),
        'stolf_talhao3_2026-12-14.csv',
      );
      expect(
        exportFileName(AllSurveysScope(surveys), today: today),
        'stolf_todas_2026-12-14.csv',
      );
      expect(fileSlug('???'), 'talhao');
    });

    test('leituras brutas vão em um segundo arquivo', () {
      final files = exportFiles(
        single,
        const ExportOptions(rawReadings: true),
        today: today,
      );
      expect(files.map((file) => file.name), [
        'stolf_talhao3_2026-12-14.csv',
        'leituras_brutas.csv',
      ]);
    });
  });

  group('tela de exportar', () {
    AppState state(List<Field> fields, List<SamplePoint> points) => AppState(
      fields: fields,
      points: points,
      currentFieldId: fields.first.id,
    );

    test('sugere a coleta mais recente do talhão atual', () {
      expect(suggestedSurvey(surveys, 'b')!.field.id, 'b');
      expect(suggestedSurvey(surveys, 'talhao-1')!.survey.date, today);
    });

    test('talhão atual sem pontos: sugere a mais recente de todas', () {
      expect(suggestedSurvey(surveys, 'novo')!.field.id, 'talhao-1');
      expect(suggestedSurvey(const [], 'novo'), isNull);
    });

    test('exemplos nunca se misturam aos dados reais', () {
      final example = field('ex', isExample: true);
      final examplePoint = point(fieldId: 'ex');
      expect(
        exportableSurveys(state([first, example], [...points, examplePoint]))
            .any((item) => item.field.isExample),
        isFalse,
      );
      expect(
        exportableSurveys(state([first, example], [examplePoint])),
        hasLength(1),
      );
    });

    test('textos das opções', () {
      expect(singleScopeTitle(surveys.first, today: today), 'Talhão 3 · hoje');
      expect(
        singleScopeTitle(surveys.first, today: const LocalDate(2026, 12, 15)),
        'Talhão 3 · 14 dez 2026',
      );
      expect(singleScopeSubtitle(surveys.first), '2 pontos · 14 dez 2026');
      expect(allScopeSubtitle(surveys), '4 pontos · 2 talhões');
    });

    test('a prévia mostra quatro linhas e reticências', () {
      final preview = csvPreview(resultsTable(single, const ExportOptions()));
      expect(preview.split('\n'), hasLength(6));
      expect(preview, endsWith('\n…'));
    });
  });

  group('planilhas do Drive', () {
    test('uma coleta leva as outras do mesmo talhão como abas', () {
      final documents = driveDocuments(single, surveys, const ExportOptions());
      expect(documents.single.title, 'Talhão 3');
      expect(documents.single.tabs.map((tab) => tab.title), [
        '14 dez 2026',
        '02 jun 2026',
      ]);
      expect(driveResultTitle(documents), 'Talhão 3 atualizado · 2 abas');
    });

    test('todas as coletas: uma planilha por talhão', () {
      final documents = driveDocuments(
        AllSurveysScope(surveys),
        surveys,
        const ExportOptions(rawReadings: true),
      );
      expect(documents, hasLength(2));
      expect(documents.first.tabs, hasLength(4));
      expect(driveResultTitle(documents), '2 planilhas atualizadas');
    });
  });
}
