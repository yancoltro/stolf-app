import 'package:flutter/widgets.dart';

import '../../core/format.dart';
import '../../design_system/art/stolf_art.dart';
import '../../design_system/art/vector.dart';
import '../../design_system/pressable.dart';
import '../../design_system/tokens.dart';
import 'register_view.dart';

/// Botão principal da coleta: registra a leitura com um toque.
final class RegisterButton extends StatelessWidget {
  const RegisterButton({
    required this.view,
    required this.onRegister,
    super.key,
  });

  final RegisterView view;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    final look = _lookOf(view);
    return Pressable(
      onPressed: look.enabled ? onRegister : null,
      label: look.label,
      radius: 20,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 72,
        padding: const EdgeInsets.only(left: 14, right: 16),
        decoration: BoxDecoration(
          color: look.background,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          spacing: 12,
          children: [
            VectorPicture(
              width: 47,
              height: 66,
              viewBox: stolfButtonViewBox,
              root: stolfArt(weight: look.weight, shine: look.shine),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 84),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _line(look.first, look),
                  _line((decimal(view.depthCm, 1), 'cm'), look),
                ],
              ),
            ),
            Container(
              width: 1,
              margin: const EdgeInsets.symmetric(vertical: 14),
              color: look.divider,
            ),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Registrar',
                  style: appText(
                    22,
                    weight: FontWeight.w800,
                    color: AppColors.surface,
                    spacing: -0.3,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _line((String, String) text, _RegisterLook look) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: text.$1,
          style: appText(
            17,
            weight: FontWeight.w800,
            color: look.value,
            tabular: true,
          ),
        ),
        TextSpan(
          text: ' ${text.$2}',
          style: appText(13, color: look.caption),
        ),
      ],
    ),
    maxLines: 1,
  );
}

typedef _RegisterLook = ({
  bool enabled,
  String label,
  (String, String) first,
  Color background,
  Color weight,
  Color shine,
  Color divider,
  Color caption,
  Color value,
});

_RegisterLook _lookOf(RegisterView view) {
  final depth = decimal(view.depthCm, 1);
  return switch (view) {
    InitialReading() => _ready(
      '0º',
      'Registrar leitura inicial em $depth centímetros',
    ),
    NextImpact(:final impact) => _ready(
      '$impactº',
      'Registrar golpe $impact em $depth centímetros',
    ),
    DepthBelowLast(:final minimumCm) => (
      enabled: false,
      label:
          'Profundidade menor que a última leitura, mínimo '
          '${decimal(minimumCm, 1)} centímetros',
      first: (decimal(minimumCm, 1), 'mín.'),
      background: const Color(0xFF5E4630),
      weight: const Color(0xFFA0703F),
      shine: const Color(0xFFD9B48F),
      divider: const Color(0x40FFFFFF),
      caption: const Color(0xFFE9D3BC),
      value: const Color(0xFFFFD9B0),
    ),
  };
}

_RegisterLook _ready(String ordinal, String label) => (
  enabled: true,
  label: label,
  first: (ordinal, 'golpe'),
  background: AppColors.mata,
  weight: AppColors.broto,
  shine: AppColors.brotoLight,
  divider: const Color(0x4DC8D8BE),
  caption: const Color(0xFFA9C29A),
  value: AppColors.surface,
);
