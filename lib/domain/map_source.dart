/// Imagem de fundo do mapa do talhão.
enum MapBackground {
  /// Foto de satélite: mostra o terreno.
  satellite,

  /// Ruas, estradas e rios.
  streets,
}

/// De onde vêm as imagens de um fundo e a quem dar o crédito.
final class MapSource {
  const MapSource({
    required this.background,
    required this.urlTemplate,
    required this.maxNativeZoom,
    required this.credit,
    required this.creditUrl,
  });

  final MapBackground background;

  /// Endereço de cada quadro, com `{z}`, `{x}` e `{y}`.
  final String urlTemplate;

  /// Maior aproximação com imagem própria. Acima dela, a imagem é ampliada.
  final int maxNativeZoom;

  /// Crédito exigido pelo fornecedor, sempre visível no mapa.
  final String credit;
  final String creditUrl;
}

const _streets = MapSource(
  background: MapBackground.streets,
  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  maxNativeZoom: 19,
  credit: '© colaboradores do OpenStreetMap',
  creditUrl: 'https://www.openstreetmap.org/copyright',
);

MapSource _satellite(String arcgisKey) => MapSource(
  background: MapBackground.satellite,
  urlTemplate:
      'https://ibasemaps-api.arcgis.com/arcgis/rest/services/World_Imagery/'
      'MapServer/tile/{z}/{y}/{x}?token=${Uri.encodeQueryComponent(arcgisKey)}',
  maxNativeZoom: 18,
  credit:
      'Powered by Esri · Esri, Vantor, Earthstar Geographics e a comunidade '
      'GIS',
  creditUrl: 'https://www.esri.com',
);

/// Fundos que o app pode mostrar. O satélite depende da chave da Esri.
List<MapBackground> availableBackgrounds({required String arcgisKey}) => [
  for (final background in MapBackground.values)
    if (sourceFor(background, arcgisKey: arcgisKey).background == background)
      background,
];

/// Fonte do fundo preferido. Sem a chave da Esri, o satélite dá lugar às ruas.
MapSource sourceFor(MapBackground preferred, {required String arcgisKey}) =>
    switch (preferred) {
      MapBackground.satellite when arcgisKey.isNotEmpty => _satellite(
        arcgisKey,
      ),
      MapBackground.satellite || MapBackground.streets => _streets,
    };
