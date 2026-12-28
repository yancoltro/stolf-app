import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import 'art/icons.dart';
import 'drag_correction.dart';
import 'tokens.dart';

/// Sentido em que um item é deslizado.
enum SwipeDirection { left, right }

/// Faixa em que ficam o ícone e o texto da ação.
const _actionWidth = 92.0;

/// Quanto o item precisa andar para a ação valer ao soltar: o bastante para
/// mostrar o ícone por inteiro.
double swipeThreshold(double width) => math.min(_actionWidth, width * 0.3);

/// Abaixo desta altura, o ícone e o texto da ação ficam lado a lado.
const _lowItem = 64.0;

const _flingVelocity = 700.0;
const _minimumFling = 32.0;

/// Ação que vale ao soltar o item, ou `null` se ele deve só voltar ao lugar.
/// Um empurrão rápido vale antes do limite, e um empurrão de volta desiste.
SwipeDirection? swipeOnRelease({
  required double offset,
  required double velocity,
  required double width,
}) {
  if (offset == 0) return null;
  final speed = velocity * offset.sign;
  final accepted =
      speed > -_flingVelocity &&
      (offset.abs() >= swipeThreshold(width) ||
          speed >= _flingVelocity && offset.abs() >= _minimumFling);
  return switch ((accepted, offset > 0)) {
    (false, _) => null,
    (true, true) => SwipeDirection.right,
    (true, false) => SwipeDirection.left,
  };
}

/// Ação escondida debaixo de um item.
final class SwipeAction {
  const SwipeAction({
    required this.text,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTriggered,
  });

  final String text;

  /// Nome para leitores de tela, que não deslizam: para eles, a ação é um
  /// botão logo depois do item.
  final String label;
  final AppIcon icon;
  final Color color;
  final VoidCallback onTriggered;
}

/// Item que desliza para os lados e mostra uma ação por baixo.
final class SwipeActions extends StatefulWidget {
  const SwipeActions({
    required this.onLeft,
    required this.onRight,
    required this.radius,
    required this.child,
    super.key,
  });

  final SwipeAction onLeft;
  final SwipeAction onRight;
  final double radius;
  final Widget child;

  @override
  State<SwipeActions> createState() => _SwipeActionsState();
}

final class _SwipeActionsState extends State<SwipeActions>
    with SingleTickerProviderStateMixin {
  /// Deslocamento do item em pixels: negativo para a esquerda.
  late final AnimationController _offset = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  /// Último movimento do dedo, com o sinal do sentido.
  double _lastMove = 0;
  double _downAt = 0;

  double get _width => context.size?.width ?? 0;

  void _start(DragStartDetails details) {
    _offset.stop();
    _drag(skippedMove(downAt: _downAt, startedAt: details.globalPosition.dx));
  }

  void _drag(double delta) {
    if (delta != 0) _lastMove = delta;
    _offset.value = (_offset.value + delta).clamp(-_width, _width);
  }

  SwipeAction _actionOf(SwipeDirection direction) => switch (direction) {
    SwipeDirection.left => widget.onLeft,
    SwipeDirection.right => widget.onRight,
  };

  void _return() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _offset.value = 0;
      return;
    }
    _offset.animateTo(
      0,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  void _release(double velocity) {
    final direction = swipeOnRelease(
      offset: _offset.value,
      velocity: trustedVelocity(estimated: velocity, lastMove: _lastMove),
      width: _width,
    );
    _return();
    if (direction != null) _actionOf(direction).onTriggered();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    child: GestureDetector(
      excludeFromSemantics: true,
      onHorizontalDragDown: (details) => _downAt = details.globalPosition.dx,
      onHorizontalDragStart: _start,
      onHorizontalDragUpdate: (details) => _drag(details.delta.dx),
      onHorizontalDragEnd: (details) => _release(details.primaryVelocity ?? 0),
      onHorizontalDragCancel: _return,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: Stack(
          children: [
            for (final action in [widget.onRight, widget.onLeft])
              Positioned.fill(
                child: Semantics(
                  container: true,
                  button: true,
                  label: action.label,
                  sortKey: const OrdinalSortKey(1),
                  onTap: action.onTriggered,
                ),
              ),
            Positioned.fill(
              child: ExcludeSemantics(
                child: LayoutBuilder(
                  builder: (context, constraints) => AnimatedBuilder(
                    animation: _offset,
                    builder: (context, _) => switch (_offset.value) {
                      0 => const SizedBox.shrink(),
                      final offset => _Underlay(
                        action: offset > 0 ? widget.onRight : widget.onLeft,
                        alignment: offset > 0
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        // Passa por baixo dos cantos arredondados do item.
                        width: math.min(
                          offset.abs() + widget.radius,
                          constraints.maxWidth,
                        ),
                        armed:
                            offset.abs() >=
                            swipeThreshold(constraints.maxWidth),
                        low: constraints.maxHeight < _lowItem,
                      ),
                    },
                  ),
                ),
              ),
            ),
            Semantics(
              sortKey: const OrdinalSortKey(0),
              child: AnimatedBuilder(
                animation: _offset,
                builder: (context, child) => Transform.translate(
                  offset: Offset(_offset.value, 0),
                  child: child,
                ),
                child: widget.child,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Fundo colorido que aparece debaixo do item.
final class _Underlay extends StatelessWidget {
  const _Underlay({
    required this.action,
    required this.alignment,
    required this.width,
    required this.armed,
    required this.low,
  });

  final SwipeAction action;
  final Alignment alignment;
  final double width;

  /// Soltar agora executa a ação.
  final bool armed;

  /// Item baixo demais para o texto caber debaixo do ícone.
  final bool low;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: alignment,
    children: [
      SizedBox(
        width: width,
        height: double.infinity,
        child: ColoredBox(color: action.color),
      ),
      SizedBox(
        width: _actionWidth,
        child: AnimatedScale(
          scale: armed ? (low ? 1.1 : 1.18) : 1,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 120),
          child: Flex(
            direction: low ? Axis.horizontal : Axis.vertical,
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 4,
            children: [
              AppIconView(
                action.icon,
                size: low ? 18 : 24,
                color: AppColors.surface,
                weight: 2.2,
              ),
              Text(
                action.text,
                style: appText(
                  12,
                  weight: FontWeight.w800,
                  color: AppColors.surface,
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
