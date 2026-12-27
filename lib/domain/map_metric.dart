import 'profile.dart';

/// O que define a cor dos pontos no mapa.
sealed class MapMetric {
  const MapMetric();
}

/// Maior valor do ponto, em qualquer profundidade.
final class ProfilePeak extends MapMetric {
  const ProfilePeak();
}

/// Maior valor de 0 a 20 cm.
final class TopsoilPeak extends MapMetric {
  const TopsoilPeak();
}

/// Maior valor de 20 a 40 cm.
final class SubsoilPeak extends MapMetric {
  const SubsoilPeak();
}

/// Maior valor em um intervalo escolhido pelo usuário.
final class CustomRangePeak extends MapMetric {
  const CustomRangePeak({required this.fromCm, required this.toCm});

  final double fromCm;
  final double toCm;
}

/// Média de todas as leituras do ponto.
final class ProfileMean extends MapMetric {
  const ProfileMean();
}

/// Valor em MPa que colore o ponto, ou `null` se ele não alcançou a
/// profundidade pedida.
double? metricValue(MapMetric metric, Profile profile) => switch (metric) {
  ProfilePeak() => standardPeakOf(profile)?.megapascals,
  TopsoilPeak() => peakBetween(profile, 0, 20)?.megapascals,
  SubsoilPeak() => peakBetween(profile, 20, 40)?.megapascals,
  CustomRangePeak(:final fromCm, :final toCm) => peakBetween(
    profile,
    fromCm,
    toCm,
  )?.megapascals,
  ProfileMean() => meanResistanceOf(profile),
};
