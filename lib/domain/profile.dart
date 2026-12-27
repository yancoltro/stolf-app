import 'dart:math' as math;

import 'equipment.dart';

/// Camada padrão do método, em cm.
const double standardLayerCm = 5;

/// Leitura da haste após um golpe. O golpe 0 é a leitura inicial, com a haste
/// apoiada só pelo peso próprio.
final class Reading {
  const Reading({required this.impact, required this.depthCm});

  final int impact;
  final double depthCm;

  @override
  bool operator ==(Object other) =>
      other is Reading && other.impact == impact && other.depthCm == depthCm;

  @override
  int get hashCode => Object.hash(impact, depthCm);

  @override
  String toString() => '($impact, $depthCm cm)';
}

/// Resistência média de um intervalo de profundidade.
final class Layer {
  const Layer({
    required this.fromCm,
    required this.toCm,
    required this.impactsPerDm,
    required this.megapascals,
  });

  final double fromCm;
  final double toCm;

  /// N: impactos por decímetro.
  final double impactsPerDm;
  final double megapascals;

  double get middleCm => (fromCm + toCm) / 2;
}

/// Origem de um perfil de resistência.
sealed class Profile {
  const Profile();
}

/// Perfil medido em um ponto.
final class MeasuredProfile extends Profile {
  const MeasuredProfile({required this.readings, required this.formula});

  final List<Reading> readings;
  final ResistanceFormula formula;
}

/// Média dos perfis de um talhão. Em cada camada entram só os pontos que
/// chegaram até ela.
final class MeanProfile extends Profile {
  const MeanProfile(this.members);

  final List<MeasuredProfile> members;
}

/// Impactos acumulados até uma profundidade, interpolados entre leituras.
///
/// Até a leitura inicial a haste desceu pelo peso próprio, então não há
/// impactos. Um golpe que não avançou conta para a camada logo abaixo.
double impactsAt(List<Reading> readings, double depthCm) {
  if (readings.isEmpty || depthCm <= readings.first.depthCm) return 0;
  for (var i = 1; i < readings.length; i++) {
    final above = readings[i - 1];
    final below = readings[i];
    if (depthCm <= below.depthCm) {
      final advance = below.depthCm - above.depthCm;
      return advance == 0
          ? below.impact.toDouble()
          : above.impact +
                (below.impact - above.impact) *
                    (depthCm - above.depthCm) /
                    advance;
    }
  }
  return readings.last.impact.toDouble();
}

double maxDepthOf(Profile profile) => switch (profile) {
  MeasuredProfile(:final readings) =>
    readings.isEmpty ? 0 : readings.last.depthCm,
  MeanProfile(:final members) => members.map(maxDepthOf).fold(0, math.max),
};

/// Resistência entre duas profundidades, ou `null` se nenhum ponto chegou lá.
Layer? layerBetween(Profile profile, double fromCm, double toCm) {
  switch (profile) {
    case MeasuredProfile(:final readings, :final formula):
      if (toCm > maxDepthOf(profile) + 1e-9 || toCm <= fromCm) return null;
      final impacts = impactsAt(readings, toCm) - impactsAt(readings, fromCm);
      final perDm = 10 * impacts / (toCm - fromCm);
      return Layer(
        fromCm: fromCm,
        toCm: toCm,
        impactsPerDm: perDm,
        megapascals: formula.megapascals(perDm),
      );
    case MeanProfile(:final members):
      final layers = members
          .map((member) => layerBetween(member, fromCm, toCm))
          .nonNulls
          .toList();
      return layers.isEmpty
          ? null
          : Layer(
              fromCm: fromCm,
              toCm: toCm,
              impactsPerDm: _mean(layers.map((l) => l.impactsPerDm)),
              megapascals: _mean(layers.map((l) => l.megapascals)),
            );
  }
}

/// Camadas completas do perfil, da superfície para baixo.
///
/// A camada só entra quando a haste a atravessou inteira: uma camada parcial
/// no fim do perfil exageraria a resistência.
List<Layer> completeLayersOf(
  Profile profile, {
  double thicknessCm = standardLayerCm,
}) {
  final count = (maxDepthOf(profile) / thicknessCm + 1e-9).floor();
  return [
    for (var i = 0; i < count; i++)
      ?layerBetween(profile, i * thicknessCm, (i + 1) * thicknessCm),
  ];
}

/// Camadas para relatórios. Um perfil mais raso que uma camada aparece como
/// uma única camada até onde a haste chegou, em vez de sumir do gráfico.
List<Layer> layersOf(Profile profile, {double thicknessCm = standardLayerCm}) {
  final complete = completeLayersOf(profile, thicknessCm: thicknessCm);
  return complete.isNotEmpty
      ? complete
      : [?layerBetween(profile, 0, maxDepthOf(profile))];
}

/// Camada de maior resistência. No empate, vale a mais rasa.
Layer? peakOf(List<Layer> layers) => layers.fold<Layer?>(
  null,
  (peak, layer) =>
      peak == null || layer.megapascals > peak.megapascals ? layer : peak,
);

/// Pico do perfil nas camadas padrão de 5 cm. É o valor que classifica o
/// ponto nas listagens, no mapa e na planilha.
Layer? standardPeakOf(Profile profile) => peakOf(layersOf(profile));

/// Média da resistência ao longo de todo o perfil, ponderada pela espessura.
double? meanResistanceOf(Profile profile) {
  final layers = layersOf(profile);
  if (layers.isEmpty) return null;
  final thickness = layers.fold(0.0, (sum, l) => sum + l.toCm - l.fromCm);
  return layers.fold(
        0.0,
        (sum, l) => sum + l.megapascals * (l.toCm - l.fromCm),
      ) /
      thickness;
}

/// Pico das camadas de 5 cm que tocam o intervalo `[fromCm, toCm)`.
Layer? peakBetween(Profile profile, double fromCm, double toCm) => peakOf(
  layersOf(profile)
      .where((l) => l.fromCm < toCm - 1e-9 && l.toCm > fromCm + 1e-9)
      .toList(),
);

double _mean(Iterable<double> values) =>
    values.reduce((a, b) => a + b) / values.length;
