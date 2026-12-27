import 'package:flutter/widgets.dart';

import '../tokens.dart';
import 'vector.dart';

const _axis = 'M106 14.6 C82 13.2 48 15.4 17 14.2 C15.8 44 17.6 80 16.6 114';
const _curve =
    'M33 30.5 C36.3 30.9 46.3 31.7 53 33 C59.7 34.3 67.1 36.1 73 38.5 '
    'C78.9 40.9 84.8 43.9 88.5 47.5 C92.2 51.1 95.2 56.0 95 60 '
    'C94.8 64.0 90.8 68.2 87 71.5 C83.2 74.8 76.8 77.2 72 80 '
    'C67.2 82.8 62.1 84.9 58.5 88 C54.9 91.1 52.5 94.8 50.5 98.5 '
    'C48.5 102.2 47.2 108.1 46.5 110';
const _smallCurve =
    'M35 33 C40.8 33.9 60.2 34.3 70 38.5 C79.8 42.7 94.5 50.9 94 58 '
    'C93.5 65.1 74.5 73.0 67 81 C59.5 89.0 52.0 101.8 49 106';

const _low = Color(0xFF8CC56B);
const _moderate = Color(0xFF5E9E3A);
const _high = Color(0xFFF0BC3C);
const _peak = Color(0xFFC8623A);

/// Pontos da curva e o andamento em que cada um aparece na abertura.
const _dots = [
  (x: 33.0, y: 30.5, color: _low, start: 0.0840),
  (x: 53.0, y: 33.0, color: _moderate, start: 0.1130),
  (x: 73.0, y: 38.5, color: _high, start: 0.1428),
  (x: 88.5, y: 47.5, color: _high, start: 0.1687),
  (x: 95.0, y: 60.0, color: _peak, start: 0.1894),
  (x: 87.0, y: 71.5, color: _high, start: 0.2100),
  (x: 72.0, y: 80.0, color: _high, start: 0.2348),
  (x: 58.5, y: 88.0, color: _high, start: 0.2574),
  (x: 50.5, y: 98.5, color: _moderate, start: 0.2765),
  (x: 46.5, y: 110.0, color: _moderate, start: 0.2940),
];

/// Duração da animação de abertura, em segundos.
const splashSeconds = 2.5;

// Os quadros do protótipo foram definidos em um ciclo de 5 segundos.
const _cycle = 5.0;

/// Logo completo. Com [seconds], mostra o instante da animação de abertura.
VectorNode logoArt({double seconds = _cycle}) {
  final t = seconds / _cycle;
  return VectorGroup([
    VectorShape(
      _axis,
      stroke: AppColors.palha,
      strokeWidth: 5.6,
      reveal: interpolate(t, const [
        Keyframe(0.02, 0, Curves.easeOut),
        Keyframe(0.09, 1),
      ]),
    ),
    VectorShape(
      _curve,
      stroke: AppColors.palha,
      strokeWidth: 5.2,
      reveal: interpolate(t, const [Keyframe(0.09, 0), Keyframe(0.30, 1)]),
    ),
    for (final dot in _dots)
      if (_dotScale(t, dot.start, isPeak: dot.color == _peak) case final scale
          when scale > 0)
        VectorGroup(
          [
            VectorShape(
              circlePath(dot.x, dot.y, 5.7),
              fill: dot.color,
              stroke: AppColors.palha,
              strokeWidth: 2.6,
            ),
          ],
          origin: Offset(dot.x, dot.y),
          scaleX: scale,
          scaleY: scale,
        ),
  ]);
}

/// O ponto do pico cresce mais que os outros ao aparecer.
double _dotScale(double t, double start, {required bool isPeak}) =>
    interpolate(t, [
      Keyframe(start, 0, Curves.easeOut),
      Keyframe(
        start + (isPeak ? 0.038 : 0.028),
        isPeak ? 1.7 : 1.3,
        Curves.easeOut,
      ),
      Keyframe(start + (isPeak ? 0.07 : 0.05), 1),
    ]);

/// Nome do app na abertura: opacidade e deslocamento vertical.
({double opacity, double dy}) splashName(double seconds) {
  final shown = interpolate(seconds / _cycle, const [
    Keyframe(0.31, 0, Curves.easeOut),
    Keyframe(0.38, 1),
  ]);
  return (opacity: shown, dy: 10 * (1 - shown));
}

/// Versão com menos pontos, para tamanhos pequenos.
VectorNode smallLogoArt() => VectorGroup([
  const VectorShape(_axis, stroke: AppColors.palha, strokeWidth: 9),
  const VectorShape(_smallCurve, stroke: AppColors.palha, strokeWidth: 8.5),
  for (final (x, y, color) in const [
    (35.0, 33.0, _low),
    (70.0, 38.5, _high),
    (94.0, 58.0, _peak),
    (67.0, 81.0, _high),
    (49.0, 106.0, _moderate),
  ])
    VectorShape(
      circlePath(x, y, 9.5),
      fill: color,
      stroke: AppColors.palha,
      strokeWidth: 4.2,
    ),
]);

/// Logo sobre o quadrado verde.
final class LogoBadge extends StatelessWidget {
  const LogoBadge({this.size = 40, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Logo StolfApp',
    image: true,
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.mata,
        borderRadius: BorderRadius.circular(size * 0.225),
      ),
      child: VectorPicture(
        width: size * 0.86,
        height: size * 0.86,
        viewBox: const Rect.fromLTWH(0, 0, 120, 120),
        root: size < 56 ? smallLogoArt() : logoArt(),
      ),
    ),
  );
}
