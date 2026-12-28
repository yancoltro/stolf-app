import '../domain/equipment.dart';
import '../domain/survey.dart';
import 'settings.dart';

/// Tudo o que pode mudar o estado do app.
///
/// Horários, identificadores e localização chegam prontos no evento, para o
/// redutor continuar sendo uma função pura.
sealed class AppEvent {
  const AppEvent();
}

// Coleta

/// A haste foi arrastada até uma profundidade.
final class RodMoved extends AppEvent {
  const RodMoved(this.depthCm);
  final double depthCm;
}

/// Os botões + e − ou as setas do teclado foram usados.
final class RodNudged extends AppEvent {
  const RodNudged(this.deltaCm);
  final double deltaCm;
}

/// A profundidade foi digitada. Pode ficar abaixo da última leitura, e nesse
/// caso o registro fica bloqueado até ser corrigida.
final class DepthTyped extends AppEvent {
  const DepthTyped(this.depthCm);
  final double depthCm;
}

final class ReadingRegistered extends AppEvent {
  const ReadingRegistered();
}

final class LastReadingUndone extends AppEvent {
  const LastReadingUndone();
}

final class PointFinished extends AppEvent {
  const PointFinished({
    required this.pointId,
    required this.finishedAt,
    this.location,
  });

  final String pointId;
  final DateTime finishedAt;
  final GeoPoint? location;
}

final class PointReopened extends AppEvent {
  const PointReopened();
}

final class NextPointStarted extends AppEvent {
  const NextPointStarted();
}

// Talhões

final class FieldSelected extends AppEvent {
  const FieldSelected(this.fieldId);
  final String fieldId;
}

/// Cria um talhão e passa a coletar nele. Nome vazio vira nome automático.
final class FieldCreated extends AppEvent {
  const FieldCreated({
    required this.fieldId,
    required this.name,
    required this.createdAt,
  });

  final String fieldId;
  final String name;
  final DateTime createdAt;
}

/// Troca o nome de um talhão. Um nome vazio ou repetido é ignorado.
final class FieldRenamed extends AppEvent {
  const FieldRenamed({required this.fieldId, required this.name});

  final String fieldId;
  final String name;
}

/// Apaga um talhão e os seus pontos. Se ele for o único do usuário, um novo
/// entra no lugar, como no primeiro uso.
final class FieldDeleted extends AppEvent {
  const FieldDeleted({
    required this.fieldId,
    required this.replacementId,
    required this.deletedAt,
  });

  final String fieldId;
  final String replacementId;
  final DateTime deletedAt;
}

// Equipamentos

final class EquipmentSelected extends AppEvent {
  const EquipmentSelected(this.equipmentId);
  final String equipmentId;
}

/// Cadastra um aparelho e passa a usá-lo.
final class EquipmentAdded extends AppEvent {
  const EquipmentAdded(this.equipment);
  final CustomEquipment equipment;
}

// Preferências

final class SettingsChanged extends AppEvent {
  const SettingsChanged(this.change);

  /// Aplicada às preferências do momento, para dois toques seguidos não
  /// desfazerem um ao outro.
  final AppSettings Function(AppSettings current) change;
}

// Dados de exemplo

final class ExamplesLoaded extends AppEvent {
  const ExamplesLoaded({required this.fields, required this.points});
  final List<Field> fields;
  final List<SamplePoint> points;
}

final class ExamplesRemoved extends AppEvent {
  const ExamplesRemoved();
}
