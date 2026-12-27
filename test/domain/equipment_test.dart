import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/domain/equipment.dart';
import 'package:stolf_app/features/equipment/equipment_form.dart';
import 'package:stolf_app/features/equipment/equipment_text.dart';

import '../support/fixtures.dart';

void main() {
  group('fórmula', () {
    test('Stolf padrão usa os coeficientes publicados', () {
      final formula = formulaOf(const StandardStolf());
      expect((formula.a, formula.b), (5.6, 6.89));
    });

    test('a fórmula dos holandeses chega perto do publicado', () {
      final formula = dutchFormula(const StandardStolf().spec);
      expect(formula.a, closeTo(5.6, 0.01));
      expect(formula.b, closeTo(6.89, 0.03));
    });

    test('aparelho caseiro tem a fórmula das próprias medidas', () {
      expect(formulaText(formulaOf(homemade)), 'R = 4,90 + 5,22 N');
      expect(coneAreaCm2(homemadeSpec), closeTo(1.327, 0.001));
    });
  });

  group('energia por golpe', () {
    EnergyBand band(double mass, double height) => compareEnergy(
      EquipmentSpec(
        fallingMassKg: mass,
        restMassKg: 3,
        dropHeightCm: height,
        coneDiameterMm: 12.8,
      ),
    ).band;

    test('até 25% de diferença é adequada', () {
      expect(band(4, 40), EnergyBand.adequate);
      expect(band(5, 40), EnergyBand.adequate);
      expect(band(3, 40), EnergyBand.adequate);
    });

    test('fora da faixa avisa para que lado', () {
      expect(band(5.1, 40), EnergyBand.tooHigh);
      expect(band(2.9, 40), EnergyBand.tooLow);
    });

    test('mostra o sinal da diferença', () {
      expect(energyText(compareEnergy(homemadeSpec)), contains('−6%'));
      expect(
        energyText(compareEnergy(const StandardStolf().spec)),
        contains('+0%'),
      );
    });
  });

  test('medidas em uma linha', () {
    expect(
      specText(const StandardStolf().spec),
      '4,0 kg · 3,2 kg · 40 cm · 12,8 mm',
    );
  });

  group('cadastro', () {
    const filled = {
      EquipmentField.name: ' Stolf caseiro ',
      EquipmentField.fallingMass: '3',
      EquipmentField.restMass: '3,5',
      EquipmentField.dropHeight: '50',
      EquipmentField.coneDiameter: '13',
    };

    EquipmentFormResult validate(
      EquipmentDraft draft, {
      List<Equipment> existing = const [StandardStolf()],
    }) => validateEquipment(draft, existing: existing);

    test('aceita medidas válidas e limpa o nome', () {
      final result = validate(filled) as ValidEquipment;
      expect(result.name, 'Stolf caseiro');
      expect(formulaText(dutchFormula(result.spec)), 'R = 4,90 + 5,22 N');
    });

    test('formulário vazio aponta todos os campos', () {
      final result = validate(const {}) as InvalidEquipment;
      expect(result.errors.keys, EquipmentField.values);
    });

    test('recusa nome repetido, sem diferenciar maiúsculas', () {
      final result = validate({
        ...filled,
        EquipmentField.name: 'STOLF PADRÃO',
      }) as InvalidEquipment;
      expect(result.errors.keys, [EquipmentField.name]);
    });

    test('apanha troca de unidade', () {
      // 0,4 m em vez de 40 cm e 1,28 cm em vez de 12,8 mm.
      final result = validate({
        ...filled,
        EquipmentField.dropHeight: '0,4',
        EquipmentField.coneDiameter: '1,28',
      }) as InvalidEquipment;
      expect(result.errors.keys, [
        EquipmentField.dropHeight,
        EquipmentField.coneDiameter,
      ]);
    });

    test('a prévia da fórmula espera todas as medidas', () {
      expect(specOf({...filled, EquipmentField.restMass: ''}), isNull);
      expect(specOf({...filled, EquipmentField.name: ''}), isNotNull);
    });
  });
}
