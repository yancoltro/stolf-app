import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scope.dart';
import '../../app/page_frame.dart';
import '../../app/routes.dart';
import '../../core/format.dart';
import '../../design_system/art/icons.dart';
import '../../design_system/art/vector.dart';
import '../../design_system/buttons.dart';
import '../../design_system/fields.dart';
import '../../design_system/overlays.dart';
import '../../design_system/page_layout.dart';
import '../../design_system/surfaces.dart';
import '../../design_system/tokens.dart';
import '../../domain/equipment.dart';
import '../../state/app_event.dart';
import 'equipment_form.dart';
import 'equipment_text.dart';

/// Cadastro de um aparelho feito pelo usuário.
final class NewEquipmentPage extends StatefulWidget {
  const NewEquipmentPage({super.key});

  @override
  State<NewEquipmentPage> createState() => _NewEquipmentPageState();
}

final class _NewEquipmentPageState extends State<NewEquipmentPage> {
  late final _controllers = {
    for (final field in EquipmentField.values)
      field: TextEditingController()..addListener(_refresh),
  };
  bool _submitted = false;

  void _refresh() => setState(() {});

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  EquipmentDraft get _draft => {
    for (final MapEntry(:key, :value) in _controllers.entries) key: value.text,
  };

  void _save() {
    final services = context.services;
    final result = validateEquipment(
      _draft,
      existing: services.store.value.equipments,
    );
    switch (result) {
      case InvalidEquipment():
        setState(() => _submitted = true);
      case ValidEquipment(:final name, :final spec):
        context
          ..dispatch(
            EquipmentAdded(
              CustomEquipment(id: services.newId(), name: name, spec: spec),
            ),
          )
          ..go(Routes.equipment);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    final errors = switch (validateEquipment(
      draft,
      existing: context.appState.equipments,
    )) {
      InvalidEquipment(:final errors) when _submitted => errors,
      InvalidEquipment() ||
      ValidEquipment() => const <EquipmentField, String>{},
    };
    Widget input(EquipmentField field, String label, String placeholder) =>
        AppTextField(
          controller: _controllers[field]!,
          label: label,
          placeholder: placeholder,
          numeric: field != EquipmentField.name,
          errorText: errors[field],
        );
    final header = BackHeader(
      title: 'Novo equipamento',
      subtitle: 'Equipamentos',
      backLabel: 'Voltar para Equipamentos',
      onBack: () => context.go(Routes.equipment),
    );
    const diagram = AppCard(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Center(child: _MeasuresDiagram()),
    );
    final form = AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Text(
            'Para um Stolf feito por você. Pese as peças e meça o cone com '
            'paquímetro.',
            style: appText(12, color: AppColors.textMuted),
          ),
          input(EquipmentField.name, 'Nome', 'Stolf caseiro'),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Expanded(
                child: input(
                  EquipmentField.fallingMass,
                  'Peso que cai (kg)',
                  'Ex.: 4',
                ),
              ),
              Expanded(
                child: input(
                  EquipmentField.restMass,
                  'Resto do aparelho (kg)',
                  'Ex.: 3,2',
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Expanded(
                child: input(
                  EquipmentField.dropHeight,
                  'Altura de queda (cm)',
                  'Ex.: 40',
                ),
              ),
              Expanded(
                child: input(
                  EquipmentField.coneDiameter,
                  'Diâmetro do cone (mm)',
                  'Ex.: 12,8',
                ),
              ),
            ],
          ),
          _FormulaPreview(spec: specOf(draft)),
        ],
      ),
    );
    final buttons = Row(
      spacing: 10,
      children: [
        Expanded(
          child: AppButton(
            text: 'Cancelar',
            tone: ButtonTone.outline,
            onPressed: () => context.go(Routes.equipment),
          ),
        ),
        Expanded(
          flex: 2,
          child: AppButton(text: 'Salvar equipamento', onPressed: _save),
        ),
      ],
    );
    return PageFrame(
      builder: (layout) => switch (layout) {
        PageLayout.stacked => PageContent(
          footer: buttons,
          children: [header, diagram, form],
        ),
        PageLayout.columns => PageContent(
          children: [
            header,
            PageColumns(first: const [diagram], second: [form, buttons]),
          ],
        ),
      },
    );
  }
}

/// Fórmula calculada enquanto o usuário digita.
final class _FormulaPreview extends StatelessWidget {
  const _FormulaPreview({required this.spec});

  final EquipmentSpec? spec;

  @override
  Widget build(BuildContext context) {
    final spec = this.spec;
    final energy = spec == null ? null : compareEnergy(spec);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
          decoration: BoxDecoration(
            color: AppColors.palha,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fórmula deste equipamento',
                      style: appText(
                        11,
                        weight: FontWeight.w700,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Text(
                      spec == null
                          ? 'Preencha as medidas'
                          : formulaText(dutchFormula(spec)),
                      style: appText(
                        15,
                        weight: FontWeight.w800,
                        tabular: true,
                        color: spec == null
                            ? AppColors.textFaint
                            : AppColors.mata,
                      ),
                    ),
                  ],
                ),
              ),
              AppIconButton(
                icon: AppIcon.info,
                label: 'Ver detalhes do cálculo',
                size: 44,
                iconSize: 24,
                color: AppColors.folha,
                weight: 2.2,
                onPressed: () => showAppSheet<void>(
                  context,
                  label: 'Detalhes do cálculo',
                  builder: (_) => _CalculationSheet(spec: spec),
                ),
              ),
            ],
          ),
        ),
        if (energy != null)
          ...switch (energy.band) {
            EnergyBand.tooHigh || EnergyBand.tooLow => [
              Text(
                energyText(energy),
                style: appText(
                  12,
                  weight: FontWeight.w700,
                  color: AppColors.terra,
                ),
              ),
            ],
            EnergyBand.adequate => const <Widget>[],
          },
      ],
    );
  }
}

final class _CalculationSheet extends StatelessWidget {
  const _CalculationSheet({required this.spec});

  final EquipmentSpec? spec;

  @override
  Widget build(BuildContext context) {
    final detail = appText(
      13,
      weight: FontWeight.w600,
      color: AppColors.textMuted,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        const SheetHeader(title: 'Como o app calcula'),
        Text(
          'Fórmula dos holandeses (Stolf, 1991) com as medidas informadas. '
          'N = golpes por decímetro.',
          style: appText(12, color: AppColors.textMuted),
        ),
        if (spec case final spec?)
          ..._results(spec, detail)
        else
          Text('Preencha as medidas para ver a fórmula.', style: detail),
      ],
    );
  }

  static List<Widget> _results(EquipmentSpec spec, TextStyle detail) {
    final formula = dutchFormula(spec);
    final inMpa = ResistanceFormula(
      a: formula.a * mpaPerKgfCm2,
      b: formula.b * mpaPerKgfCm2,
    );
    final energy = compareEnergy(spec);
    return [
      Text(
        '${formulaText(formula)}  kgf/cm²',
        style: appText(20, weight: FontWeight.w800, tabular: true),
      ),
      Text('${formulaText(inMpa, digits: 3)}  MPa', style: detail),
      Text('Área do cone: ${decimal(coneAreaCm2(spec), 2)} cm²', style: detail),
      Text(
        energyText(energy),
        style: appText(
          12,
          weight: FontWeight.w700,
          color: switch (energy.band) {
            EnergyBand.adequate => AppColors.folha,
            EnergyBand.tooHigh || EnergyBand.tooLow => AppColors.terra,
          },
        ),
      ),
    ];
  }
}

/// Onde medir cada parte do aparelho.
final class _MeasuresDiagram extends StatelessWidget {
  const _MeasuresDiagram();

  static final _drawing = VectorGroup([
    VectorShape(circlePath(50, 10, 6), fill: AppColors.mata),
    VectorShape(rectPath(48, 14, 4, 118), fill: AppColors.mata),
    VectorShape(
      rectPath(36, 22, 28, 26),
      fill: AppColors.broto,
      stroke: AppColors.mata,
      strokeWidth: 1.5,
    ),
    VectorShape(rectPath(32, 88, 36, 7), fill: AppColors.mata),
    const VectorShape('M44 132 L56 132 L50 148 Z', fill: AppColors.mata),
    const VectorShape(
      'M78 48 V88 M74 53 L78 47 L82 53 M74 83 L78 89 L82 83 M40 152 H60',
      stroke: AppColors.terra,
      strokeWidth: 1.5,
    ),
  ]);

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: SizedBox(
      width: 318,
      height: 156,
      child: Stack(
        children: [
          VectorPicture(
            width: 318,
            height: 156,
            viewBox: const Rect.fromLTWH(0, 0, 318, 156),
            root: _drawing,
          ),
          for (final (top, title, detail) in const [
            (20.0, 'M · peso que cai', ''),
            (60.0, 'h · altura de queda', 'da base do peso até o batente'),
            (100.0, 'm · resto do aparelho', 'haste, batente, manopla e cone'),
            (138.0, 'd · diâmetro da base do cone', ''),
          ])
            Positioned(
              left: 104,
              top: top,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: appText(12, weight: FontWeight.w800, height: 1.2),
                  ),
                  if (detail.isNotEmpty)
                    Text(
                      detail,
                      style: appText(
                        10,
                        color: AppColors.textMuted,
                        height: 1.2,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
