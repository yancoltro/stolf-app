import '../core/local_date.dart';
import '../domain/profile.dart';
import '../domain/survey.dart';
import 'app_event.dart';
import 'app_state.dart';

/// Limite do campo de profundidade. O método padrão vai até 80 cm, mas culturas
/// perenes pedem perfis mais fundos.
const double maximumDepthCm = 300;

/// Passo da haste e dos botões + e −.
const double rodStepCm = 0.5;

/// Próximo estado do app. Função pura: um evento que não se aplica ao momento
/// devolve o mesmo estado.
AppState reduce(AppState state, AppEvent event) => switch (event) {
  RodMoved(:final depthCm) => _whileCollecting(
    state,
    (draft) => _rodAt(draft, depthCm),
  ),
  RodNudged(:final deltaCm) => _whileCollecting(
    state,
    (draft) => _rodAt(draft, draft.depthCm + deltaCm),
  ),
  DepthTyped(:final depthCm) => _whileCollecting(
    state,
    (draft) =>
        draft.copyWith(depthCm: _toPrecision(depthCm).clamp(0, maximumDepthCm)),
  ),
  ReadingRegistered() => _whileCollecting(
    state,
    (draft) => draft.canRegister
        ? draft.copyWith(
            readings: [
              ...draft.readings,
              Reading(impact: draft.nextImpact, depthCm: draft.depthCm),
            ],
          )
        : draft,
  ),
  LastReadingUndone() => _whileCollecting(state, (draft) {
    if (draft.readings.isEmpty) return draft;
    final remaining = draft.readings.sublist(0, draft.readings.length - 1);
    return Collecting(
      readings: remaining,
      depthCm: remaining.lastOrNull?.depthCm ?? 0,
    );
  }),
  final PointFinished finished => _finishPoint(state, finished),
  PointReopened() => _reopenPoint(state),
  NextPointStarted() => switch (state.stage) {
    PointSaved() => state.copyWith(stage: const Collecting()),
    Collecting() => state,
  },
  FieldSelected(:final fieldId) =>
    // Um ponto real dentro de um talhão de exemplo sumiria junto com ele.
    state.fields.any((field) => field.id == fieldId && !field.isExample)
        ? state.copyWith(currentFieldId: fieldId)
        : state,
  final FieldCreated created => _createField(state, created),
  final FieldRenamed renamed => _renameField(state, renamed),
  final FieldDeleted deleted => _deleteField(state, deleted),
  EquipmentSelected(:final equipmentId) =>
    state.equipments.any((equipment) => equipment.id == equipmentId)
        ? state.copyWith(activeEquipmentId: equipmentId)
        : state,
  EquipmentAdded(:final equipment) => state.copyWith(
    customEquipments: [...state.customEquipments, equipment],
    activeEquipmentId: equipment.id,
  ),
  SettingsChanged(:final change) => state.copyWith(
    settings: change(state.settings),
  ),
  ExamplesLoaded(:final fields, :final points) =>
    state.hasExamples
        ? state
        : state.copyWith(
            fields: [...state.fields, ...fields],
            points: [...state.points, ...points],
          ),
  ExamplesRemoved() => _removeExamples(state),
};

Collecting _rodAt(Collecting draft, double depthCm) => draft.copyWith(
  depthCm: _toPrecision(depthCm).clamp(draft.minimumDepthCm, maximumDepthCm),
);

AppState _whileCollecting(
  AppState state,
  Collecting Function(Collecting draft) update,
) => switch (state.stage) {
  final Collecting draft => state.copyWith(stage: update(draft)),
  PointSaved() => state,
};

AppState _finishPoint(AppState state, PointFinished event) {
  final draft = state.stage;
  if (draft is! Collecting || !draft.canFinish) return state;
  final date = LocalDate.of(event.finishedAt);
  final fieldId = state.currentField.id;
  final point = SamplePoint(
    id: event.pointId,
    fieldId: fieldId,
    date: date,
    number: nextPointNumber(state.points, fieldId, date),
    readings: draft.readings,
    equipment: state.activeEquipment,
    finishedAt: event.finishedAt,
    location: event.location,
  );
  return state.copyWith(
    points: [...state.points, point],
    stage: PointSaved(point.id),
  );
}

/// Desfaz a conclusão: o ponto sai da lista e volta a ficar em andamento.
AppState _reopenPoint(AppState state) {
  final stage = state.stage;
  if (stage is! PointSaved) return state;
  final point = state.points.where((p) => p.id == stage.pointId).firstOrNull;
  return point == null
      ? state.copyWith(stage: const Collecting())
      : state.copyWith(
          points: [
            for (final p in state.points)
              if (p.id != point.id) p,
          ],
          stage: Collecting(
            readings: point.readings,
            depthCm: point.maxDepthCm,
          ),
        );
}

AppState _createField(AppState state, FieldCreated event) {
  final typed = event.name.trim();
  final ownFields = state.fields.where((field) => !field.isExample).toList();
  final existing = typed.isEmpty ? null : fieldNamed(ownFields, typed);
  if (existing != null) return state.copyWith(currentFieldId: existing.id);
  final field = Field(
    id: event.fieldId,
    name: typed.isEmpty ? automaticFieldName(state.fields) : typed,
    createdAt: event.createdAt,
  );
  return state.copyWith(
    fields: [...state.fields, field],
    currentFieldId: field.id,
  );
}

AppState _renameField(AppState state, FieldRenamed event) {
  final field = state.fields.where((f) => f.id == event.fieldId).firstOrNull;
  if (field == null || renameProblem(state.fields, field, event.name) != null) {
    return state;
  }
  final renamed = field.renamed(event.name.trim());
  return state.copyWith(
    fields: [for (final f in state.fields) f.id == field.id ? renamed : f],
  );
}

AppState _deleteField(AppState state, FieldDeleted event) {
  final kept = state.fields.where((f) => f.id != event.fieldId).toList();
  if (kept.length == state.fields.length) return state;
  return _keepOnly(state, [
    ...kept,
    if (kept.every((field) => field.isExample))
      firstField(id: event.replacementId, createdAt: event.deletedAt),
  ]);
}

AppState _removeExamples(AppState state) {
  final kept = state.fields.where((field) => !field.isExample).toList();
  return kept.isEmpty || kept.length == state.fields.length
      ? state
      : _keepOnly(state, kept);
}

/// Fica só com [fields] e os pontos deles. Se o talhão da coleta sair, o ponto
/// em andamento sai junto, e a coleta passa ao talhão mais novo do usuário.
AppState _keepOnly(AppState state, List<Field> fields) {
  final keptIds = {for (final field in fields) field.id};
  final points = [
    for (final point in state.points)
      if (keptIds.contains(point.fieldId)) point,
  ];
  final keepsCurrent = keptIds.contains(state.currentField.id);
  return state.copyWith(
    fields: fields,
    points: points,
    currentFieldId: keepsCurrent
        ? state.currentField.id
        : fields.lastWhere((field) => !field.isExample).id,
    stage: switch (state.stage) {
      final Collecting draft => keepsCurrent ? draft : const Collecting(),
      final PointSaved saved =>
        points.any((point) => point.id == saved.pointId)
            ? saved
            : const Collecting(),
    },
  );
}

/// Posição da haste no arraste: anda de meio em meio centímetro.
double snapToRodStep(double depthCm) =>
    (depthCm / rodStepCm).round() * rodStepCm;

/// A leitura tem precisão de 0,1 cm, tanto digitada quanto pelos botões.
double _toPrecision(double depthCm) => (depthCm * 10).round() / 10;
