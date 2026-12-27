import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../../core/format.dart';
import '../../design_system/art/dash_path.dart';
import '../../design_system/tokens.dart';
import '../../domain/map_layout.dart';
import '../../domain/map_metric.dart';
import '../../domain/profile.dart';
import '../../domain/soil_class.dart';
import '../../domain/survey.dart';
import 'map_selection.dart';

/// Com a acessibilidade ligada, o Flutter na web só entrega o toque 200 ms
/// depois do início. O desconto mantém o toque longo em meio segundo.
const _longPressDuration = kIsWeb
    ? Duration(milliseconds: 300)
    : kLongPressTimeout;

/// Cor do pino de um ponto que não alcançou a profundidade escolhida.
const _noDataColor = Color(0xFFD5DCCB);

/// Mapa estilizado do talhão, com os pontos na posição do GPS.
final class FieldMap extends StatelessWidget {
  const FieldMap({
    required this.survey,
    required this.metric,
    required this.showMean,
    required this.selection,
    required this.onSelect,
    required this.onToggleCompared,
    required this.height,
    super.key,
  });

  final Survey survey;
  final MapMetric metric;
  final bool showMean;
  final MapSelection selection;
  final ValueChanged<MapTarget> onSelect;
  final ValueChanged<MapTarget> onToggleCompared;
  final double height;

  @override
  Widget build(BuildContext context) {
    final located = [
      for (final point in survey.points)
        if (point.location != null) point,
    ];
    final unlocated = [
      for (final point in survey.points)
        if (point.location == null) point,
    ];
    final mean = hasMean(survey, showMean: showMean)
        ? MeanProfile([for (final point in survey.points) point.profile])
        : null;
    Widget pinOf(SamplePoint point) => _pin(
      PointTarget(point.id),
      'P${point.number}',
      point.profile,
      'Ponto ${pointLabel(point.number)}',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Semantics(
          container: true,
          explicitChildNodes: true,
          label:
              'Mapa do talhão com os pontos coletados, coloridos pela '
              'classe de resistência',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: height,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final layout = layoutMap(
                    [for (final point in located) point.location!],
                    width: constraints.maxWidth,
                    height: height,
                  );
                  return CustomPaint(
                    painter: _GroundPainter(
                      located.isEmpty ? null : scaleBar(layout.metersPerPixel),
                    ),
                    child: Stack(
                      children: [
                        if (located.isEmpty)
                          Center(
                            child: Text(
                              'Nenhum ponto com GPS nesta coleta',
                              style: appText(
                                13,
                                weight: FontWeight.w700,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        if ((mean, layout.centroid) case (
                          final mean?,
                          final centroid?,
                        ))
                          _placed(centroid, _meanPin(mean)),
                        for (final (index, point) in located.indexed)
                          _placed(layout.positions[index], pinOf(point)),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        if (unlocated.isNotEmpty)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  'Sem GPS',
                  style: appText(
                    12,
                    weight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              for (final point in unlocated) pinOf(point),
              if (located.isEmpty)
                if (mean case final mean?) _meanPin(mean),
            ],
          ),
      ],
    );
  }

  Widget _meanPin(MeanProfile mean) =>
      _pin(const MeanTarget(), 'M', mean, 'Média do talhão');

  Widget _placed(MapPosition position, Widget pin) => Positioned(
    left: position.x - _MapPin.extent / 2,
    top: position.y - _MapPin.extent / 2,
    child: pin,
  );

  Widget _pin(
    MapTarget target,
    String text,
    Profile profile,
    String description,
  ) {
    final value = metricValue(metric, profile);
    final soilClass = value == null ? null : classify(value);
    final targets = targetsOf(selection);
    final index = targets.indexOf(target);
    return _MapPin(
      text: text,
      square: target is MeanTarget,
      color: soilClass?.color ?? _noDataColor,
      textColor: soilClass?.onColor ?? AppColors.textMuted,
      selected: index >= 0,
      ring: switch (selection) {
        SingleSelection() => null,
        ComparedSelection() => index < 0 ? null : comparisonPalette[index],
      },
      label:
          '$description, ${value == null ? 'sem leitura nessa profundidade' : megapascals(value)}',
      onPressed: () => onSelect(target),
      onToggleCompared: () => onToggleCompared(target),
    );
  }
}

final class _MapPin extends StatelessWidget {
  const _MapPin({
    required this.text,
    required this.square,
    required this.color,
    required this.textColor,
    required this.selected,
    required this.ring,
    required this.label,
    required this.onPressed,
    required this.onToggleCompared,
  });

  static const extent = 40.0;

  final String text;
  final bool square;
  final Color color;
  final Color textColor;
  final bool selected;

  /// Cor do ponto na comparação.
  final Color? ring;
  final String label;
  final VoidCallback onPressed;
  final VoidCallback onToggleCompared;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    container: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    onTap: onPressed,
    onLongPress: onToggleCompared,
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      child: RawGestureDetector(
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        gestures: {
          TapGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                TapGestureRecognizer.new,
                (recognizer) => recognizer
                  ..onTap = onPressed
                  ..onSecondaryTap = onToggleCompared,
              ),
          LongPressGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
                () => LongPressGestureRecognizer(duration: _longPressDuration),
                (recognizer) => recognizer.onLongPress = onToggleCompared,
              ),
        },
        child: CustomPaint(
          size: const Size.square(extent),
          painter: _PinPainter(this),
        ),
      ),
    ),
  );
}

final class _PinPainter extends CustomPainter {
  const _PinPainter(this.pin);

  final _MapPin pin;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    void shape(double extent, double radius, Paint paint) => canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: extent, height: extent),
        Radius.circular(pin.square ? radius : extent / 2),
      ),
      paint,
    );
    if (pin.selected) {
      shape(34, 8, Paint()..color = const Color(0xE6FFFFFF));
    }
    if (pin.ring case final ring?) {
      shape(
        31,
        6,
        Paint()
          ..color = ring
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    final extent = pin.square ? 21.0 : 22.0;
    shape(extent, 4, Paint()..color = pin.color);
    shape(
      extent,
      4,
      Paint()
        ..color = AppColors.mata
        ..style = PaintingStyle.stroke
        ..strokeWidth = pin.selected && pin.ring == null ? 2.5 : 1,
    );
    final label = TextPainter(
      text: TextSpan(
        text: pin.text,
        style: appText(
          pin.text.length > 3 ? 7.5 : 9,
          weight: FontWeight.w800,
          color: pin.textColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label
      ..paint(canvas, center - Offset(label.width / 2, label.height / 2))
      ..dispose();
  }

  @override
  bool shouldRepaint(_PinPainter old) =>
      old.pin.text != pin.text ||
      old.pin.color != pin.color ||
      old.pin.selected != pin.selected ||
      old.pin.ring != pin.ring;
}

/// Terreno ilustrativo. O contorno não representa a divisa real do talhão: só
/// a posição dos pontos e a barra de escala vêm do GPS.
final class _GroundPainter extends CustomPainter {
  const _GroundPainter(this.scale);

  final ({double meters, double pixels})? scale;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFDCE8CF),
    );
    double x(double value) => value / 350 * size.width;
    double y(double value) => value / 190 * size.height;
    void contour(Path path, double width) => canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFC9DBB6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = width,
    );
    contour(
      Path()
        ..moveTo(0, y(17))
        ..cubicTo(x(80), y(7), x(160), y(37), x(350), y(7)),
      18,
    );
    contour(
      Path()
        ..moveTo(0, y(127))
        ..cubicTo(x(90), y(117), x(200), y(152), x(350), y(127)),
      14,
    );
    final field = Path()
      ..addPolygon([
        Offset(x(12), y(8)),
        Offset(x(332), y(6)),
        Offset(x(340), y(182)),
        Offset(x(9), y(184)),
      ], true);
    canvas
      ..drawPath(field, Paint()..color = const Color(0x99CFE0BC))
      ..drawPath(
        dashPath(field, const [6, 4]),
        Paint()
          ..color = AppColors.folha
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    if (scale case final scale?) _paintScale(canvas, size, scale);
  }

  void _paintScale(
    Canvas canvas,
    Size size,
    ({double meters, double pixels}) scale,
  ) {
    // Dentro do contorno do talhão, em qualquer proporção do mapa.
    final end = Offset(size.width * 0.96 - 12, size.height * 0.957 - 12);
    final start = end - Offset(scale.pixels, 0);
    final paint = Paint()
      ..color = AppColors.textMuted
      ..strokeWidth = 1.5;
    final label = TextPainter(
      text: TextSpan(
        text: '${compact(scale.meters)} m',
        style: appText(9, weight: FontWeight.w700, color: AppColors.textMuted),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas
      ..drawLine(start, end, paint)
      ..drawLine(start - const Offset(0, 3), start + const Offset(0, 3), paint)
      ..drawLine(end - const Offset(0, 3), end + const Offset(0, 3), paint);
    label
      ..paint(
        canvas,
        Offset(
          (start.dx + end.dx - label.width) / 2,
          start.dy - label.height - 1,
        ),
      )
      ..dispose();
  }

  @override
  bool shouldRepaint(_GroundPainter old) => old.scale != scale;
}
