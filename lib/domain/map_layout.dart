import 'dart:math' as math;

import 'survey.dart';

/// Posição no desenho do mapa, em pixels lógicos.
typedef MapPosition = ({double x, double y});

/// Resultado da projeção das coordenadas no desenho.
final class MapLayout {
  const MapLayout({
    required this.positions,
    required this.centroid,
    required this.metersPerPixel,
  });

  /// Uma posição por coordenada recebida, na mesma ordem.
  final List<MapPosition> positions;

  /// Centro dos pontos: onde fica o ponto médio (M).
  final MapPosition? centroid;
  final double metersPerPixel;
}

const _metersPerDegree = 111320.0;

/// Menor trecho representado. Sem isso, a imprecisão do GPS entre dois pontos
/// vizinhos ocuparia o mapa inteiro.
const _minimumSpanM = 30.0;

/// Projeta as coordenadas no retângulo, com o norte para cima e a mesma escala
/// nos dois eixos. [minimumGap] evita que pinos vizinhos fiquem sobrepostos.
MapLayout layoutMap(
  List<GeoPoint> locations, {
  required double width,
  required double height,
  double padding = 36,
  double minimumGap = 27,
}) {
  if (locations.isEmpty) {
    return const MapLayout(positions: [], centroid: null, metersPerPixel: 1);
  }
  final lat0 = _mean(locations.map((l) => l.latitude));
  final lon0 = _mean(locations.map((l) => l.longitude));
  final eastScale = _metersPerDegree * math.cos(lat0 * math.pi / 180);
  final meters = [
    for (final l in locations)
      (
        x: (l.longitude - lon0) * eastScale,
        y: (lat0 - l.latitude) * _metersPerDegree,
      ),
  ];
  final minX = meters.map((m) => m.x).reduce(math.min);
  final maxX = meters.map((m) => m.x).reduce(math.max);
  final minY = meters.map((m) => m.y).reduce(math.min);
  final maxY = meters.map((m) => m.y).reduce(math.max);
  final metersPerPixel = math.max(
    math.max(maxX - minX, _minimumSpanM) / (width - 2 * padding),
    math.max(maxY - minY, _minimumSpanM) / (height - 2 * padding),
  );
  final placed = [
    for (final m in meters)
      (
        x: width / 2 + (m.x - (minX + maxX) / 2) / metersPerPixel,
        y: height / 2 + (m.y - (minY + maxY) / 2) / metersPerPixel,
      ),
  ];
  final centroid = (
    x: _mean(placed.map((p) => p.x)),
    y: _mean(placed.map((p) => p.y)),
  );
  // O ponto médio entra no espalhamento para não cobrir um ponto coletado.
  final spread = spreadApart(
    [...placed, centroid],
    minimumGap: minimumGap,
    width: width,
    height: height,
  );
  return MapLayout(
    positions: spread.sublist(0, placed.length),
    centroid: spread.last,
    metersPerPixel: metersPerPixel,
  );
}

/// Afasta posições próximas demais, aos poucos, sem sair do retângulo.
List<MapPosition> spreadApart(
  List<MapPosition> positions, {
  required double minimumGap,
  required double width,
  required double height,
  double edge = 16,
  int rounds = 60,
}) {
  var current = positions;
  for (var round = 0; round < rounds; round++) {
    final next = [
      for (var i = 0; i < current.length; i++)
        _pushed(i, current, minimumGap, width, height, edge),
    ];
    final moved = Iterable<int>.generate(next.length).any(
      (i) =>
          (next[i].x - current[i].x).abs() + (next[i].y - current[i].y).abs() >
          0.05,
    );
    current = next;
    if (!moved) break;
  }
  return current;
}

MapPosition _pushed(
  int index,
  List<MapPosition> all,
  double gap,
  double width,
  double height,
  double edge,
) {
  final self = all[index];
  var dx = 0.0;
  var dy = 0.0;
  for (var j = 0; j < all.length; j++) {
    if (j == index) continue;
    var ox = self.x - all[j].x;
    var oy = self.y - all[j].y;
    var distance = math.sqrt(ox * ox + oy * oy);
    if (distance >= gap) continue;
    if (distance < 0.01) {
      // Mesma coordenada: cada ponto sai para um lado, sempre igual.
      final angle = (index * 2.399963) % (2 * math.pi);
      ox = math.cos(angle);
      oy = math.sin(angle);
      distance = 0.01;
    } else {
      ox /= distance;
      oy /= distance;
    }
    final push = (gap - distance) / 2;
    dx += ox * push;
    dy += oy * push;
  }
  return (
    x: (self.x + dx).clamp(edge, math.max(edge, width - edge)),
    y: (self.y + dy).clamp(edge, math.max(edge, height - edge)),
  );
}

/// Barra de escala: a maior medida "redonda" que cabe em [maxPixels].
({double meters, double pixels}) scaleBar(
  double metersPerPixel, {
  double maxPixels = 70,
}) {
  final available = metersPerPixel * maxPixels;
  final magnitude = math.pow(10, (math.log(available) / math.ln10).floor());
  final meters = [5, 2, 1]
      .map((step) => step * magnitude.toDouble())
      .firstWhere((candidate) => candidate <= available);
  return (meters: meters, pixels: meters / metersPerPixel);
}

double _mean(Iterable<double> values) =>
    values.reduce((a, b) => a + b) / values.length;
