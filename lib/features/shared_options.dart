import '../design_system/selection.dart';
import '../state/settings.dart';

/// Opções de posição da legenda, iguais em todos os gráficos.
final List<Choice<LegendPosition>> legendChoices = [
  for (final position in LegendPosition.values)
    (
      value: position,
      label: switch (position) {
        LegendPosition.none => 'Não',
        LegendPosition.top => 'Topo',
        LegendPosition.bottom => 'Embaixo',
        LegendPosition.right => 'Direita',
      },
    ),
];
