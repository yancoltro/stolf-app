import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/core/local_date.dart';
import 'package:stolf_app/domain/examples.dart';
import 'package:stolf_app/domain/map_layout.dart';
import 'package:stolf_app/domain/profile.dart';
import 'package:stolf_app/domain/soil_class.dart';
import 'package:stolf_app/domain/survey.dart';

import '../support/fixtures.dart';

void main() {
  const june = LocalDate(2026, 6, 2);
  const december = LocalDate(2026, 12, 14);

  group('coletas', () {
    final points = [
      point(number: 2),
      point(number: 1),
      point(date: june, number: 1),
      point(fieldId: 'outro', number: 7),
    ];

    test('separa por data, da mais recente para a mais antiga', () {
      final surveys = surveysOf(points, 'talhao-1');
      expect(surveys.map((survey) => survey.date), [december, june]);
      expect(surveys.first.points.map((p) => p.number), [1, 2]);
    });

    test('a numeração recomeça em cada coleta e talhão', () {
      expect(nextPointNumber(points, 'talhao-1', december), 3);
      expect(nextPointNumber(points, 'talhao-1', june), 2);
      expect(
        nextPointNumber(points, 'talhao-1', const LocalDate(2027, 1, 1)),
        1,
      );
      expect(nextPointNumber(points, 'outro', december), 8);
    });

    test('o resumo usa as classes só da coleta mais recente', () {
      final summary = summarizeFields([
        field('talhao-1'),
        field('vazio'),
      ], points).single;
      expect(summary.pointCount, 3);
      expect(summary.surveyCount, 2);
      expect(summary.tally.total, 2);
      expect(summary.tally[SoilClass.veryHigh], 2);
      expect(summary.tally.critical, 2);
    });
  });

  group('nome automático', () {
    test('continua a numeração mais alta', () {
      expect(automaticFieldName(const []), 'Talhão 1');
      expect(
        automaticFieldName([
          field('a', name: 'Talhão 1'),
          field('b', name: 'Talhão 7'),
          field('c', name: 'Várzea'),
          field('d', name: 'Talhão 9 (exemplo)', isExample: true),
        ]),
        'Talhão 8',
      );
    });

    test('nome igual encontra o talhão existente', () {
      final fields = [field('a', name: 'Várzea norte')];
      expect(fieldNamed(fields, ' várzea NORTE ')?.id, 'a');
      expect(fieldNamed(fields, 'Várzea'), isNull);
    });
  });

  group('dados de exemplo', () {
    final examples = exampleData();

    test('são marcados como exemplo e apontam para os seus talhões', () {
      expect(examples.fields.every((field) => field.isExample), isTrue);
      final ids = {for (final field in examples.fields) field.id};
      expect(examples.points.every((p) => ids.contains(p.fieldId)), isTrue);
      expect(examples.points, hasLength(28));
    });

    test('as leituras geradas nunca sobem a haste', () {
      for (final point in examples.points) {
        for (var i = 1; i < point.readings.length; i++) {
          expect(
            point.readings[i].depthCm,
            greaterThanOrEqualTo(point.readings[i - 1].depthCm),
          );
        }
      }
    });

    test('reproduzem as resistências pedidas', () {
      final profile = MeasuredProfile(
        readings: readingsFor(const [0.7, 1.8, 3.1, 4.4, 3.8, 2.9, 2.2, 2.0]),
        formula: standardFormula,
      );
      final layers = completeLayersOf(profile);
      expect(layers, hasLength(8));
      expect(peakOf(layers)!.fromCm, 15);
      expect(peakOf(layers)!.megapascals, closeTo(4.4, 0.5));
    });
  });

  group('mapa', () {
    GeoPoint at(double east, double north) => GeoPoint(
      latitude: north / 111320,
      longitude: east / 111320,
      accuracyM: 3,
    );

    test('mantém o norte para cima e a escala igual nos eixos', () {
      final layout = layoutMap(
        [at(0, 0), at(100, 0), at(0, 100)],
        width: 400,
        height: 400,
      );
      final [origin, east, north] = layout.positions;
      expect(east.x, greaterThan(origin.x));
      expect(north.y, lessThan(origin.y));
      expect(east.x - origin.x, closeTo(origin.y - north.y, 0.5));
      expect(100 / layout.metersPerPixel, closeTo(east.x - origin.x, 0.5));
    });

    test('um ponto sozinho fica no centro', () {
      final layout = layoutMap([at(5, 5)], width: 300, height: 200);
      expect(layout.positions.single.x, closeTo(150, 30));
      expect(layout.positions.single.y, closeTo(100, 30));
    });

    test('pontos no mesmo lugar não se sobrepõem nem saem do mapa', () {
      final layout = layoutMap(
        [for (var i = 0; i < 6; i++) at(0, 0)],
        width: 300,
        height: 190,
      );
      for (final (i, a) in layout.positions.indexed) {
        expect(a.x, inInclusiveRange(16, 284));
        expect(a.y, inInclusiveRange(16, 174));
        for (final b in layout.positions.skip(i + 1)) {
          expect((a.x - b.x).abs() + (a.y - b.y).abs(), greaterThan(18));
        }
      }
    });

    test('sem coordenadas não há mapa', () {
      final layout = layoutMap(const [], width: 300, height: 190);
      expect(layout.positions, isEmpty);
      expect(layout.centroid, isNull);
    });

    test('barra de escala usa medidas redondas', () {
      expect(scaleBar(1).meters, 50);
      expect(scaleBar(0.3).meters, 20);
      expect(scaleBar(2).pixels, closeTo(50, 1e-9));
    });
  });
}
