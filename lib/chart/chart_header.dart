import 'package:flutter/widgets.dart';

import '../design_system/surfaces.dart';
import '../design_system/tokens.dart';
import '../domain/soil_class.dart';

/// Nome, subtítulo e pico de um gráfico. É o mesmo no cartão e na tela cheia.
final class ChartHeader extends StatelessWidget {
  const ChartHeader({
    required this.title,
    required this.subtitle,
    this.peak,
    this.actions = const [],
    super.key,
  });

  final String title;
  final String subtitle;
  final ({String text, SoilClass soilClass})? peak;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  style: appText(18, weight: FontWeight.w800, height: 1.3),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: appText(12, color: AppColors.textMuted, tabular: true),
                ),
              ],
            ),
          ),
        ),
      ),
      if (peak case final peak?)
        PeakBadge(text: peak.text, soilClass: peak.soilClass),
      ...actions,
    ],
  );
}
