import 'dart:math' as math;

import 'survey.dart';

/// Posição na tela, em pixels lógicos.
typedef MapPosition = ({double x, double y});

/// Metros por pixel no equador com o mundo inteiro em um quadro de 256 px.
const _equatorMetersPerPixel = 156543.03392804097;

/// Centro das coordenadas: onde fica o ponto médio (M).
GeoPoint? centroidOf(List<GeoPoint> locations) => locations.isEmpty
    ? null
    : GeoPoint(
        latitude: _mean(locations.map((location) => location.latitude)),
        longitude: _mean(locations.map((location) => location.longitude)),
        accuracyM: locations
            .map((location) => location.accuracyM)
            .reduce(math.max),
      );

/// Escala do mapa (projeção de Mercator) em uma latitude e aproximação.
double metersPerPixelAt({required double latitude, required double zoom}) =>
    _equatorMetersPerPixel *
    math.cos(latitude * math.pi / 180) /
    math.pow(2, zoom);

/// Afasta, aos poucos, os pinos próximos demais, para que todos possam ser
/// tocados. O resultado não depende de onde o mapa está: arrastar não muda a
/// distância entre os pinos. Ao aproximar o mapa, cada um volta ao seu lugar.
List<MapPosition> spreadApart(
  List<MapPosition> positions, {
  double minimumGap = 27,
  int rounds = 60,
}) {
  var current = positions;
  for (var round = 0; round < rounds; round++) {
    final next = [
      for (var i = 0; i < current.length; i++) _pushed(i, current, minimumGap),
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

MapPosition _pushed(int index, List<MapPosition> all, double gap) {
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
  return (x: self.x + dx, y: self.y + dy);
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
