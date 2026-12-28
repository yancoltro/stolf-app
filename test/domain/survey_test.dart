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

    test('renomear recusa nome vazio ou de outro talhão', () {
      final own = field('a', name: 'Várzea');
      final example = field('c', name: 'Talhão 3 (exemplo)', isExample: true);
      final fields = [own, field('b', name: 'Baixada'), example];
      expect(renameProblem(fields, own, ' '), RenameProblem.blank);
      expect(renameProblem(fields, own, 'baixada '), RenameProblem.taken);
      expect(renameProblem(fields, own, 'VÁRZEA'), isNull);
      expect(renameProblem(fields, example, 'Baixada'), isNull);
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

    test('o ponto médio fica no centro das coordenadas', () {
      final center = centroidOf([at(0, 0), at(100, 0), at(50, 90)])!;
      expect(center.longitude * 111320, closeTo(50, 1e-6));
      expect(center.latitude * 111320, closeTo(30, 1e-6));
      expect(centroidOf(const []), isNull);
    });

    test('a escala cai pela metade a cada nível e longe do equador', () {
      final far = metersPerPixelAt(latitude: 0, zoom: 16);
      expect(metersPerPixelAt(latitude: 0, zoom: 17), closeTo(far / 2, 1e-9));
      expect(metersPerPixelAt(latitude: 60, zoom: 16), closeTo(far / 2, 1e-9));
      expect(metersPerPixelAt(latitude: 0, zoom: 17), closeTo(1.194, 0.001));
    });

    test('pinos no mesmo lugar se afastam o bastante para o toque', () {
      final spread = spreadApart([
        for (var i = 0; i < 6; i++) (x: 100, y: 100),
      ]);
      for (final (i, a) in spread.indexed) {
        for (final b in spread.skip(i + 1)) {
          expect((a.x - b.x).abs() + (a.y - b.y).abs(), greaterThan(18));
        }
      }
    });

    test('pinos distantes não saem do lugar', () {
      const positions = [(x: 0.0, y: 0.0), (x: 40.0, y: 0.0)];
      expect(spreadApart(positions), positions);
    });

    test('arrastar o mapa não muda a distância entre os pinos', () {
      const positions = [
        (x: 5.0, y: 5.0),
        (x: 12.0, y: 9.0),
        (x: 20.0, y: 3.0),
      ];
      final still = spreadApart(positions);
      final dragged = spreadApart([
        for (final p in positions) (x: p.x - 400, y: p.y + 250),
      ]);
      for (final (index, p) in still.indexed) {
        expect(dragged[index].x, closeTo(p.x - 400, 1e-6));
        expect(dragged[index].y, closeTo(p.y + 250, 1e-6));
      }
    });

    test('barra de escala usa medidas redondas', () {
      expect(scaleBar(1).meters, 50);
      expect(scaleBar(0.3).meters, 20);
      expect(scaleBar(2).pixels, closeTo(50, 1e-9));
    });
  });
}
