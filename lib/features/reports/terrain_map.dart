import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../app/app_scope.dart';
import '../../core/format.dart';
import '../../design_system/buttons.dart';
import '../../design_system/pressable.dart';
import '../../design_system/tokens.dart';
import '../../domain/map_layout.dart';
import '../../domain/map_source.dart';
import '../../domain/survey.dart';
import '../../services/map_tiles.dart';
import 'map_pin.dart';
import 'map_selection.dart';
import 'map_viewpoint.dart';

/// Quanto o mapa responde aos gestos.
enum MapGestures {
  /// Só a pinça e o toque duplo. Um dedo continua rolando a página.
  insidePage(
    InteractiveFlag.pinchMove |
        InteractiveFlag.pinchZoom |
        InteractiveFlag.doubleTapZoom,
  ),

  /// Também arrasta. Para quando a página não precisa rolar.
  draggable(
    InteractiveFlag.pinchMove |
        InteractiveFlag.pinchZoom |
        InteractiveFlag.doubleTapZoom |
        InteractiveFlag.drag |
        InteractiveFlag.flingAnimation,
  ),

  /// Tudo, incluindo a rolagem do mouse e as setas do teclado.
  everything(InteractiveFlag.all & ~InteractiveFlag.rotate);

  const MapGestures(this.flags);

  final int flags;
}

/// Fundo enquanto as imagens não chegam.
const _groundColor = Color(0xFFDCE8CF);

const _minimumZoom = 3.0;
const _maximumZoom = 21.0;

/// Maior aproximação ao abrir. Deixa à vista o que há em volta dos pontos, para
/// dar para reconhecer o talhão.
const _closestFit = 17.5;

LatLng _latLng(GeoPoint point) => LatLng(point.latitude, point.longitude);

/// Mapa real com os pinos na posição do GPS.
final class TerrainMap extends StatefulWidget {
  const TerrainMap({
    required this.pins,
    required this.source,
    required this.gestures,
    required this.controller,
    required this.viewpoint,
    required this.onSelect,
    required this.onToggleCompared,
    super.key,
  });

  /// Pinos com posição. Precisa haver pelo menos um.
  final List<PinData> pins;
  final MapSource source;
  final MapGestures gestures;
  final MapController controller;

  /// O mapa mostra este lugar e o atualiza quando a pessoa mexe nele.
  final ValueNotifier<Viewpoint> viewpoint;
  final ValueChanged<MapTarget> onSelect;
  final ValueChanged<MapTarget> onToggleCompared;

  @override
  State<TerrainMap> createState() => _TerrainMapState();
}

List<GeoPoint> _locationsOf(List<PinData> pins) => [
  for (final pin in pins) ?pin.location,
];

/// A folga de baixo deixa livres a escala e o crédito.
CameraFit _fitOf(List<GeoPoint> locations) => CameraFit.coordinates(
  coordinates: [for (final location in locations) _latLng(location)],
  padding: const EdgeInsets.fromLTRB(28, 28, 28, 48),
  maxZoom: _closestFit,
);

/// Lugar em que o mapa já abre. Sem isso, ele pediria antes as imagens de um
/// lugar qualquer.
ChosenPlace _startingPlace(
  Viewpoint viewpoint,
  List<GeoPoint> locations,
  Size size,
) => switch (viewpoint) {
  final ChosenPlace place => place,
  WholeField() => placeOf(
    _fitOf(locations).fit(
      MapCamera(
        crs: const Epsg3857(),
        center: _latLng(locations.first),
        zoom: _closestFit,
        rotation: 0,
        nonRotatedSize: size,
        minZoom: _minimumZoom,
        maxZoom: _maximumZoom,
      ),
    ),
  ),
};

final class _TerrainMapState extends State<TerrainMap> {
  final StreamController<void> _reload = StreamController.broadcast();
  MapTileSession? _session;
  Size? _size;

  @override
  void initState() {
    super.initState();
    widget.viewpoint.addListener(_show);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _session ??= context.services.mapTiles.open();
  }

  @override
  void didUpdateWidget(TerrainMap old) {
    super.didUpdateWidget(old);
    if (old.viewpoint != widget.viewpoint) {
      old.viewpoint.removeListener(_show);
      widget.viewpoint.addListener(_show);
      _showAfterLayout();
    }
    if (!listEquals(_placesOf(old.pins), _placesOf(widget.pins))) {
      _showAfterLayout();
    }
  }

  static List<LatLng> _placesOf(List<PinData> pins) => [
    for (final location in _locationsOf(pins)) _latLng(location),
  ];

  @override
  void dispose() {
    widget.viewpoint.removeListener(_show);
    _session?.close();
    unawaited(_reload.close());
    super.dispose();
  }

  /// Leva a câmera ao lugar pedido. Quando foi o próprio mapa que mudou de
  /// lugar, a câmera já está lá.
  void _show() {
    final controller = widget.controller;
    switch (widget.viewpoint.value) {
      case WholeField():
        controller.fitCamera(_fitOf(_locationsOf(widget.pins)));
      case ChosenPlace(:final center, :final zoom):
        final camera = controller.camera;
        if (camera.center == center && camera.zoom == zoom) return;
        controller.move(center, zoom);
    }
  }

  void _showAfterLayout() =>
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _show();
      });

  /// Reenquadra quando o espaço muda, por exemplo ao girar o celular.
  void _onSize(Size size) {
    if (_size != null && _size != size) _showAfterLayout();
    _size = size;
  }

  @override
  Widget build(BuildContext context) {
    final session = _session!;
    return ValueListenableBuilder(
      valueListenable: session.failing,
      builder: (context, failing, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                _onSize(constraints.biggest);
                return _buildMap(context, session, constraints.biggest);
              },
            ),
          ),
          if (failing) _NoImageryNotice(onRetry: () => _reload.add(null)),
        ],
      ),
    );
  }

  Widget _buildMap(BuildContext context, MapTileSession session, Size size) {
    final start = _startingPlace(
      widget.viewpoint.value,
      _locationsOf(widget.pins),
      size,
    );
    final source = widget.source;
    final everything = widget.gestures == MapGestures.everything;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label:
          'Mapa do talhão com os pontos coletados, coloridos pela '
          'classe de resistência',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: FlutterMap(
          mapController: widget.controller,
          options: MapOptions(
            initialCenter: start.center,
            initialZoom: start.zoom,
            minZoom: _minimumZoom,
            maxZoom: _maximumZoom,
            backgroundColor: _groundColor,
            backgroundGridOptions: null,
            onPositionChanged: (camera, hasGesture) {
              if (hasGesture) widget.viewpoint.value = placeOf(camera);
            },
            interactionOptions: InteractionOptions(
              flags: widget.gestures.flags,
              keyboardOptions: everything
                  ? const KeyboardOptions(autofocus: true)
                  : const KeyboardOptions.disabled(),
            ),
          ),
          children: [
            TileLayer(
              key: ValueKey(source.background),
              urlTemplate: source.urlTemplate,
              maxNativeZoom: source.maxNativeZoom,
              maxZoom: _maximumZoom,
              tileProvider: session.provider,
              userAgentPackageName: 'br.com.stolfapp.stolf_app',
              reset: _reload.stream,
              evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
              // Nas ruas, imagens mais densas deixariam os nomes ilegíveis.
              retinaMode: switch (source.background) {
                MapBackground.satellite => RetinaMode.isHighDensity(context),
                MapBackground.streets => false,
              },
            ),
            _PinLayer(
              pins: widget.pins,
              onSelect: widget.onSelect,
              onToggleCompared: widget.onToggleCompared,
            ),
            _Footer(source: source),
            if (!everything) _ShowAllButton(widget.viewpoint),
          ],
        ),
      ),
    );
  }
}

/// Volta a mostrar todos os pontos. Só aparece depois de mexer no mapa.
final class _ShowAllButton extends StatelessWidget {
  const _ShowAllButton(this.viewpoint);

  final ValueNotifier<Viewpoint> viewpoint;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: viewpoint,
    builder: (context, current, _) => switch (current) {
      WholeField() => const SizedBox.shrink(),
      ChosenPlace() => Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: AppButton(
            text: 'Ver tudo',
            height: 40,
            fontSize: 12,
            radius: 12,
            onPressed: () => viewpoint.value = const WholeField(),
          ),
        ),
      ),
    },
  );
}

/// Pinos sobre o mapa. Os muito próximos se afastam para poderem ser tocados,
/// e uma linha liga cada um ao lugar exato.
final class _PinLayer extends StatelessWidget {
  const _PinLayer({
    required this.pins,
    required this.onSelect,
    required this.onToggleCompared,
  });

  final List<PinData> pins;
  final ValueChanged<MapTarget> onSelect;
  final ValueChanged<MapTarget> onToggleCompared;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final placed = [
      for (final pin in pins)
        if (pin.location case final location?)
          (pin: pin, anchor: camera.latLngToScreenOffset(_latLng(location))),
    ];
    final spread = spreadApart([
      for (final (pin: _, :anchor) in placed) (x: anchor.dx, y: anchor.dy),
    ]);
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _LeaderPainter([
                for (final (index, (pin: _, :anchor)) in placed.indexed)
                  (
                    anchor: anchor,
                    pin: Offset(spread[index].x, spread[index].y),
                  ),
              ]),
            ),
          ),
        ),
        for (final (index, (:pin, anchor: _)) in placed.indexed)
          Positioned(
            left: spread[index].x - MapPin.extent / 2,
            top: spread[index].y - MapPin.extent / 2,
            child: MapPin(
              pin,
              onPressed: () => onSelect(pin.target),
              onToggleCompared: () => onToggleCompared(pin.target),
            ),
          ),
      ],
    );
  }
}

typedef _Leader = ({Offset anchor, Offset pin});

final class _LeaderPainter extends CustomPainter {
  const _LeaderPainter(this.leaders);

  final List<_Leader> leaders;

  /// Desvio pequeno demais para precisar de uma linha.
  static const _tolerance = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Paint()
      ..color = AppColors.surface
      ..strokeWidth = 3.5;
    final line = Paint()
      ..color = AppColors.mata
      ..strokeWidth = 1.5;
    for (final (:anchor, :pin) in leaders) {
      if ((anchor - pin).distance <= _tolerance) continue;
      canvas
        ..drawLine(anchor, pin, outline)
        ..drawCircle(anchor, 3.5, outline)
        ..drawLine(anchor, pin, line)
        ..drawCircle(anchor, 2.2, line);
    }
  }

  @override
  bool shouldRepaint(_LeaderPainter old) => !listEquals(old.leaders, leaders);
}

/// Escala e crédito das imagens.
final class _Footer extends StatelessWidget {
  const _Footer({required this.source});

  final MapSource source;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final scale = scaleBar(
      metersPerPixelAt(latitude: camera.center.latitude, zoom: camera.zoom),
    );
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: 8,
          children: [
            _Plate(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_scaleText(scale.meters), style: _footerText),
                  Container(
                    width: scale.pixels,
                    height: 4,
                    margin: const EdgeInsets.only(top: 1, bottom: 1),
                    decoration: const BoxDecoration(
                      border: Border(
                        left: _scaleSide,
                        right: _scaleSide,
                        bottom: _scaleSide,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.bottomRight,
                heightFactor: 1,
                child: Pressable(
                  label: '${source.credit}. Abrir site',
                  radius: 6,
                  onPressed: () =>
                      context.services.openLink(Uri.parse(source.creditUrl)),
                  child: _Plate(
                    child: Text(
                      source.credit,
                      textAlign: TextAlign.right,
                      style: _footerText,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _scaleSide = BorderSide(color: AppColors.mata, width: 1.5);

  static final _footerText = appText(
    9,
    weight: FontWeight.w600,
    color: AppColors.mata,
    height: 1.25,
  );

  static String _scaleText(double meters) =>
      meters >= 1000 ? '${compact(meters / 1000)} km' : '${compact(meters)} m';
}

final class _Plate extends StatelessWidget {
  const _Plate({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xD9FFFFFF),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: child,
    ),
  );
}

final class _NoImageryNotice extends StatelessWidget {
  const _NoImageryNotice({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      spacing: 8,
      children: [
        Expanded(
          child: Semantics(
            container: true,
            liveRegion: true,
            child: Text(
              'Não foi possível carregar a imagem do terreno. Confira a '
              'internet.',
              style: appText(11.5, color: AppColors.textMuted),
            ),
          ),
        ),
        AppButton(
          text: 'Tentar de novo',
          height: 40,
          fontSize: 12,
          radius: 12,
          onPressed: onRetry,
        ),
      ],
    ),
  );
}
