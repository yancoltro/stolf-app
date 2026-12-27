/// Classes do Soil Survey Staff (1993), adaptadas por Arshad et al. (1996) e
/// agrupadas em quatro faixas para leitura rápida no campo.
enum SoilClass { low, moderate, high, veryHigh }

/// Limite acima do qual o ponto é contado como crítico nas listagens.
const double criticalResistanceMpa = 2;

SoilClass classify(double megapascals) => switch (megapascals) {
  < 1 => SoilClass.low,
  < 2 => SoilClass.moderate,
  < 4 => SoilClass.high,
  _ => SoilClass.veryHigh,
};

bool isCritical(SoilClass soilClass) => switch (soilClass) {
  SoilClass.low || SoilClass.moderate => false,
  SoilClass.high || SoilClass.veryHigh => true,
};

extension SoilClassLabels on SoilClass {
  String get label => switch (this) {
    SoilClass.low => 'Baixa',
    SoilClass.moderate => 'Moderada',
    SoilClass.high => 'Alta',
    SoilClass.veryHigh => 'Muito alta',
  };

  /// Faixa curta, usada em legendas horizontais.
  String get shortRange => switch (this) {
    SoilClass.low => '<1',
    SoilClass.moderate => '1–2',
    SoilClass.high => '2–4',
    SoilClass.veryHigh => '>4',
  };

  /// Faixa por extenso, usada na legenda lateral.
  String get longRange => switch (this) {
    SoilClass.low => '< 1 MPa',
    SoilClass.moderate => '1 a 2',
    SoilClass.high => '2 a 4',
    SoilClass.veryHigh => '> 4 MPa',
  };
}
