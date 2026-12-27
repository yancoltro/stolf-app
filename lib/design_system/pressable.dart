import 'package:material_ui/material_ui.dart' show Material;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// Papel de um controle para leitores de tela.
enum PressRole { button, radio, toggle, tab, link }

/// Área tocável. É a base de todos os botões do app: cuida de toque, mouse,
/// teclado, foco e leitor de tela em um só lugar.
final class Pressable extends StatefulWidget {
  const Pressable({
    required this.child,
    required this.onPressed,
    this.label,
    this.role = PressRole.button,
    this.selected = false,
    this.radius = 14,
    super.key,
  });

  final Widget child;

  /// `null` deixa o controle desativado.
  final VoidCallback? onPressed;

  /// Texto para leitores de tela. Sem ele, vale o texto do conteúdo.
  final String? label;
  final PressRole role;

  /// Marcado, ligado ou aba atual, conforme o papel.
  final bool selected;
  final double radius;

  @override
  State<Pressable> createState() => _PressableState();
}

final class _PressableState extends State<Pressable> {
  bool _focused = false;
  bool _hovered = false;
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final content = FocusableActionDetector(
      enabled: _enabled,
      mouseCursor: _enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onShowFocusHighlight: (value) => setState(() => _focused = value),
      onShowHoverHighlight: (value) => setState(() => _hovered = value),
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) => widget.onPressed?.call(),
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: widget.onPressed,
        onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            border: _focused
                ? Border.all(color: AppColors.broto, width: 3)
                : null,
            color: switch ((_pressed, _hovered)) {
              (true, _) => AppColors.mata.withValues(alpha: 0.10),
              (false, true) => AppColors.mata.withValues(alpha: 0.04),
              (false, false) => null,
            },
          ),
          child: widget.child,
        ),
      ),
    );
    final label = widget.label;
    return Semantics(
      container: true,
      enabled: _enabled,
      label: label,
      excludeSemantics: label != null,
      onTap: widget.onPressed,
      button: switch (widget.role) {
        PressRole.button || PressRole.tab => true,
        PressRole.radio || PressRole.toggle || PressRole.link => null,
      },
      link: widget.role == PressRole.link ? true : null,
      inMutuallyExclusiveGroup: widget.role == PressRole.radio ? true : null,
      checked: widget.role == PressRole.radio ? widget.selected : null,
      toggled: widget.role == PressRole.toggle ? widget.selected : null,
      selected: widget.role == PressRole.tab ? widget.selected : null,
      child: content,
    );
  }
}

/// Base para telas e folhas: garante o estilo de texto fora de um `Scaffold`.
final class AppSurface extends StatelessWidget {
  const AppSurface({
    required this.child,
    this.color = AppColors.palha,
    this.borderRadius,
    super.key,
  });

  final Widget child;
  final Color color;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: borderRadius,
    clipBehavior: borderRadius == null ? Clip.none : Clip.antiAlias,
    textStyle: appText(14),
    child: child,
  );
}
