import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:stolf_app/data/app_repository.dart';
import 'package:stolf_app/data/codecs.dart';
import 'package:stolf_app/data/state_diff.dart';
import 'package:stolf_app/domain/examples.dart';
import 'package:stolf_app/domain/map_metric.dart';
import 'package:stolf_app/domain/map_source.dart';
import 'package:stolf_app/state/app_event.dart';
import 'package:stolf_app/state/app_state.dart';
import 'package:stolf_app/state/app_store.dart';
import 'package:stolf_app/state/reducer.dart';
import 'package:stolf_app/state/settings.dart';
import 'package:stolf_app/state/state_persister.dart';

import '../support/fixtures.dart';

/// Tudo o que é gravado de um estado, por tabela e chave, em qualquer ordem.
Map<String, String> fingerprint(AppState state) => {
  for (final change in diffStates(null, state))
    '${change.table.name}/${change.key}': switch (change) {
      PutRecord(:final value) => jsonEncode(value),
      DeleteRecord() => 'removido',
    },
};

AppState populated() {
  final examples = exampleData();
  return reduceAll(initialState(), [
    const EquipmentAdded(homemade),
    ...registering(sampleDepths),
    PointFinished(
      pointId: 'p1',
      finishedAt: december14,
      location: point().location,
    ),
    const NextPointStarted(),
    ...registering([6, 10.5]),
    ExamplesLoaded(fields: examples.fields, points: examples.points),
    SettingsChanged(
      (_) => const AppSettings(
        driveFolder: 'Solo',
        map: MapSettings(
          background: MapBackground.streets,
          metric: CustomRangePeak(fromCm: 5, toCm: 30),
        ),
        reportChart: ReportChartSettings(
          type: ChartType.bars,
          layerCm: 7,
          criticalMpa: 2.5,
        ),
      ),
    ),
  ]);
}

/// Repositório cuja gravação termina quando o teste mandar.
final class ControlledRepository implements AppRepository {
  final List<List<StoreChange>> writes = [];
  final List<Completer<void>> pending = [];

  @override
  Future<AppState?> load() async => null;

  @override
  Future<void> apply(List<StoreChange> changes) {
    writes.add(changes);
    final completer = Completer<void>();
    pending.add(completer);
    return completer.future;
  }
}

void main() {
  group('banco local', () {
    test('o primeiro uso não encontra nada', () async {
      final database = await newDatabaseFactoryMemory().openDatabase('t.db');
      expect(await SembastRepository(database).load(), isNull);
    });

    test('reabre exatamente o que foi gravado', () async {
      final database = await newDatabaseFactoryMemory().openDatabase('t.db');
      final repository = SembastRepository(database);
      final state = populated();
      await repository.apply(diffStates(null, state));

      final restored = await repository.load();
      expect(fingerprint(restored!), fingerprint(state));
      expect((restored.stage as Collecting).readings, readingsAt([6, 10.5]));
    });

    test('remoções também são gravadas', () async {
      final database = await newDatabaseFactoryMemory().openDatabase('t.db');
      final repository = SembastRepository(database);
      final before = populated();
      final after = reduce(before, const ExamplesRemoved());
      await repository.apply(diffStates(null, before));
      await repository.apply(diffStates(before, after));

      expect(fingerprint((await repository.load())!), fingerprint(after));
    });
  });

  group('diferença entre estados', () {
    test('registrar um golpe grava só a etapa em andamento', () {
      final before = populated();
      final after = reduce(before, const ReadingRegistered());
      final change = diffStates(before, after).single;
      expect((change.table, change.key), (StoreTable.meta, MetaKey.stage));
    });

    test('nada mudou, nada a gravar', () {
      final state = populated();
      expect(diffStates(state, state), isEmpty);
    });
  });

  group('registros gravados', () {
    test('ponto ilegível gera erro em vez de sumir', () {
      final json = encodePoint(point())..['readings'] = 'quebrado';
      expect(() => decodePoint(json), throwsFormatException);
      expect(
        () => decodePoint(encodePoint(point())..remove('date')),
        throwsFormatException,
      );
    });

    test('ponto sem GPS continua sem GPS', () {
      expect(decodePoint(encodePoint(point(location: null))).location, isNull);
    });

    test('preferência desconhecida volta ao padrão', () {
      final settings = decodeSettings({
        'driveFolder': '  ',
        'reportChart': {'type': 'pizza', 'layerCm': 9000, 'showPeak': 'sim'},
        'map': {
          'metric': {'kind': 'outra'},
        },
      });
      expect(settings.driveFolder, defaultDriveFolder);
      expect(settings.reportChart.type, ChartType.stolf);
      expect(settings.reportChart.layerCm, 5);
      expect(settings.reportChart.showPeak, isTrue);
      expect(settings.map.metric, isA<ProfilePeak>());
    });

    test('ponto salvo que não existe mais volta para a coleta', () {
      final restored = restoreState({
        StoreTable.fields: {'a': encodeField(field('a'))},
        StoreTable.meta: {
          MetaKey.stage: encodeStage(const PointSaved('sumiu')),
          MetaKey.session: {'currentFieldId': 'sumiu'},
        },
      })!;
      expect(restored.stage, isA<Collecting>());
      expect(restored.currentField.id, 'a');
    });
  });

  group('gravação automática', () {
    test('mudanças durante uma gravação viram uma só', () async {
      final repository = ControlledRepository();
      final initial = initialState();
      final store = AppStore(initial);
      final persister = StatePersister(
        store: store,
        repository: repository,
        alreadySaved: initial,
      );
      addTearDown(persister.dispose);
      await persister.idle;
      expect(repository.writes, isEmpty);

      for (var depth = 1.0; depth <= 20; depth++) {
        store.dispatch(RodMoved(depth));
      }
      expect(repository.writes, hasLength(1));
      expect(persister.status.value, SaveStatus.saving);

      repository.pending[0].complete();
      await pumpEventQueue();
      expect(repository.writes, hasLength(2));
      repository.pending[1].complete();
      await persister.idle;

      final last = repository.writes.last.single as PutRecord;
      expect(last.value['depthCm'], 20);
      expect(persister.status.value, SaveStatus.saved);
    });

    test('falha é avisada e a próxima tentativa grava tudo', () async {
      final repository = ControlledRepository();
      final store = AppStore(initialState());
      final persister = StatePersister(store: store, repository: repository);
      addTearDown(persister.dispose);
      repository.pending[0].completeError(StateError('sem espaço'));
      await pumpEventQueue();
      expect(persister.status.value, SaveStatus.failed);

      persister.retry();
      repository.pending[1].complete();
      await persister.idle;
      expect(persister.status.value, SaveStatus.saved);
      expect(repository.writes[1].length, repository.writes[0].length);
    });
  });
}
