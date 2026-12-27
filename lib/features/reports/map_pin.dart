import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../../core/format.dart';
import '../../design_system/tokens.dart';
import '../../domain/map_layout.dart';
import '../../domain/map_metric.dart';
import '../../domain/profile.dart';
import '../../domain/soil_class.dart';
import '../../domain/survey.dart';
import '../../state/settings.dart';
import 'map_selection.dart';

/// Com a acessibilidade ligada, o Flutter na web só entrega o toque 200 ms
/// depois do início. O desconto mantém o toque longo em meio segundo.
const _longPressDuration = kIsWeb
    ? Duration(milliseconds: 300)
    : kLongPressTimeout;

/// Cor do pino de um ponto que não alcançou a profundidade escolhida.
const _noDataColor = Color(0xFFD5DCCB);

/// O que um pino mostra.
final class PinData {
  const PinData({
    required this.target,
    required this.text,
    required this.name,
    required this.megapascalsValue,
    required this.location,
    required this.selected,
    required this.ring,
  });

  final MapTarget target;

  /// Texto curto, dentro do pino.
  final String text;
  final String name;

  /// Valor que dá a cor. `null` quando o ponto não chegou à profundidade.
  final double? megapascalsValue;
  final GeoPoint? location;
  final bool selected;

  /// Cor do ponto na comparação.
  final Color? ring;

  Color get color => switch (megapascalsValue) {
    final value? => classify(value).color,
    null => _noDataColor,
  };

  Color get textColor => switch (megapascalsValue) {
    final value? => classify(value).onColor,
    null => AppColors.textMuted,
  };

  bool get square => switch (target) {
    PointTarget() => false,
    MeanTarget() => true,
  };

  /// Valor por extenso, como o leitor de tela fala.
  String get reading => switch (megapascalsValue) {
    final value? => megapascals(value),
    null => 'sem leitura nessa profundidade',
  };
}

/// Pinos da coleta, com o ponto médio primeiro para ficar embaixo dos outros.
List<PinData> pinsOf(
  Survey survey, {
  required MapSettings settings,
  required MapSelection selection,
}) {
  final targets = targetsOf(selection);
  PinData pin(
    MapTarget target, {
    required String text,
    required String name,
    required Profile profile,
    required GeoPoint? location,
  }) {
    final index = targets.indexOf(target);
    return PinData(
      target: target,
      text: text,
      name: name,
      megapascalsValue: metricValue(settings.metric, profile),
      location: location,
      selected: index >= 0,
      ring: switch (selection) {
        SingleSelection() => null,
        ComparedSelection() => index < 0 ? null : comparisonPalette[index],
      },
    );
  }

  return [
    if (hasMean(survey, showMean: settings.showMean))
      pin(
        const MeanTarget(),
        text: 'M',
        name: 'Média do talhão',
        profile: MeanProfile([
          for (final point in survey.points) point.profile,
        ]),
        location: centroidOf([
          for (final point in survey.points) ?point.location,
        ]),
      ),
    for (final point in survey.points)
      pin(
        PointTarget(point.id),
        text: 'P${point.number}',
        name: 'Ponto ${pointLabel(point.number)}',
        profile: point.profile,
        location: point.location,
      ),
  ];
}

/// Pino tocável: toque escolhe, toque longo ou botão direito compara.
final class MapPin extends StatelessWidget {
  const MapPin(
    this.pin, {
    required this.onPressed,
    required this.onToggleCompared,
    super.key,
  });

  static const extent = 40.0;

  final PinData pin;
  final VoidCallback onPressed;
  final VoidCallback onToggleCompared;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    container: true,
    selected: pin.selected,
    label: '${pin.name}, ${pin.reading}',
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
          painter: _PinPainter(pin),
        ),
      ),
    ),
  );
}

final class _PinPainter extends CustomPainter {
  const _PinPainter(this.pin);

  final PinData pin;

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
    // O contorno branco separa o pino de qualquer fundo, claro ou escuro.
    final halo = pin.selected ? 34.0 : 26.0;
    shape(halo, pin.selected ? 8 : 6, Paint()..color = const Color(0xE6FFFFFF));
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
