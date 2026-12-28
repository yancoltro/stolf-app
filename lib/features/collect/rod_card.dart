import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../app/tab_pages.dart';
import '../../core/format.dart';
import '../../design_system/art/dash_path.dart';
import '../../design_system/art/icons.dart';
import '../../design_system/buttons.dart';
import '../../design_system/fields.dart';
import '../../design_system/surfaces.dart';
import '../../design_system/tokens.dart';
import '../../state/app_event.dart';
import '../../state/app_state.dart';
import '../../state/reducer.dart';
import 'rod_ruler.dart';

/// Leitura da profundidade: haste, número digitável e botões − e +.
final class RodCard extends StatelessWidget {
  const RodCard({required this.draft, this.height = 200, super.key});

  final Collecting draft;
  final double height;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Row(
      spacing: 14,
      children: [
        TabSwipeBarrier(
          child: RodRuler(
            depthCm: draft.depthCm,
            lastDepthCm: draft.last?.depthCm,
            height: height,
            onChanged: (depth) => context.dispatch(RodMoved(depth)),
            onNudged: (delta) => context.dispatch(RodNudged(delta)),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: height,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Profundidade na haste',
                  textAlign: TextAlign.center,
                  style: appText(
                    13,
                    weight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                _DepthInput(depthCm: draft.depthCm),
                Row(
                  spacing: 10,
                  children: [
                    Expanded(
                      child: StepButton(
                        icon: AppIcon.minus,
                        label: 'Diminuir 0,5 cm',
                        onPressed: () =>
                            context.dispatch(const RodNudged(-rodStepCm)),
                      ),
                    ),
                    Expanded(
                      child: StepButton(
                        icon: AppIcon.plus,
                        label: 'Aumentar 0,5 cm',
                        onPressed: () =>
                            context.dispatch(const RodNudged(rodStepCm)),
                      ),
                    ),
                  ],
                ),
                if (height >= 190)
                  Text(
                    'Arraste a haste ou toque no número. '
                    'A linha tracejada é a última leitura.',
                    textAlign: TextAlign.center,
                    style: appText(11, color: AppColors.textMuted, height: 1.3),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

final class _DepthInput extends StatelessWidget {
  const _DepthInput({required this.depthCm});

  final double depthCm;

  void _onTyped(BuildContext context, String text) {
    final depth = parseDecimal(text);
    if (depth != null) context.dispatch(DepthTyped(depth));
  }

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: 4,
    children: [
      Expanded(
        child: CustomPaint(
          foregroundPainter: const _DashedUnderline(),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: InlineNumberField(
              value: compact(depthCm),
              label: 'Digitar profundidade em centímetros',
              textAlign: TextAlign.center,
              onChanged: (text) => _onTyped(context, text),
              style: appText(
                50,
                weight: FontWeight.w800,
                height: 1.1,
                spacing: -2,
                tabular: true,
              ),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          'cm',
          style: appText(
            18,
            weight: FontWeight.w700,
            color: AppColors.textMuted,
          ),
        ),
      ),
    ],
  );
}

/// Sublinhado que indica que o número pode ser digitado.
final class _DashedUnderline extends CustomPainter {
  const _DashedUnderline();

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    dashPath(
      Path()
        ..moveTo(0, size.height - 1)
        ..lineTo(size.width, size.height - 1),
      const [6, 4],
    ),
    Paint()
      ..color = AppColors.trackOff
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2,
  );

  @override
  bool shouldRepaint(_DashedUnderline oldDelegate) => false;
}
