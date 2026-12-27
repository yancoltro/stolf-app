import '../../core/format.dart';
import '../../domain/equipment.dart';

/// Campos do cadastro.
enum EquipmentField { name, fallingMass, restMass, dropHeight, coneDiameter }

/// Texto digitado em cada campo.
typedef EquipmentDraft = Map<EquipmentField, String>;

/// Resultado da conferência do formulário.
sealed class EquipmentFormResult {
  const EquipmentFormResult();
}

final class ValidEquipment extends EquipmentFormResult {
  const ValidEquipment({required this.name, required this.spec});
  final String name;
  final EquipmentSpec spec;
}

final class InvalidEquipment extends EquipmentFormResult {
  const InvalidEquipment(this.errors);
  final Map<EquipmentField, String> errors;
}

/// Medidas informadas, ou `null` enquanto faltar alguma.
EquipmentSpec? specOf(EquipmentDraft draft) {
  final values = [
    for (final field in const [
      EquipmentField.fallingMass,
      EquipmentField.restMass,
      EquipmentField.dropHeight,
      EquipmentField.coneDiameter,
    ])
      if (_measureError(field, draft[field] ?? '') == null)
        parseDecimal(draft[field] ?? ''),
  ];
  return switch (values) {
    [
      final double fallingMass,
      final double restMass,
      final double dropHeight,
      final double diameter,
    ] =>
      EquipmentSpec(
        fallingMassKg: fallingMass,
        restMassKg: restMass,
        dropHeightCm: dropHeight,
        coneDiameterMm: diameter,
      ),
    _ => null,
  };
}

EquipmentFormResult validateEquipment(
  EquipmentDraft draft, {
  required List<Equipment> existing,
}) {
  final errors = <EquipmentField, String>{
    for (final field in EquipmentField.values)
      field: ?switch (field) {
        EquipmentField.name => _nameError(draft[field] ?? '', existing),
        EquipmentField.fallingMass ||
        EquipmentField.restMass ||
        EquipmentField.dropHeight ||
        EquipmentField.coneDiameter => _measureError(field, draft[field] ?? ''),
      },
  };
  final spec = specOf(draft);
  return errors.isEmpty && spec != null
      ? ValidEquipment(
          name: (draft[EquipmentField.name] ?? '').trim(),
          spec: spec,
        )
      : InvalidEquipment(errors);
}

String? _nameError(String text, List<Equipment> existing) {
  final name = text.trim().toLowerCase();
  if (name.isEmpty) return 'Dê um nome ao aparelho';
  return existing.any((equipment) => equipment.name.toLowerCase() == name)
      ? 'Já existe um aparelho com esse nome'
      : null;
}

/// Limites largos: servem para apanhar erro de digitação ou de unidade.
String? _measureError(EquipmentField field, String text) {
  final (min, max) = switch (field) {
    EquipmentField.fallingMass => (0.5, 20.0),
    EquipmentField.restMass => (0.5, 20.0),
    EquipmentField.dropHeight => (10.0, 150.0),
    EquipmentField.coneDiameter => (5.0, 50.0),
    EquipmentField.name => (double.negativeInfinity, double.infinity),
  };
  final value = parseDecimal(text);
  return value == null || value < min || value > max
      ? 'De ${compact(min)} a ${compact(max)}'
      : null;
}
