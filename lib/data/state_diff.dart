import '../domain/equipment.dart';
import '../domain/survey.dart';
import '../state/app_state.dart';
import 'codecs.dart';

/// Tabelas do banco local.
enum StoreTable { fields, points, equipments, meta }

/// Chaves da tabela [StoreTable.meta].
abstract final class MetaKey {
  static const session = 'session';
  static const settings = 'settings';
  static const stage = 'stage';
}

/// Alteração a gravar no banco.
sealed class StoreChange {
  const StoreChange(this.table, this.key);

  final StoreTable table;
  final String key;
}

final class PutRecord extends StoreChange {
  const PutRecord(super.table, super.key, this.value);
  final Json value;
}

final class DeleteRecord extends StoreChange {
  const DeleteRecord(super.table, super.key);
}

/// Diferença entre dois estados. Grava só o que mudou: registrar um golpe não
/// reescreve os pontos já concluídos. Sem [previous], grava tudo.
List<StoreChange> diffStates(AppState? previous, AppState next) => [
  ..._diffRecords(
    StoreTable.fields,
    previous?.fields ?? const <Field>[],
    next.fields,
    idOf: (field) => field.id,
    encode: encodeField,
  ),
  ..._diffRecords(
    StoreTable.points,
    previous?.points ?? const <SamplePoint>[],
    next.points,
    idOf: (point) => point.id,
    encode: encodePoint,
  ),
  ..._diffRecords(
    StoreTable.equipments,
    previous?.customEquipments ?? const <CustomEquipment>[],
    next.customEquipments,
    idOf: (equipment) => equipment.id,
    encode: encodeEquipment,
  ),
  if (previous == null ||
      previous.currentFieldId != next.currentFieldId ||
      previous.activeEquipmentId != next.activeEquipmentId)
    PutRecord(StoreTable.meta, MetaKey.session, {
      'currentFieldId': next.currentFieldId,
      'activeEquipmentId': next.activeEquipmentId,
    }),
  if (!identical(previous?.settings, next.settings))
    PutRecord(StoreTable.meta, MetaKey.settings, encodeSettings(next.settings)),
  if (!identical(previous?.stage, next.stage))
    PutRecord(StoreTable.meta, MetaKey.stage, encodeStage(next.stage)),
];

List<StoreChange> _diffRecords<T extends Object>(
  StoreTable table,
  List<T> previous,
  List<T> next, {
  required String Function(T) idOf,
  required Json Function(T) encode,
}) {
  if (identical(previous, next)) return const [];
  final before = {for (final item in previous) idOf(item): item};
  final after = {for (final item in next) idOf(item)};
  return [
    for (final item in next)
      if (!identical(before[idOf(item)], item))
        PutRecord(table, idOf(item), encode(item)),
    for (final id in before.keys)
      if (!after.contains(id)) DeleteRecord(table, id),
  ];
}

/// Conteúdo do banco, por tabela e chave.
typedef StoredRecords = Map<StoreTable, Map<String, Json>>;

/// Remonta o estado gravado, ou `null` se o banco estiver vazio.
AppState? restoreState(StoredRecords records) {
  Iterable<Json> all(StoreTable table) => records[table]?.values ?? const [];
  final meta = records[StoreTable.meta] ?? const {};
  final fields = all(StoreTable.fields).map(decodeField).toList()
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  if (fields.isEmpty) return null;
  final points = all(StoreTable.points).map(decodePoint).toList()
    ..sort((a, b) => a.finishedAt.compareTo(b.finishedAt));
  final session = meta[MetaKey.session] ?? const {};
  final settings = meta[MetaKey.settings];
  final stage = switch (meta[MetaKey.stage]) {
    null => const Collecting(),
    final json => decodeStage(json),
  };
  return AppState(
    fields: fields,
    points: points,
    customEquipments: all(StoreTable.equipments)
        .map(decodeCustomEquipment)
        .toList(),
    currentFieldId: switch (session['currentFieldId']) {
      final String id when fields.any((field) => field.id == id) => id,
      _ => fields.first.id,
    },
    activeEquipmentId: switch (session['activeEquipmentId']) {
      final String id => id,
      _ => StandardStolf.standardId,
    },
    settings: decodeSettings(settings ?? const {}),
    stage: switch (stage) {
      // O ponto salvo pode ter sido gravado por outra aba e já não existir.
      PointSaved(:final pointId) when !points.any((p) => p.id == pointId) =>
        const Collecting(),
      Collecting() || PointSaved() => stage,
    },
  );
}
