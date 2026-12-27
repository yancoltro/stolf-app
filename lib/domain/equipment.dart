import 'dart:math' as math;

/// Fator exato de kgf/cm² para MPa.
///
/// Stolf et al. (2014) usam 0,1 (g = 10 m/s²); a diferença é de cerca de 2%.
/// O app adota o fator exato, como no protótipo.
const double mpaPerKgfCm2 = 0.0980665;

/// Reta `R = a + b·N`, com R em kgf/cm² e N em impactos por decímetro.
final class ResistanceFormula {
  const ResistanceFormula({required this.a, required this.b});

  final double a;
  final double b;

  double kgfPerCm2(double impactsPerDm) => a + b * impactsPerDm;

  double megapascals(double impactsPerDm) =>
      mpaPerKgfCm2 * kgfPerCm2(impactsPerDm);
}

/// Medidas de um penetrômetro de impacto.
final class EquipmentSpec {
  const EquipmentSpec({
    required this.fallingMassKg,
    required this.restMassKg,
    required this.dropHeightCm,
    required this.coneDiameterMm,
  });

  /// M: peso que cai.
  final double fallingMassKg;

  /// m: resto do aparelho (haste, batente, manopla e cone).
  final double restMassKg;

  /// h: altura de queda, da base do peso até o batente.
  final double dropHeightCm;

  /// d: diâmetro da base do cone.
  final double coneDiameterMm;
}

/// Aparelho usado em uma coleta.
sealed class Equipment {
  const Equipment();

  String get id;
  String get name;
  EquipmentSpec get spec;
}

/// Penetrômetro modelo IAA/Planalsucar-Stolf.
final class StandardStolf extends Equipment {
  const StandardStolf();

  static const standardId = 'stolf-padrao';

  @override
  String get id => standardId;

  @override
  String get name => 'Stolf padrão';

  @override
  EquipmentSpec get spec => const EquipmentSpec(
    fallingMassKg: 4,
    restMassKg: 3.2,
    dropHeightCm: 40,
    coneDiameterMm: 12.8,
  );
}

/// Aparelho cadastrado pelo usuário.
final class CustomEquipment extends Equipment {
  const CustomEquipment({
    required this.id,
    required this.name,
    required this.spec,
  });

  @override
  final String id;

  @override
  final String name;

  @override
  final EquipmentSpec spec;
}

/// Área da base do cone em cm².
double coneAreaCm2(EquipmentSpec spec) =>
    math.pi * spec.coneDiameterMm * spec.coneDiameterMm / 4 / 100;

/// Fórmula dos holandeses (Stolf, 1991) para medidas quaisquer.
ResistanceFormula dutchFormula(EquipmentSpec spec) {
  final area = coneAreaCm2(spec);
  final total = spec.fallingMassKg + spec.restMassKg;
  return ResistanceFormula(
    a: total / area,
    b:
        spec.fallingMassKg *
        spec.fallingMassKg *
        spec.dropHeightCm /
        (10 * area * total),
  );
}

/// O Stolf padrão usa os coeficientes publicados, `R = 5,6 + 6,89 N`. Os
/// demais aparelhos têm a reta calculada pelas próprias medidas.
ResistanceFormula formulaOf(Equipment equipment) => switch (equipment) {
  StandardStolf() => const ResistanceFormula(a: 5.6, b: 6.89),
  CustomEquipment(:final spec) => dutchFormula(spec),
};

/// Faixa da energia por golpe em relação ao Stolf padrão.
enum EnergyBand { adequate, tooHigh, tooLow }

final class EnergyComparison {
  const EnergyComparison({required this.percent, required this.band});

  /// Diferença em relação ao Stolf padrão, em %.
  final int percent;
  final EnergyBand band;
}

EnergyComparison compareEnergy(EquipmentSpec spec) {
  const standardEnergy = 4.0 * 40.0;
  final energy = spec.fallingMassKg * spec.dropHeightCm;
  final percent = ((energy / standardEnergy - 1) * 100).round();
  return EnergyComparison(
    percent: percent,
    band: switch (percent) {
      > 25 => EnergyBand.tooHigh,
      < -25 => EnergyBand.tooLow,
      _ => EnergyBand.adequate,
    },
  );
}
