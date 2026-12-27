import 'dart:math' as math;

/// Trecho de profundidade visível no gráfico.
final class DepthWindow {
  const DepthWindow(this.fromCm, this.toCm);

  const DepthWindow.full(double extentCm) : fromCm = 0, toCm = extentCm;

  final double fromCm;
  final double toCm;

  double get spanCm => toCm - fromCm;
  double get middleCm => (fromCm + toCm) / 2;

  bool contains(double depthCm) =>
      depthCm >= fromCm - 1e-9 && depthCm <= toCm + 1e-9;

  /// Aproxima (`factor < 1`) ou afasta, mantendo [anchorCm] no lugar.
  DepthWindow zoomed(
    double factor, {
    required double anchorCm,
    required double extentCm,
    required double minimumSpanCm,
  }) {
    final span = (spanCm * factor)
        .clamp(math.min(minimumSpanCm, extentCm), extentCm)
        .toDouble();
    final from = anchorCm - (anchorCm - fromCm) / spanCm * span;
    return _within(from, span, extentCm);
  }

  DepthWindow moved(double deltaCm, {required double extentCm}) =>
      _within(fromCm + deltaCm, spanCm, extentCm);

  static DepthWindow _within(double from, double span, double extent) {
    final start = from.clamp(0.0, math.max(0.0, extent - span)).toDouble();
    return DepthWindow(start, start + span);
  }

  @override
  bool operator ==(Object other) =>
      other is DepthWindow && other.fromCm == fromCm && other.toCm == toCm;

  @override
  int get hashCode => Object.hash(fromCm, toCm);
}
