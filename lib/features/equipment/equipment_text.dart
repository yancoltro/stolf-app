import '../../core/format.dart';
import '../../domain/equipment.dart';

/// `4,0 kg · 3,2 kg · 40 cm · 12,8 mm`
String specText(EquipmentSpec spec) => [
  '${decimal(spec.fallingMassKg, 1)} kg',
  '${decimal(spec.restMassKg, 1)} kg',
  '${compact(spec.dropHeightCm)} cm',
  '${decimal(spec.coneDiameterMm, 1)} mm',
].join(' · ');

/// `R = 4,90 + 5,22 N`
String formulaText(ResistanceFormula formula, {int digits = 2}) =>
    'R = ${decimal(formula.a, digits)} + ${decimal(formula.b, digits)} N';

/// Energia por golpe comparada à do Stolf padrão.
String energyText(EnergyComparison energy) {
  final sign = energy.percent >= 0 ? '+' : '−';
  final base =
      'Energia por golpe $sign${energy.percent.abs()}% em relação ao Stolf '
      'padrão.';
  return switch (energy.band) {
    EnergyBand.adequate => '$base Boa faixa.',
    EnergyBand.tooHigh => '$base Poucos golpes por camada, menos resolução.',
    EnergyBand.tooLow => '$base Muitos golpes em solo duro.',
  };
}
