import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Que parte do terreno o mapa mostra. É a mesma no relatório e na tela cheia.
sealed class Viewpoint {
  const Viewpoint();
}

/// Todos os pontos à vista. O enquadramento depende do tamanho de cada mapa.
final class WholeField extends Viewpoint {
  const WholeField();
}

/// Lugar e aproximação escolhidos pela pessoa.
final class ChosenPlace extends Viewpoint {
  const ChosenPlace({required this.center, required this.zoom});

  final LatLng center;
  final double zoom;
}

/// O que a câmera mostra agora.
ChosenPlace placeOf(MapCamera camera) =>
    ChosenPlace(center: camera.center, zoom: camera.zoom);

/// Aproxima ou afasta, mantendo o centro.
ChosenPlace zoomedBy(MapCamera camera, double delta) => ChosenPlace(
  center: camera.center,
  zoom: camera.clampZoom(camera.zoom + delta),
);
