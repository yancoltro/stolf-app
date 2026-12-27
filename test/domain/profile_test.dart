import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/domain/map_metric.dart';
import 'package:stolf_app/domain/profile.dart';
import 'package:stolf_app/domain/soil_class.dart';

import '../support/fixtures.dart';

void main() {
  List<String> rounded(List<Layer> layers) => [
    for (final layer in layers) layer.megapascals.toStringAsFixed(1),
  ];

  group('resistência por camada', () {
    test('confere com o ponto do protótipo', () {
      final layers = completeLayersOf(sampleProfile);
      expect(rounded(layers), ['0.5', '1.9', '3.7', '5.5']);

      final peak = peakOf(layers)!;
      expect((peak.fromCm, peak.toCm), (15, 20));
      expect(classify(peak.megapascals), SoilClass.veryHigh);
    });

    test('N é a contagem de golpes por decímetro', () {
      // De 15 a 20 cm: do golpe 3,33 ao golpe 7.
      final layer = layerBetween(sampleProfile, 15, 20)!;
      expect(layer.impactsPerDm, closeTo(2 * (7 - (3 + 1 / 3)), 1e-9));
      expect(
        layer.megapascals,
        closeTo(0.0980665 * (5.6 + 6.89 * layer.impactsPerDm), 1e-9),
      );
    });

    test('ignora a camada que a haste não atravessou inteira', () {
      // O ponto vai até 23 cm: a camada de 20 a 25 fica de fora.
      expect(completeLayersOf(sampleProfile).last.toCm, 20);
      expect(layerBetween(sampleProfile, 20, 25), isNull);
    });

    test('não há golpes até a leitura inicial', () {
      expect(impactsAt(sampleReadings, 0), 0);
      expect(impactsAt(sampleReadings, 6), 0);
      expect(impactsAt(sampleReadings, 8), closeTo(0.5, 1e-9));
      expect(impactsAt(sampleReadings, 99), 9);
      expect(impactsAt(const [], 10), 0);
    });

    test('golpe sem avanço conta para a camada de baixo', () {
      final readings = readingsAt([5, 10, 10, 15]);
      expect(impactsAt(readings, 10), 1);
      final profile = MeasuredProfile(
        readings: readings,
        formula: standardFormula,
      );
      expect(layerBetween(profile, 5, 10)!.impactsPerDm, 2);
      expect(layerBetween(profile, 10, 15)!.impactsPerDm, 4);
    });

    test('aceita outras resoluções de profundidade', () {
      expect(completeLayersOf(sampleProfile, thicknessCm: 10), hasLength(2));
      expect(completeLayersOf(sampleProfile, thicknessCm: 1), hasLength(23));
    });

    test('perfil raso aparece como uma camada só nos relatórios', () {
      final shallow = MeasuredProfile(
        readings: readingsAt([1, 3]),
        formula: standardFormula,
      );
      expect(completeLayersOf(shallow), isEmpty);
      expect(layersOf(shallow).single.toCm, 3);
      expect(standardPeakOf(shallow), isNotNull);
    });

    test('perfil sem leituras não tem camadas nem pico', () {
      const empty = MeasuredProfile(readings: [], formula: standardFormula);
      expect(layersOf(empty), isEmpty);
      expect(standardPeakOf(empty), isNull);
      expect(meanResistanceOf(empty), isNull);
    });

    test('empate de pico vale a camada mais rasa', () {
      const tied = [
        Layer(fromCm: 0, toCm: 5, impactsPerDm: 2, megapascals: 3),
        Layer(fromCm: 5, toCm: 10, impactsPerDm: 2, megapascals: 3),
      ];
      expect(peakOf(tied)!.fromCm, 0);
    });
  });

  group('ponto médio', () {
    final deep = MeasuredProfile(
      readings: readingsAt([0, 5, 10, 15, 20, 25, 30]),
      formula: standardFormula,
    );

    test('faz a média das resistências de cada camada', () {
      final mean = MeanProfile([sampleProfile, deep]);
      final first = layerBetween(mean, 0, 5)!;
      expect(
        first.megapascals,
        closeTo(
          (layerBetween(sampleProfile, 0, 5)!.megapascals +
                  layerBetween(deep, 0, 5)!.megapascals) /
              2,
          1e-9,
        ),
      );
    });

    test('camadas fundas usam só os pontos que chegaram até elas', () {
      final mean = MeanProfile([sampleProfile, deep]);
      expect(maxDepthOf(mean), 30);
      expect(
        layerBetween(mean, 25, 30)!.megapascals,
        layerBetween(deep, 25, 30)!.megapascals,
      );
    });
  });

  group('classes', () {
    test('limites pertencem à classe de cima', () {
      expect(classify(0.99), SoilClass.low);
      expect(classify(1), SoilClass.moderate);
      expect(classify(2), SoilClass.high);
      expect(classify(4), SoilClass.veryHigh);
    });

    test('crítico é acima de 2 MPa', () {
      expect(SoilClass.values.where(isCritical), [
        SoilClass.high,
        SoilClass.veryHigh,
      ]);
    });
  });

  group('critério de cor do mapa', () {
    String? value(MapMetric metric) =>
        metricValue(metric, sampleProfile)?.toStringAsFixed(1);

    test('pico, camadas e intervalo escolhido', () {
      expect(value(const ProfilePeak()), '5.5');
      expect(value(const TopsoilPeak()), '5.5');
      expect(value(const CustomRangePeak(fromCm: 0, toCm: 10)), '1.9');
    });

    test('média do perfil', () {
      final layers = completeLayersOf(sampleProfile);
      final expected =
          layers.fold(0.0, (sum, l) => sum + l.megapascals) / layers.length;
      expect(
        metricValue(const ProfileMean(), sampleProfile),
        closeTo(expected, 1e-9),
      );
    });

    test('ponto que não chegou à profundidade fica sem valor', () {
      expect(value(const SubsoilPeak()), isNull);
    });
  });
}
