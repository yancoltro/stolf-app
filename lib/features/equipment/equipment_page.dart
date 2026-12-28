import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scope.dart';
import '../../app/page_frame.dart';
import '../../app/routes.dart';
import '../../core/format.dart';
import '../../design_system/art/icons.dart';
import '../../design_system/buttons.dart';
import '../../design_system/info_button.dart';
import '../../design_system/page_layout.dart';
import '../../design_system/selection.dart';
import '../../design_system/surfaces.dart';
import '../../design_system/tokens.dart';
import '../../domain/equipment.dart';
import '../../state/app_event.dart';
import 'equipment_text.dart';

/// Aparelhos disponíveis para a coleta.
final class EquipmentPage extends StatelessWidget {
  const EquipmentPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.appState;
    final canAdd = context.services.flags.customEquipment;
    final header = PageHeader(
      title: 'Equipamentos',
      subtitle: canAdd
          ? 'Toque para usar na coleta'
          : 'Aparelho usado na coleta',
      info: InfoButton(
        label: 'Sobre os equipamentos',
        title: 'Equipamentos',
        paragraphs: canAdd
            ? const [
                'O equipamento marcado é usado nas próximas coletas.',
                'A fórmula de cada um é calculada a partir das medidas '
                    'cadastradas.',
              ]
            : const [
                'Todas as coletas usam o Stolf padrão.',
                'Em breve, você poderá cadastrar outros aparelhos, '
                    'inclusive caseiros, e o app calculará a fórmula pelas '
                    'medidas de cada um.',
              ],
      ),
    );
    final cards = [
      for (final equipment in state.equipments)
        _EquipmentCard(
          equipment: equipment,
          active: equipment.id == state.activeEquipment.id,
        ),
    ];
    Widget add({required double height}) => canAdd
        ? AppButton(
            text: 'Novo equipamento',
            icon: AppIcon.plus,
            iconColor: AppColors.brotoLight,
            height: height,
            radius: 18,
            fontSize: 16,
            onPressed: () => context.go(Routes.newEquipment),
          )
        : _ComingSoonButton(height: height);
    return PageFrame(
      builder: (layout) => switch (layout) {
        PageLayout.stacked => PageContent(
          footer: add(height: 56),
          children: [header, ...cards],
        ),
        PageLayout.columns => PageContent(
          children: [
            header,
            // Da altura do cartão ao lado.
            CardGrid(layout: layout, children: [...cards, add(height: 60)]),
          ],
        ),
      },
    );
  }
}

final class _EquipmentCard extends StatelessWidget {
  const _EquipmentCard({required this.equipment, required this.active});

  final Equipment equipment;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final formula = formulaOf(equipment);
    final tag = active
        ? 'EM USO'
        : switch (equipment) {
            StandardStolf() => 'PADRÃO',
            CustomEquipment() => 'CASEIRO',
          };
    return RadioCard(
      selected: active,
      radius: 18,
      label:
          '${equipment.name}, $tag. ${specText(equipment.spec)}. '
          '${formulaText(formula)}',
      onPressed: () => context.dispatch(EquipmentSelected(equipment.id)),
      trailing: Text(
        '${decimal(formula.a, 2)}\n+ ${decimal(formula.b, 2)} N',
        textAlign: TextAlign.right,
        style: appText(12, weight: FontWeight.w800, tabular: true),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Row(
            spacing: 6,
            children: [
              Flexible(
                child: Text(
                  equipment.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: appText(15, weight: FontWeight.w700),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.leafTint,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  tag,
                  style: appText(
                    10,
                    weight: FontWeight.w800,
                    color: AppColors.folha,
                  ),
                ),
              ),
            ],
          ),
          Text(
            specText(equipment.spec),
            style: appText(12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

final class _ComingSoonButton extends StatelessWidget {
  const _ComingSoonButton({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: false,
    label: 'Novo equipamento, em breve',
    excludeSemantics: true,
    child: DashedBox(
      radius: 18,
      child: SizedBox(
        height: height,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 10,
          children: [
            const AppIconView(
              AppIcon.plus,
              size: 20,
              color: Color(0xFF8A9A8C),
              weight: 2.8,
            ),
            Text(
              'Novo equipamento',
              style: appText(
                16,
                weight: FontWeight.w800,
                color: AppColors.textFaint,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE6EADF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'em breve',
                style: appText(
                  12,
                  weight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
