import '../domain/equipment.dart';
import '../domain/profile.dart';
import '../domain/survey.dart';
import 'settings.dart';

/// Etapa da tela de coleta.
sealed class CollectStage {
  const CollectStage();
}

/// Ponto em andamento. É gravado a cada golpe, para sobreviver a um navegador
/// fechado no meio do campo.
final class Collecting extends CollectStage {
  const Collecting({this.readings = const [], this.depthCm = 0});

  final List<Reading> readings;

  /// Profundidade mostrada na haste, ainda não registrada.
  final double depthCm;

  Reading? get last => readings.lastOrNull;
  double get minimumDepthCm => last?.depthCm ?? 0;

  /// Impacto que o próximo registro terá: 0 na leitura inicial.
  int get nextImpact => last == null ? 0 : last!.impact + 1;

  /// A haste não sobe: a leitura não pode ser menor que a anterior.
  bool get canRegister => depthCm >= minimumDepthCm;

  /// Um ponto precisa da leitura inicial e de pelo menos um golpe.
  bool get canFinish => readings.length >= 2;

  Collecting copyWith({List<Reading>? readings, double? depthCm}) => Collecting(
    readings: readings ?? this.readings,
    depthCm: depthCm ?? this.depthCm,
  );
}

/// Ponto recém-concluído, com "Desfazer" disponível até o próximo começar.
final class PointSaved extends CollectStage {
  const PointSaved(this.pointId);

  final String pointId;
}

final class AppState {
  const AppState({
    required this.fields,
    required this.currentFieldId,
    this.points = const [],
    this.customEquipments = const [],
    this.activeEquipmentId = StandardStolf.standardId,
    this.stage = const Collecting(),
    this.settings = const AppSettings(),
  });

  final List<Field> fields;
  final List<SamplePoint> points;
  final List<CustomEquipment> customEquipments;
  final String activeEquipmentId;
  final String currentFieldId;
  final CollectStage stage;
  final AppSettings settings;

  Field get currentField => fields.firstWhere(
    (field) => field.id == currentFieldId,
    orElse: () => fields.first,
  );

  List<Equipment> get equipments => [
    const StandardStolf(),
    ...customEquipments,
  ];

  Equipment get activeEquipment => equipments.firstWhere(
    (equipment) => equipment.id == activeEquipmentId,
    orElse: () => const StandardStolf(),
  );

  bool get hasExamples => fields.any((field) => field.isExample);

  AppState copyWith({
    List<Field>? fields,
    List<SamplePoint>? points,
    List<CustomEquipment>? customEquipments,
    String? activeEquipmentId,
    String? currentFieldId,
    CollectStage? stage,
    AppSettings? settings,
  }) => AppState(
    fields: fields ?? this.fields,
    points: points ?? this.points,
    customEquipments: customEquipments ?? this.customEquipments,
    activeEquipmentId: activeEquipmentId ?? this.activeEquipmentId,
    currentFieldId: currentFieldId ?? this.currentFieldId,
    stage: stage ?? this.stage,
    settings: settings ?? this.settings,
  );
}

/// Talhão com que o app começa, para sempre haver onde coletar.
Field firstField({required String id, required DateTime createdAt}) =>
    Field(id: id, name: 'Talhão 1', createdAt: createdAt);

/// Primeiro uso: um talhão com nome automático, pronto para coletar.
AppState firstRunState({required String fieldId, required DateTime now}) =>
    AppState(
      fields: [firstField(id: fieldId, createdAt: now)],
      currentFieldId: fieldId,
    );
