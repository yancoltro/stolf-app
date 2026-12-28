import 'package:flutter/widgets.dart';

import '../../design_system/surfaces.dart';
import '../../design_system/tokens.dart';
import '../../domain/soil_class.dart';

/// Cores das classes de resistência.
final class SoilLegend extends StatelessWidget {
  const SoilLegend({super.key});

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 12,
    children: [
      for (final soilClass in SoilClass.values)
        ColorKey(
          color: soilClass.color,
          round: true,
          label: switch (soilClass) {
            SoilClass.veryHigh => '${soilClass.shortRange} MPa',
            SoilClass.low ||
            SoilClass.moderate ||
            SoilClass.high => soilClass.shortRange,
          },
        ),
    ],
  );
}

/// Legenda completa da lista de talhões: o nome de cada classe e, embaixo, a
/// sua faixa em MPa. Encolhe para caber em uma linha no celular.
final class SoilClassKey extends StatelessWidget {
  const SoilClassKey({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        spacing: 16,
        children: [
          for (final soilClass in SoilClass.values)
            MergeSemantics(
              child: Column(
                spacing: 1,
                children: [
                  ColorKey(color: soilClass.color, label: soilClass.label),
                  Text(
                    '${soilClass.shortRange} MPa',
                    style: appText(11, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
