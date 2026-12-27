import '../../domain/survey.dart';

/// Máximo de perfis em uma comparação: o número de cores distinguíveis.
const maximumCompared = 9;

/// Algo que pode ser escolhido no mapa.
sealed class MapTarget {
  const MapTarget();
}

final class PointTarget extends MapTarget {
  const PointTarget(this.pointId);
  final String pointId;

  @override
  bool operator ==(Object other) =>
      other is PointTarget && other.pointId == pointId;

  @override
  int get hashCode => pointId.hashCode;
}

/// Ponto médio da coleta (M).
final class MeanTarget extends MapTarget {
  const MeanTarget();

  @override
  bool operator ==(Object other) => other is MeanTarget;

  @override
  int get hashCode => 0;
}

/// Escolha atual no mapa.
sealed class MapSelection {
  const MapSelection();
}

final class SingleSelection extends MapSelection {
  const SingleSelection(this.target);
  final MapTarget target;
}

/// Dois ou mais perfis, na ordem em que foram incluídos.
final class ComparedSelection extends MapSelection {
  const ComparedSelection(this.targets);
  final List<MapTarget> targets;
}

List<MapTarget> targetsOf(MapSelection selection) => switch (selection) {
  SingleSelection(:final target) => [target],
  ComparedSelection(:final targets) => targets,
};

/// Inclui ou tira [target] da comparação. Com um só perfil restante, volta à
/// escolha simples. Acima do limite, nada muda.
MapSelection toggleCompared(MapSelection selection, MapTarget target) {
  final current = targetsOf(selection);
  final next = current.contains(target)
      ? [
          for (final item in current)
            if (item != target) item,
        ]
      : [...current, target];
  return switch (next) {
    [] => selection,
    [final only] => SingleSelection(only),
    _ when next.length > maximumCompared => selection,
    _ => ComparedSelection(next),
  };
}

/// Primeiro perfil da comparação, ou a própria escolha simples.
MapSelection withoutComparison(MapSelection selection) => switch (selection) {
  SingleSelection() => selection,
  ComparedSelection(:final targets) => SingleSelection(targets.first),
};

/// Tira da escolha o que não está mais no mapa: pontos de outra coleta ou o
/// ponto médio escondido. Sem nada escolhido, vale [fallback].
MapSelection keepAvailable(
  MapSelection? selection,
  Set<MapTarget> available, {
  required MapTarget fallback,
}) {
  final kept = selection == null
      ? const <MapTarget>[]
      : targetsOf(selection).where(available.contains).toList();
  return switch (kept) {
    [] => SingleSelection(fallback),
    [final only] => SingleSelection(only),
    _ => ComparedSelection(kept),
  };
}

/// O ponto médio só faz sentido com pelo menos dois pontos.
bool hasMean(Survey survey, {required bool showMean}) =>
    showMean && survey.points.length >= 2;
