import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/format.dart';
import '../../design_system/art/dash_path.dart';
import '../../design_system/tokens.dart';
import '../../state/reducer.dart';

const _pixelsPerCm = 8.0;

/// Haste do penetrômetro com a régua. Arrastar move a régua sob a ponteira.
final class RodRuler extends StatefulWidget {
  const RodRuler({
    required this.depthCm,
    required this.lastDepthCm,
    required this.onChanged,
    required this.onNudged,
    required this.height,
    super.key,
  });

  final double depthCm;

  /// Última leitura, mostrada como linha tracejada.
  final double? lastDepthCm;
  final ValueChanged<double> onChanged;

  /// Passo do teclado ou do leitor de tela, em centímetros.
  final ValueChanged<double> onNudged;
  final double height;

  @override
  State<RodRuler> createState() => _RodRulerState();
}

final class _RodRulerState extends State<RodRuler> {
  double _startDepth = 0;
  double _startY = 0;
  bool _focused = false;

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown || LogicalKeyboardKey.arrowRight:
        widget.onNudged(rodStepCm);
      case LogicalKeyboardKey.arrowUp || LogicalKeyboardKey.arrowLeft:
        widget.onNudged(-rodStepCm);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  static String _spoken(double depthCm) =>
      '${decimal(depthCm.clamp(0, maximumDepthCm), 1)} centímetros';

  @override
  Widget build(BuildContext context) => Semantics(
    slider: true,
    container: true,
    label: 'Haste do penetrômetro: arraste para ajustar a profundidade',
    value: _spoken(widget.depthCm),
    increasedValue: _spoken(widget.depthCm + rodStepCm),
    decreasedValue: _spoken(widget.depthCm - rodStepCm),
    onIncrease: () => widget.onNudged(rodStepCm),
    onDecrease: () => widget.onNudged(-rodStepCm),
    child: Focus(
      onKeyEvent: _onKey,
      onFocusChange: (value) => setState(() => _focused = value),
      child: MouseRegion(
        cursor: SystemMouseCursors.resizeUpDown,
        child: GestureDetector(
          excludeFromSemantics: true,
          dragStartBehavior: DragStartBehavior.down,
          onVerticalDragStart: (details) {
            _startDepth = widget.depthCm;
            _startY = details.localPosition.dy;
          },
          onVerticalDragUpdate: (details) => widget.onChanged(
            snapToRodStep(
              _startDepth + (_startY - details.localPosition.dy) / _pixelsPerCm,
            ),
          ),
          child: Container(
            width: 118,
            height: widget.height,
            clipBehavior: Clip.antiAlias,
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: _focused
                  ? Border.all(color: AppColors.broto, width: 2.5)
                  : null,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF3E6),
              borderRadius: BorderRadius.circular(14),
            ),
            child: CustomPaint(
              painter: _RodPainter(widget.depthCm, widget.lastDepthCm),
            ),
          ),
        ),
      ),
    ),
  );
}

final class _RodPainter extends CustomPainter {
  const _RodPainter(this.depthCm, this.lastDepthCm);

  final double depthCm;
  final double? lastDepthCm;

  @override
  void paint(Canvas canvas, Size size) {
    final tip = size.height / 2;
    double y(double cm) => tip + (cm - depthCm) * _pixelsPerCm;
    final surface = y(0);
    canvas
      ..drawRect(
        Rect.fromLTRB(
          0,
          surface.clamp(-10, size.height),
          size.width,
          size.height,
        ),
        Paint()..color = const Color(0xFFE4D3BC),
      )
      ..drawLine(
        Offset(0, surface),
        Offset(size.width, surface),
        _stroke(AppColors.broto, 3),
      );

    final reach = (tip / _pixelsPerCm).ceil() + 1;
    for (
      var cm = (depthCm - reach).floor().clamp(0, maximumDepthCm.toInt());
      cm <= depthCm + reach;
      cm++
    ) {
      final major = cm % 5 == 0;
      // 80 cm é a profundidade máxima da recomendação original do método.
      final color = cm == 80 ? AppColors.terra : AppColors.textMuted;
      canvas.drawLine(
        Offset(62, y(cm.toDouble())),
        Offset(major ? 86 : 74, y(cm.toDouble())),
        _stroke(color, major ? 2 : 1),
      );
      if (major) {
        final label = TextPainter(
          text: TextSpan(
            text: '$cm',
            style: appText(10, weight: FontWeight.w700, color: color),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        label
          ..paint(canvas, Offset(90, y(cm.toDouble()) - label.height / 2))
          ..dispose();
      }
    }

    if (lastDepthCm case final last?) {
      canvas.drawPath(
        dashPath(
          Path()
            ..moveTo(0, y(last))
            ..lineTo(size.width, y(last)),
          const [3, 3],
        ),
        _stroke(AppColors.terra, 1),
      );
    }
    canvas
      ..drawRect(
        Rect.fromLTRB(22, -4, 30, tip - 12),
        Paint()..color = const Color(0xFF5B6B5F),
      )
      ..drawPath(
        Path()..addPolygon([
          Offset(18, tip - 12),
          Offset(34, tip - 12),
          Offset(26, tip),
        ], true),
        Paint()..color = AppColors.mata,
      )
      ..drawLine(
        Offset(0, tip),
        Offset(size.width, tip),
        _stroke(AppColors.folha, 2),
      )
      ..drawPath(
        Path()..addPolygon([
          Offset(size.width - 6, tip - 6),
          Offset(size.width, tip),
          Offset(size.width - 6, tip + 6),
        ], true),
        Paint()..color = AppColors.folha,
      );
  }

  static Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;

  @override
  bool shouldRepaint(_RodPainter old) =>
      old.depthCm != depthCm || old.lastDepthCm != lastDepthCm;
}
