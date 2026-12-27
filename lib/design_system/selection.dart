import 'package:flutter/widgets.dart';

import 'pressable.dart';
import 'tokens.dart';

/// Opção de um controle de escolha.
typedef Choice<T> = ({T value, String label});

/// Controle segmentado: uma escolha entre poucas opções curtas.
final class Segmented<T> extends StatelessWidget {
  const Segmented({
    required this.choices,
    required this.selected,
    required this.onChanged,
    this.height = 36,
    super.key,
  });

  final List<Choice<T>> choices;
  final T selected;
  final ValueChanged<T> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.track,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      spacing: 4,
      children: [
        for (final choice in choices)
          Expanded(
            child: Pressable(
              role: PressRole.radio,
              selected: choice.value == selected,
              label: choice.label,
              radius: 10,
              onPressed: () => onChanged(choice.value),
              child: Container(
                height: height,
                alignment: Alignment.center,
                decoration: choice.value == selected ? raisedDecoration : null,
                child: Text(
                  choice.label,
                  maxLines: 1,
                  style: appText(12.5, weight: FontWeight.w800),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Opção escolhida de um controle segmentado.
const raisedDecoration = BoxDecoration(
  color: AppColors.surface,
  borderRadius: BorderRadius.all(Radius.circular(10)),
  boxShadow: [
    BoxShadow(color: Color(0x2E1E3A2A), offset: Offset(0, 1), blurRadius: 3),
  ],
);

/// Botão de escolha em forma de pílula.
final class ChoicePill extends StatelessWidget {
  const ChoicePill({
    required this.label,
    required this.selected,
    required this.onPressed,
    this.activeColor = AppColors.mata,
    this.height = 38,
    this.fontSize = 13,
    this.radius = 12,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;
  final Color activeColor;
  final double height;
  final double fontSize;
  final double radius;

  @override
  Widget build(BuildContext context) => Pressable(
    role: PressRole.radio,
    selected: selected,
    label: label,
    radius: radius,
    onPressed: onPressed,
    child: Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: selected ? activeColor : AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: selected ? activeColor : AppColors.border,
          width: 1.5,
        ),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          label,
          maxLines: 1,
          style: appText(
            fontSize,
            weight: FontWeight.w800,
            color: selected ? AppColors.surface : AppColors.mata,
          ),
        ),
      ),
    ),
  );
}

/// Grupo de linhas com contorno e divisórias.
final class RowGroup extends StatelessWidget {
  const RowGroup({required this.children, this.filled = false, super.key});

  final List<Widget> children;

  /// Fundo branco sem contorno, para uso sobre a cor da tela.
  final bool filled;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: filled ? null : Border.all(color: AppColors.hairline, width: 1.5),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) Container(height: 1, color: AppColors.hairline),
          child,
        ],
      ],
    ),
  );
}

/// Linha com chave liga/desliga.
final class ToggleRow extends StatelessWidget {
  const ToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.height = 46,
    super.key,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) => Pressable(
    role: PressRole.toggle,
    selected: value,
    label: label,
    radius: 8,
    onPressed: () => onChanged(!value),
    child: Container(
      constraints: BoxConstraints(minHeight: height),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: appText(14, weight: FontWeight.w700)),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: 44,
            height: 26,
            padding: const EdgeInsets.all(3),
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            decoration: BoxDecoration(
              color: value ? AppColors.folha : AppColors.trackOff,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: SizedBox.square(dimension: 20),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Bolinha de opção única.
final class RadioDot extends StatelessWidget {
  const RadioDot({required this.selected, this.size = 20, super.key});

  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size * 0.14),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: selected ? AppColors.folha : AppColors.trackOff,
        width: 2,
      ),
    ),
    child: selected
        ? const DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.folha,
              shape: BoxShape.circle,
            ),
          )
        : null,
  );
}

/// Linha de opção única com título e explicação.
final class RadioRow extends StatelessWidget {
  const RadioRow({
    required this.title,
    required this.selected,
    required this.onPressed,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    role: PressRole.radio,
    selected: selected,
    label: [title, ?subtitle].join('. '),
    radius: 8,
    onPressed: onPressed,
    child: Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        spacing: 10,
        children: [
          RadioDot(selected: selected),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: appText(14, weight: FontWeight.w700)),
                if (subtitle case final subtitle?)
                  Text(
                    subtitle,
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

/// Cartão de opção única, com espaço para conteúdo à direita.
final class RadioCard extends StatelessWidget {
  const RadioCard({
    required this.selected,
    required this.onPressed,
    required this.label,
    required this.child,
    this.trailing,
    this.minHeight = 60,
    this.radius = 16,
    super.key,
  });

  final bool selected;
  final VoidCallback? onPressed;
  final String label;
  final Widget child;
  final Widget? trailing;
  final double minHeight;
  final double radius;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onPressed == null ? 0.55 : 1,
    child: Pressable(
      role: PressRole.radio,
      selected: selected,
      label: label,
      radius: radius,
      onPressed: onPressed,
      child: Container(
        constraints: BoxConstraints(minHeight: minHeight),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: selected ? AppColors.folha : AppColors.borderSoft,
            width: selected ? 2 : 1.5,
          ),
        ),
        child: Row(
          spacing: 12,
          children: [
            RadioDot(selected: selected, size: 22),
            Expanded(child: child),
            ?trailing,
          ],
        ),
      ),
    ),
  );
}
