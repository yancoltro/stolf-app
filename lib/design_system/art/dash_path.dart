import 'dart:math' as math;
import 'dart:ui';

/// Quebra um caminho em traços: `[traço, espaço]`.
Path dashPath(Path source, List<double> dash) {
  final result = Path();
  for (final metric in source.computeMetrics()) {
    var distance = 0.0;
    var index = 0;
    while (distance < metric.length) {
      final length = dash[index % dash.length];
      if (index.isEven) {
        result.addPath(
          metric.extractPath(
            distance,
            math.min(distance + length, metric.length),
          ),
          Offset.zero,
        );
      }
      distance += length;
      index++;
    }
  }
  return result;
}
