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

AppState _removeExamples(AppState state) {
  final kept = state.fields.where((field) => !field.isExample).toList();
  if (kept.isEmpty || kept.length == state.fields.length) return state;
  final keptIds = {for (final field in kept) field.id};
  final points = [
    for (final point in state.points)
      if (keptIds.contains(point.fieldId)) point,
  ];
  final stage = state.stage;
  final lostSavedPoint =
      stage is PointSaved && !points.any((p) => p.id == stage.pointId);
  return state.copyWith(
    fields: kept,
    points: points,
    currentFieldId: keptIds.contains(state.currentFieldId)
        ? state.currentFieldId
        : kept.last.id,
    stage: lostSavedPoint ? const Collecting() : stage,
  );
}

/// Posição da haste no arraste: anda de meio em meio centímetro.
double snapToRodStep(double depthCm) =>
    (depthCm / rodStepCm).round() * rodStepCm;

/// A leitura tem precisão de 0,1 cm, tanto digitada quanto pelos botões.
double _toPrecision(double depthCm) => (depthCm * 10).round() / 10;
