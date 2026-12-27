import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/features/collect/register_view.dart';
import 'package:stolf_app/features/reports/map_selection.dart';
import 'package:stolf_app/state/app_state.dart';

import '../support/fixtures.dart';

void main() {
  const a = PointTarget('a');
  const b = PointTarget('b');
  const mean = MeanTarget();

  group('escolha no mapa', () {
    test('toque longo começa uma comparação na ordem dos toques', () {
      final compared = toggleCompared(const SingleSelection(b), a);
      expect(compared, isA<ComparedSelection>());
      expect(targetsOf(compared), [b, a]);
      expect(targetsOf(toggleCompared(compared, mean)), [b, a, mean]);
    });

    test('toque longo no mesmo ponto o tira da comparação', () {
      final single = toggleCompared(const ComparedSelection([a, b]), a);
      expect(single, isA<SingleSelection>());
      expect(targetsOf(single), [b]);
    });

    test('o último perfil não pode ser tirado', () {
      const selection = SingleSelection(a);
      expect(toggleCompared(selection, a), same(selection));
    });

    test('para no limite de perfis', () {
      final full = ComparedSelection([
        for (var i = 0; i < maximumCompared; i++) PointTarget('$i'),
      ]);
      expect(toggleCompared(full, a), same(full));
      expect(
        targetsOf(toggleCompared(full, const PointTarget('0'))),
        hasLength(maximumCompared - 1),
      );
    });

    test('limpar volta ao primeiro perfil', () {
      expect(targetsOf(withoutComparison(const ComparedSelection([b, a]))), [
        b,
      ]);
    });

    test('trocar de coleta descarta o que não existe nela', () {
      MapSelection keep(MapSelection? selection) =>
          keepAvailable(selection, {b, mean}, fallback: b);
      expect(targetsOf(keep(null)), [b]);
      expect(targetsOf(keep(const SingleSelection(a))), [b]);
      expect(keep(const ComparedSelection([a, mean])), isA<SingleSelection>());
      expect(targetsOf(keep(const ComparedSelection([b, a, mean]))), [b, mean]);
    });
  });

  group('botão Registrar', () {
    test('leitura inicial, golpe seguinte e profundidade inválida', () {
      expect(registerViewOf(const Collecting()), isA<InitialReading>());

      final next = registerViewOf(
        Collecting(readings: sampleReadings, depthCm: 24),
      );
      expect((next as NextImpact).impact, 10);

      final blocked = registerViewOf(
        Collecting(readings: sampleReadings, depthCm: 20),
      );
      expect((blocked as DepthBelowLast).minimumCm, 23);
    });
  });
}
