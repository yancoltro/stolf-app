import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/core/local_date.dart';
import 'package:stolf_app/domain/equipment.dart';
import 'package:stolf_app/domain/examples.dart';
import 'package:stolf_app/domain/survey.dart';
import 'package:stolf_app/state/app_event.dart';
import 'package:stolf_app/state/app_state.dart';
import 'package:stolf_app/state/reducer.dart';

import '../support/fixtures.dart';

void main() {
  Collecting draftOf(AppState state) => state.stage as Collecting;

  PointFinished finishing(String id, {GeoPoint? location}) =>
      PointFinished(pointId: id, finishedAt: december14, location: location);

  AppState afterSample() => reduceAll(initialState(), [
    ...registering(sampleDepths),
    finishing('p1'),
  ]);

  group('leituras', () {
    test('a primeira é o golpe 0 e as seguintes contam os golpes', () {
      final state = reduceAll(initialState(), registering([6, 10, 12.5]));
      expect(draftOf(state).readings, readingsAt([6, 10, 12.5]));
      expect(draftOf(state).nextImpact, 3);
    });

    test('a haste arrastada não sobe acima da última leitura', () {
      final state = reduceAll(initialState(), [
        ...registering([6]),
        const RodMoved(2),
      ]);
      expect(draftOf(state).depthCm, 6);
      expect(draftOf(state).canRegister, isTrue);
    });

    test('valor digitado menor que a última leitura bloqueia o registro', () {
      final typed = reduceAll(initialState(), [
        ...registering([6]),
        const DepthTyped(4),
      ]);
      expect(draftOf(typed).depthCm, 4);
      expect(draftOf(typed).canRegister, isFalse);

      final attempted = reduce(typed, const ReadingRegistered());
      expect(draftOf(attempted).readings, hasLength(1));
    });

    test('golpe que não avançou pode ser registrado', () {
      final state = reduceAll(initialState(), registering([6, 6]));
      expect(draftOf(state).readings, hasLength(2));
    });

    test('a profundidade tem uma casa decimal e fica entre 0 e 300 cm', () {
      double typed(double value) =>
          draftOf(reduce(initialState(), DepthTyped(value))).depthCm;
      expect(typed(12.34), 12.3);
      expect(typed(-5), 0);
      expect(typed(1000), 300);
    });

    test('o arraste anda de meio em meio centímetro', () {
      expect(snapToRodStep(12.3), 12.5);
      expect(snapToRodStep(12.2), 12);
    });

    test('desfazer volta a haste para a leitura anterior', () {
      final two = reduceAll(initialState(), registering([6, 10]));
      final one = reduce(two, const LastReadingUndone());
      expect(draftOf(one).readings, readingsAt([6]));
      expect(draftOf(one).depthCm, 6);

      final none = reduce(one, const LastReadingUndone());
      expect(draftOf(none).depthCm, 0);
      expect(
        draftOf(reduce(none, const LastReadingUndone())).readings,
        isEmpty,
      );
    });
  });

  group('concluir ponto', () {
    test('exige a leitura inicial e pelo menos um golpe', () {
      final state = reduceAll(initialState(), registering([6]));
      expect(reduce(state, finishing('p1')), same(state));
    });

    test('grava talhão, data, número, aparelho e posição', () {
      const location = GeoPoint(latitude: 1, longitude: 2, accuracyM: 3);
      final state = reduceAll(initialState(), [
        ...registering(sampleDepths),
        finishing('p1', location: location),
      ]);
      final saved = state.points.single;
      expect(saved.fieldId, 'talhao-1');
      expect(saved.date, const LocalDate(2026, 12, 14));
      expect(saved.number, 1);
      expect(saved.equipment, isA<StandardStolf>());
      expect(saved.location, location);
      expect(state.stage, isA<PointSaved>());
    });

    test('desfazer a conclusão devolve o ponto em andamento', () {
      final state = reduce(afterSample(), const PointReopened());
      expect(state.points, isEmpty);
      expect(draftOf(state).readings, sampleReadings);
      expect(draftOf(state).depthCm, 23);
    });

    test('o próximo ponto começa do zero e recebe o número seguinte', () {
      final state = reduceAll(afterSample(), [
        const NextPointStarted(),
        ...registering([5, 10]),
        finishing('p2'),
      ]);
      expect(state.points.map((p) => p.number), [1, 2]);
    });

    test('com o resumo aberto, a haste não muda nada', () {
      final state = afterSample();
      expect(reduce(state, const RodMoved(40)), same(state));
      expect(reduce(state, const ReadingRegistered()), same(state));
      expect(reduce(state, finishing('p2')), same(state));
    });

    test('trocar o aparelho não muda pontos já gravados', () {
      final state = reduceAll(afterSample(), [const EquipmentAdded(homemade)]);
      expect(state.activeEquipment, homemade);
      expect(state.points.single.equipment, isA<StandardStolf>());
    });
  });

  group('talhões', () {
    AppState creating(AppState state, String name, {String id = 'novo'}) =>
        reduce(
          state,
          FieldCreated(fieldId: id, name: name, createdAt: december14),
        );

    test('sem nome, o app numera', () {
      final state = creating(initialState(), '   ');
      expect(state.currentField.name, 'Talhão 2');
    });

    test('nome repetido volta ao talhão existente', () {
      final named = creating(initialState(), 'Várzea', id: 'v');
      final back = reduce(named, const FieldSelected('talhao-1'));
      final again = creating(back, ' várzea ', id: 'outro');
      expect(again.currentFieldId, 'v');
      expect(again.fields, hasLength(2));
    });

    test('trocar de talhão preserva as leituras em andamento', () {
      final state = creating(
        reduceAll(initialState(), registering([6, 10])),
        'Novo',
      );
      expect(draftOf(state).readings, hasLength(2));
    });

    test('talhão inexistente é ignorado', () {
      final state = initialState();
      expect(reduce(state, const FieldSelected('nada')), same(state));
    });
  });

  group('equipamentos', () {
    test('cadastrar já coloca em uso, e dá para voltar ao padrão', () {
      final state = reduceAll(initialState(), [
        const EquipmentAdded(homemade),
        const EquipmentSelected(StandardStolf.standardId),
      ]);
      expect(state.equipments, hasLength(2));
      expect(state.activeEquipment, isA<StandardStolf>());
      expect(reduce(state, const EquipmentSelected('nada')), same(state));
    });
  });

  group('exemplos', () {
    final examples = exampleData();
    final loading = ExamplesLoaded(
      fields: examples.fields,
      points: examples.points,
    );

    test('entram uma vez só', () {
      final once = reduce(initialState(), loading);
      expect(once.hasExamples, isTrue);
      expect(reduce(once, loading), same(once));
    });

    test('não podem receber coletas reais', () {
      final state = reduce(initialState(), loading);
      final attempted = reduce(state, FieldSelected(examples.fields.first.id));
      expect(attempted, same(state));

      final sameName = reduce(
        state,
        FieldCreated(
          fieldId: 'real',
          name: examples.fields.first.name,
          createdAt: december14,
        ),
      );
      expect(sameName.currentField.isExample, isFalse);
    });

    test('ao remover, só os dados reais ficam', () {
      final state = reduceAll(afterSample(), [
        loading,
        const ExamplesRemoved(),
      ]);
      expect(state.fields.single.id, 'talhao-1');
      expect(state.points.single.id, 'p1');
      expect(state.stage, isA<PointSaved>());
    });
  });
}
