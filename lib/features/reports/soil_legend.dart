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
