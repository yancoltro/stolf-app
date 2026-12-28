import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../app/app_scope.dart';
import '../../app/tab_pages.dart';
import '../../design_system/overlays.dart';
import '../../design_system/tokens.dart';
import '../../domain/survey.dart';
import '../../state/settings.dart';
import 'map_pin.dart';
import 'map_selection.dart';
import 'map_viewpoint.dart';
import 'terrain_map.dart';

/// Mapa da coleta, com os pontos sem GPS listados embaixo.
final class FieldMap extends StatefulWidget {
  const FieldMap({
    required this.survey,
    required this.settings,
    required this.selection,
    required this.gestures,
    required this.viewpoint,
    required this.onChanged,
    this.mapHeight,
    this.controller,
    super.key,
  });

  final Survey survey;
  final MapSettings settings;
  final MapSelection selection;
  final MapGestures gestures;
  final ValueNotifier<Viewpoint> viewpoint;
  final ValueChanged<MapSelection> onChanged;

  /// Sem altura, o mapa ocupa o espaço que houver e só mostra os pontos com
  /// posição.
  final double? mapHeight;

  /// Para quem tem os próprios botões de aproximação.
  final MapController? controller;

  @override
  State<FieldMap> createState() => _FieldMapState();
}

final class _FieldMapState extends State<FieldMap> {
  final MapController _ownController = MapController();

  @override
  void dispose() {
    _ownController.dispose();
    super.dispose();
  }

  void _select(MapTarget target) => widget.onChanged(SingleSelection(target));

  void _toggleCompared(MapTarget target) {
    final current = widget.selection;
    final next = toggleCompared(current, target);
    if (identical(next, current) &&
        targetsOf(current).length == maximumCompared) {
      showToast(
        context,
        title: 'Compare até $maximumCompared perfis por vez',
        message: 'Tire um ponto com um toque longo para incluir outro.',
        success: false,
      );
      return;
    }
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final pins = pinsOf(
      widget.survey,
      settings: widget.settings,
      selection: widget.selection,
    );
    final located = [
      for (final pin in pins)
        if (pin.location != null) pin,
    ];
    final unlocated = [
      for (final pin in pins)
        if (pin.location == null) pin,
    ];
    final map = located.isEmpty
        ? const _NoLocations()
        : TerrainMap(
            pins: located,
            source: context.services.mapTiles.sourceFor(
              widget.settings.background,
            ),
            gestures: widget.gestures,
            controller: widget.controller ?? _ownController,
            viewpoint: widget.viewpoint,
            onSelect: _select,
            onToggleCompared: _toggleCompared,
          );
    final height = widget.mapHeight;
    if (height == null) return map;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        SizedBox(
          height: height,
          child: TabSwipeBarrier(child: map),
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
              for (final pin in unlocated)
                MapPin(
                  pin,
                  onPressed: () => _select(pin.target),
                  onToggleCompared: () => _toggleCompared(pin.target),
                ),
            ],
          ),
      ],
    );
  }
}

final class _NoLocations extends StatelessWidget {
  const _NoLocations();

  @override
  Widget build(BuildContext context) => Container(
    alignment: Alignment.center,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.leafTint,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      'Nenhum ponto com GPS nesta coleta',
      textAlign: TextAlign.center,
      style: appText(13, weight: FontWeight.w700, color: AppColors.textMuted),
    ),
  );
}
