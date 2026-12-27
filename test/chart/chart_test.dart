import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/chart/depth_window.dart';
import 'package:stolf_app/chart/live_scene.dart';
import 'package:stolf_app/chart/report_scene.dart';
import 'package:stolf_app/chart/scene.dart';
import 'package:stolf_app/design_system/tokens.dart';
import 'package:stolf_app/domain/profile.dart';
import 'package:stolf_app/domain/soil_class.dart';
import 'package:stolf_app/state/settings.dart';

import '../support/fixtures.dart';

/// Largura fixa por letra: a cena não depende do motor de texto.
double measure(String text, double size, FontWeight weight) =>
    text.length * size * 0.55;

void main() {
  List<String> labels(ChartScene scene) => [
    for (final mark in scene.marks)
      if (mark is LabelMark) mark.text,
  ];

  group('janela de profundidade', () {
    const full = DepthWindow.full(40);

    test('o zoom mantém no lugar a profundidade tocada', () {
      final zoomed = full.zoomed(
        0.5,
        anchorCm: 10,
        extentCm: 40,
        minimumSpanCm: 4,
      );
      expect(zoomed, const DepthWindow(5, 25));
    });

    test('não passa das bordas nem do menor trecho', () {
      final closest = full.zoomed(
        0.0001,
        anchorCm: 0,
        extentCm: 40,
        minimumSpanCm: 4,
      );
      expect(closest, const DepthWindow(0, 4));
      expect(closest.moved(1000, extentCm: 40), const DepthWindow(36, 40));
      expect(closest.moved(-1000, extentCm: 40), closest);
      expect(
        closest.zoomed(100, anchorCm: 2, extentCm: 40, minimumSpanCm: 4),
        full,
      );
    });
  });

  group('perfil ao vivo', () {
    ChartScene scene({
      LiveChartSettings settings = const LiveChartSettings(),
      MeasuredProfile? profile,
      DepthWindow? window,
      double? tip,
    }) => buildLiveScene(
      profile: profile ?? sampleProfile,
      settings: settings,
      size: const Size(320, 162),
      measure: measure,
      window: window,
      tipDepthCm: tip,
    );

    List<Color?> bars(ChartScene scene) => [
      for (final mark in scene.marks)
        if (mark is BoxMark && mark.rect.left == scene.plot.left) mark.fill,
    ];

    test('uma barra por camada completa, na cor da classe', () {
      expect(bars(scene()).take(4), [
        SoilClass.low.color,
        SoilClass.moderate.color,
        SoilClass.high.color,
        SoilClass.veryHigh.color,
      ]);
      expect(labels(scene()), containsAll(['0,5', '1,9', '3,7', '5,5']));
    });

    test('mostra 60 cm e cresce quando a haste passa disso', () {
      expect(liveExtentCm(0), 60);
      expect(liveExtentCm(61), 65);
    });

    test('valores e cores podem ser desligados', () {
      final plain = scene(
        settings: const LiveChartSettings(
          showValues: false,
          classColors: false,
          legend: LegendPosition.none,
        ),
      );
      expect(labels(plain), isNot(contains('5,5')));
      expect(bars(plain).take(4).toSet(), {AppColors.folha});
    });

    test('linhas de referência seguem a configuração', () {
      int dashed(ReferenceLines lines) =>
          scene(settings: LiveChartSettings(references: lines)).marks
              .whereType<LineMark>()
              .where((line) => line.dash.isNotEmpty)
              .length;
      expect(dashed(ReferenceLines.both), 2);
      expect(dashed(ReferenceLines.two), 1);
      expect(dashed(ReferenceLines.none), 0);
    });

    test('o balão mostra a camada tocada', () {
      final tip = scene(tip: 17).tip!;
      expect(tip.title, '15–20 cm');
      expect(tip.rows.single.value, '5,5 MPa');
      expect(tip.rows.single.soilClass, 'Muito alta');
      expect(tip.footnote, 'N = 7,3 golpes/dm');
    });

    test('camada ainda sem leitura não tem balão', () {
      expect(scene(tip: 40).tip, isNull);
    });

    test('com zoom, só as camadas visíveis são desenhadas', () {
      final zoomed = scene(window: const DepthWindow(10, 20));
      expect(bars(zoomed), [SoilClass.high.color, SoilClass.veryHigh.color]);
    });
  });

  group('gráfico do relatório', () {
    ChartScene scene({
      ReportChartSettings settings = const ReportChartSettings(),
      ReportSubject? subject,
      double? tip,
      Size size = const Size(330, 276),
    }) => buildReportScene(
      subject: subject ?? SingleSubject(sampleProfile),
      settings: settings,
      extentCm: 40,
      size: size,
      measure: measure,
      tipDepthCm: tip,
    );

    final comparison = ComparisonSubject([
      ComparedProfile(
        name: 'P-01',
        profile: sampleProfile,
        color: comparisonPalette[0],
      ),
      ComparedProfile(
        name: 'MÉDIA',
        profile: MeanProfile([sampleProfile]),
        color: comparisonPalette[1],
      ),
    ]);

    test('o eixo vai a 40 cm ou ao ponto mais fundo', () {
      expect(reportExtentCm([sampleProfile]), 40);
      final deep = MeasuredProfile(
        readings: readingsAt([0, 43]),
        formula: standardFormula,
      );
      expect(reportExtentCm([sampleProfile, deep]), 50);
    });

    test('Stolf une os pontos médios das camadas', () {
      final line = scene().marks.whereType<PolylineMark>().single;
      expect(line.points, hasLength(4));
      expect(
        scene(settings: const ReportChartSettings(joinPoints: false)).marks
            .whereType<PolylineMark>(),
        isEmpty,
      );
    });

    test('Barras não desenha linha', () {
      final bars = scene(
        settings: const ReportChartSettings(type: ChartType.bars),
      );
      expect(bars.marks.whereType<PolylineMark>(), isEmpty);
      expect(labels(bars), contains('5,5'));
    });

    test('a resolução escolhida muda a quantidade de camadas', () {
      final coarse = scene(settings: const ReportChartSettings(layerCm: 10));
      expect(
        coarse.marks.whereType<PolylineMark>().single.points,
        hasLength(2),
      );
    });

    test('a linha crítica fora do eixo não é desenhada', () {
      int critical(double mpa) =>
          scene(settings: ReportChartSettings(criticalMpa: mpa)).marks
              .whereType<LineMark>()
              .where((line) => line.dash.isNotEmpty)
              .length;
      expect(critical(2), 1);
      expect(critical(10), 0);
    });

    test('a comparação usa uma cor e um nome por perfil', () {
      final compared = scene(subject: comparison, tip: 17);
      expect(
        compared.marks.whereType<PolylineMark>().map((line) => line.color),
        comparisonPalette.take(2),
      );
      expect(labels(compared), containsAll(['P-01', 'MÉDIA']));
      expect(compared.tip!.rows.map((row) => row.name), ['P-01', 'MÉDIA']);
    });

    test('nenhuma configuração tira os dados de dentro da área do gráfico', () {
      for (final type in ChartType.values) {
        for (final legend in LegendPosition.values) {
          for (final step in MpaStep.values) {
            for (final layer in [1, 5, 10, 20, 40]) {
              for (final subject in [
                SingleSubject(sampleProfile),
                comparison,
              ]) {
                final result = scene(
                  subject: subject,
                  settings: ReportChartSettings(
                    type: type,
                    legend: legend,
                    step: step,
                    layerCm: layer,
                    soilTexture: true,
                  ),
                );
                expect(result.plot.width, greaterThan(150));
                expect(result.plot.height, greaterThan(150));
                for (final line in result.marks.whereType<PolylineMark>()) {
                  for (final point in line.points) {
                    expect(result.plot.inflate(0.5).contains(point), isTrue);
                  }
                }
              }
            }
          }
        }
      }
    });
  });
}
