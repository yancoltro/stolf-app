import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'decimal_keyboard.dart';
import 'tokens.dart';

/// Campo de texto com rótulo.
final class AppTextField extends StatelessWidget {
  const AppTextField({
    required this.controller,
    required this.label,
    this.placeholder = '',
    this.height = 48,
    this.numeric = false,
    this.showLabel = true,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String placeholder;
  final double height;
  final bool numeric;
  final bool showLabel;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 4,
    children: [
      if (showLabel)
        ExcludeSemantics(
          child: Text(
            label,
            style: appText(
              12,
              weight: FontWeight.w700,
              color: AppColors.textMuted,
            ),
          ),
        ),
      Semantics(
        label: label,
        identifier: numeric ? decimalFieldIdentifier : null,
        child: SizedBox(
          height: height,
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            keyboardType: numeric
                ? const TextInputType.numberWithOptions(decimal: true)
                : TextInputType.text,
            inputFormatters: numeric ? decimalInput : null,
            textCapitalization: numeric
                ? TextCapitalization.none
                : TextCapitalization.sentences,
            style: appText(16, weight: FontWeight.w700),
            cursorColor: AppColors.folha,
            decoration: InputDecoration(
              hintText: placeholder,
              hintStyle: appText(
                15,
                weight: FontWeight.w600,
                color: AppColors.textFaint,
              ),
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              enabledBorder: _border(
                errorText == null ? AppColors.border : AppColors.terra,
                1.5,
              ),
              focusedBorder: _border(AppColors.broto, 2),
            ),
          ),
        ),
      ),
      if (errorText case final error?)
        Semantics(
          liveRegion: true,
          child: Text(
            error,
            style: appText(12, weight: FontWeight.w700, color: AppColors.terra),
          ),
        ),
    ],
  );

  static OutlineInputBorder _border(Color color, double width) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );
}

/// Aceita só dígitos e um separador decimal, vírgula ou ponto.
final decimalInput = <TextInputFormatter>[
  TextInputFormatter.withFunction(
    (before, after) => RegExp(r'^\d{0,4}([.,]\d{0,2})?$').hasMatch(after.text)
        ? after
        : before,
  ),
];

/// Campo numérico curto. Mostra [value] quando não está sendo editado e avisa
/// a cada número válido digitado.
final class InlineNumberField extends StatefulWidget {
  const InlineNumberField({
    required this.value,
    required this.label,
    required this.onChanged,
    this.placeholder = '',
    this.style,
    this.textAlign = TextAlign.right,
    super.key,
  });

  /// Texto do valor atual, ou vazio.
  final String value;
  final String label;
  final String placeholder;
  final ValueChanged<String> onChanged;
  final TextStyle? style;
  final TextAlign textAlign;

  @override
  State<InlineNumberField> createState() => _InlineNumberFieldState();
}

final class _InlineNumberFieldState extends State<InlineNumberField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );
  late final FocusNode _focus = FocusNode()..addListener(_onFocus);

  @override
  void didUpdateWidget(InlineNumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focus.hasFocus && _controller.text != widget.value) {
      _controller.text = widget.value;
    }
  }

  /// Ao entrar seleciona tudo, para digitar por cima. Ao sair volta a mostrar
  /// o valor em uso, mesmo que o texto digitado não fosse um número.
  void _onFocus() {
    if (_focus.hasFocus) {
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    } else {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.label,
    identifier: decimalFieldIdentifier,
    child: TextField(
      controller: _controller,
      focusNode: _focus,
      onChanged: widget.onChanged,
      onSubmitted: (_) => _focus.unfocus(),
      onTapOutside: (_) => _focus.unfocus(),
      textAlign: widget.textAlign,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: decimalInput,
      cursorColor: AppColors.folha,
      style: widget.style ?? appText(14, weight: FontWeight.w800),
      decoration: InputDecoration.collapsed(
        hintText: widget.placeholder,
        hintStyle: appText(
          13,
          weight: FontWeight.w700,
          color: AppColors.textFaint,
        ),
      ),
    ),
  );
}

/// Caixa "Outro" ao lado das opções prontas de uma configuração.
final class CustomValueBox extends StatelessWidget {
  const CustomValueBox({
    required this.value,
    required this.unit,
    required this.label,
    required this.active,
    required this.onChanged,
    this.activeColor = AppColors.folha,
    super.key,
  });

  final String value;
  final String unit;
  final String label;
  final bool active;
  final Color activeColor;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: 38,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: active ? activeColor : AppColors.border,
        width: active ? 2 : 1.5,
      ),
    ),
    child: Row(
      spacing: 4,
      children: [
        ExcludeSemantics(
          child: Text(
            'Outro',
            style: appText(
              12,
              weight: FontWeight.w700,
              color: AppColors.textMuted,
            ),
          ),
        ),
        Expanded(
          child: InlineNumberField(
            value: value,
            placeholder: unit,
            label: label,
            onChanged: onChanged,
          ),
        ),
      ],
    ),
  );
}
