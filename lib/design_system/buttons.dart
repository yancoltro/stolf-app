import 'package:flutter/widgets.dart';

import 'art/icons.dart';
import 'pressable.dart';
import 'tokens.dart';

/// Aparência de um botão.
enum ButtonTone { dark, bright, outline, ghost, danger }

extension _ToneStyle on ButtonTone {
  Color get background => switch (this) {
    ButtonTone.dark => AppColors.mata,
    ButtonTone.bright => AppColors.broto,
    ButtonTone.outline => AppColors.surface,
    ButtonTone.ghost => const Color(0x00000000),
    ButtonTone.danger => AppColors.warning,
  };

  Color get foreground => switch (this) {
    ButtonTone.dark || ButtonTone.danger => AppColors.surface,
    ButtonTone.bright || ButtonTone.outline => AppColors.mata,
    ButtonTone.ghost => AppColors.folha,
  };

  Border? get border => switch (this) {
    ButtonTone.outline => Border.all(color: AppColors.border, width: 2),
    ButtonTone.dark ||
    ButtonTone.bright ||
    ButtonTone.ghost ||
    ButtonTone.danger => null,
  };
}

/// Botão com texto e ícone opcional.
final class AppButton extends StatelessWidget {
  const AppButton({
    required this.text,
    required this.onPressed,
    this.tone = ButtonTone.dark,
    this.icon,
    this.iconColor,
    this.height = 52,
    this.fontSize = 15,
    this.radius = 16,
    this.padding = 12,
    this.label,
    super.key,
  });

  final String text;
  final VoidCallback? onPressed;
  final ButtonTone tone;
  final AppIcon? icon;
  final Color? iconColor;
  final double height;
  final double fontSize;
  final double radius;
  final double padding;
  final String? label;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onPressed == null ? 0.45 : 1,
    child: Pressable(
      onPressed: onPressed,
      label: label ?? text,
      radius: radius,
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        padding: EdgeInsets.symmetric(horizontal: padding),
        decoration: BoxDecoration(
          color: tone.background,
          border: tone.border,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon case final icon?) ...[
              AppIconView(
                icon,
                size: fontSize + 3,
                weight: 2.4,
                color: iconColor ?? tone.foreground,
              ),
              const SizedBox(width: 7),
            ],
            Flexible(
              child: Text(
                text,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: appText(
                  fontSize,
                  weight: FontWeight.w800,
                  color: tone.foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Botão só com ícone. A área de toque tem pelo menos 40 px.
final class AppIconButton extends StatelessWidget {
  const AppIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.size = 40,
    this.iconSize = 20,
    this.color = AppColors.textFaint,
    this.background,
    this.weight = 1.9,
    super.key,
  });

  final AppIcon icon;
  final String label;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final Color color;
  final Color? background;
  final double weight;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    label: label,
    radius: size / 2,
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: AppIconView(icon, size: iconSize, color: color, weight: weight),
    ),
  );
}

/// Botões − e +.
final class StepButton extends StatelessWidget {
  const StepButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.height = 48,
    this.width,
    super.key,
  });

  final AppIcon icon;
  final String label;
  final VoidCallback? onPressed;
  final double height;
  final double? width;

  @override
  Widget build(BuildContext context) => Pressable(
    onPressed: onPressed,
    label: label,
    child: Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border, width: 2),
        borderRadius: BorderRadius.circular(14),
      ),
      child: AppIconView(icon, size: 20, weight: 2.6),
    ),
  );
}
