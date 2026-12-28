import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../app/app_scope.dart';
import '../../design_system/art/icons.dart';
import '../../design_system/buttons.dart';
import '../../design_system/pressable.dart';
import '../../design_system/tokens.dart';
import '../../domain/survey.dart';
import '../../state/settings.dart';
import 'field_map.dart';
import 'map_pin.dart';
import 'map_selection.dart';
import 'map_viewpoint.dart';
import 'report_settings_sheets.dart';
import 'soil_legend.dart';
import 'terrain_map.dart';

/// Abre o mapa em tela cheia. O que for escolhido nele vale também no
/// relatório.
///
/// Começa em [viewpoint] e devolve o lugar que estava à vista ao fechar.
Future<Viewpoint> showMapFullscreen(
  BuildContext context, {
  required String title,
  required Survey survey,
  required MapSelection selection,
  required Viewpoint viewpoint,
  required ValueChanged<MapSelection> onChanged,
}) async {
  var latest = viewpoint;
  await Navigator.of(context, rootNavigator: true).push(
    RawDialogRoute<void>(
      barrierDismissible: true,
      barrierLabel: 'Voltar ao relatório',
      transitionDuration: Duration.zero,
      pageBuilder: (context, _, _) => _MapFullscreen(
        title: title,
        survey: survey,
        selection: selection,
        viewpoint: viewpoint,
        onChanged: onChanged,
        onViewpointChanged: (viewpoint) => latest = viewpoint,
      ),
    ),
  );
  return latest;
}

final class _MapFullscreen extends StatefulWidget {
  const _MapFullscreen({
    required this.title,
    required this.survey,
    required this.selection,
    required this.viewpoint,
    required this.onChanged,
    required this.onViewpointChanged,
  });

  final String title;
  final Survey survey;
  final MapSelection selection;
  final Viewpoint viewpoint;
  final ValueChanged<MapSelection> onChanged;
  final ValueChanged<Viewpoint> onViewpointChanged;

  @override
  State<_MapFullscreen> createState() => _MapFullscreenState();
}

final class _MapFullscreenState extends State<_MapFullscreen> {
  final MapController _controller = MapController();
  late final ValueNotifier<Viewpoint> _viewpoint;
  late MapSelection _selection = widget.selection;

  @override
  void initState() {
    super.initState();
    _viewpoint = ValueNotifier(widget.viewpoint)
      ..addListener(() => widget.onViewpointChanged(_viewpoint.value));
  }

  void _zoomBy(double delta) =>
      _viewpoint.value = zoomedBy(_controller.camera, delta);

  @override
  void dispose() {
    _viewpoint.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(MapSelection selection) {
    setState(() => _selection = selection);
    widget.onChanged(selection);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.appState.settings.map;
    final pins = pinsOf(
      widget.survey,
      settings: settings,
      selection: _selection,
    );
    return Semantics(
      label: 'Mapa em tela cheia',
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      child: AppSurface(
        color: AppColors.surface,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                _buildHeader(context, settings),
                Expanded(
                  child: FieldMap(
                    survey: widget.survey,
                    settings: settings,
                    selection: _selection,
                    gestures: MapGestures.everything,
                    controller: _controller,
                    viewpoint: _viewpoint,
                    onChanged: _onChanged,
                  ),
                ),
                if (settings.showLegend) const SoilLegend(),
                _buildControls(pins),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, MapSettings settings) => Row(
    spacing: 8,
    children: [
      Expanded(
        child: Semantics(
          container: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: appText(17, weight: FontWeight.w800, height: 1.3),
              ),
              Text(
                '${widget.survey.date.full} · ${metricLabel(settings.metric)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: appText(12, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
      AppIconButton(
        icon: AppIcon.settings,
        label: 'Configurar mapa',
        onPressed: () => showMapSettings(context),
      ),
      AppIconButton(
        icon: AppIcon.close,
        label: 'Fechar mapa',
        color: AppColors.mata,
        background: AppColors.track,
        iconSize: 18,
        weight: 2.4,
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
  );

  Widget _buildControls(List<PinData> pins) => Row(
    spacing: 8,
    children: [
      StepButton(
        icon: AppIcon.minus,
        label: 'Afastar',
        height: 44,
        width: 48,
        onPressed: () => _zoomBy(-1),
      ),
      StepButton(
        icon: AppIcon.plus,
        label: 'Aproximar',
        height: 44,
        width: 48,
        onPressed: () => _zoomBy(1),
      ),
      Expanded(
        child: Semantics(
          container: true,
          liveRegion: true,
          child: Text(
            _summary(pins),
            textAlign: TextAlign.center,
            style: appText(13, weight: FontWeight.w800, tabular: true),
          ),
        ),
      ),
      AppButton(
        text: 'Ver tudo',
        height: 44,
        fontSize: 13,
        radius: 14,
        onPressed: () => _viewpoint.value = const WholeField(),
      ),
    ],
  );

  static String _summary(List<PinData> pins) => switch ([
    for (final pin in pins)
      if (pin.selected) pin,
  ]) {
    [] => '',
    [final only] => '${only.name}: ${only.reading}',
    [...final several] => 'Comparando ${several.length} pontos',
  };
}
