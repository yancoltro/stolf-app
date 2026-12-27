import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../chart/chart_fullscreen.dart';
import '../../chart/chart_header.dart';
import '../../chart/chart_painter.dart';
import '../../chart/chart_view.dart';
import '../../chart/live_scene.dart';
import '../../core/format.dart';
import '../../design_system/art/icons.dart';
import '../../design_system/buttons.dart';
import '../../design_system/overlays.dart';
import '../../design_system/selection.dart';
import '../../design_system/surfaces.dart';
import '../../domain/equipment.dart';
import '../../domain/profile.dart';
import '../../domain/soil_class.dart';
import '../../state/app_event.dart';
import '../../state/app_state.dart';
import '../../state/settings.dart';
import '../shared_options.dart';

/// Perfil do ponto em andamento, atualizado a cada golpe.
final class LiveProfileCard extends StatelessWidget {
  const LiveProfileCard({
    required this.draft,
    required this.equipment,
    required this.settings,
    this.chartHeight = 162,
    super.key,
  });

  final Collecting draft;
  final Equipment equipment;
  final LiveChartSettings settings;
  final double chartHeight;

  @override
  Widget build(BuildContext context) {
    final profile = MeasuredProfile(
      readings: draft.readings,
      formula: formulaOf(equipment),
    );
    final peak = peakOf(completeLayersOf(profile));
    final title = 'Perfil ao vivo';
    final subtitle =
        '${counted(draft.last?.impact ?? 0, 'golpe', 'golpes')} · '
        '${compact(draft.last?.depthCm ?? 0)} cm';
    final peakLabel = settings.showPeak && peak != null
        ? (
            text:
                '${megapascals(peak.megapascals)} · '
                '${depthRange(peak.fromCm, peak.toCm)}',
            soilClass: classify(peak.megapascals),
          )
        : null;
    final buildScene = _sceneBuilder(profile);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          ChartHeader(
            title: title,
            subtitle: subtitle,
            peak: peakLabel,
            actions: [
              AppIconButton(
                icon: AppIcon.settings,
                label: 'Configurar perfil ao vivo',
                onPressed: () => showAppSheet<void>(
                  context,
                  label: 'Configurar perfil ao vivo',
                  builder: (_) => const _LiveSettingsSheet(),
                ),
              ),
            ],
          ),
          ChartPreview(
            height: chartHeight,
            buildScene: buildScene,
            description: describeLayers(completeLayersOf(profile)),
            onOpen: () => showChartFullscreen(
              context,
              label: 'Perfil ao vivo em tela cheia',
              header: ChartHeader(
                title: title,
                subtitle: subtitle,
                peak: peakLabel,
              ),
              buildScene: buildScene,
              extentCm: liveExtentCm(maxDepthOf(profile)),
              minimumSpanCm: liveMinimumSpanCm,
            ),
          ),
        ],
      ),
    );
  }

  SceneBuilder _sceneBuilder(MeasuredProfile profile) =>
      (size, {window, tipDepthCm}) => buildLiveScene(
        profile: profile,
        settings: settings,
        size: size,
        measure: measureText,
        window: window,
        tipDepthCm: tipDepthCm,
      );
}

/// Texto do gráfico para leitores de tela.
String describeLayers(List<Layer> layers) => layers.isEmpty
    ? 'Resistência por camada: aguardando 5 cm de leitura.'
    : 'Resistência por camada: ${[for (final layer in layers) '${depthRange(layer.fromCm, layer.toCm)}, ${megapascals(layer.megapascals)}'].join('; ')}.';

final class _LiveSettingsSheet extends StatelessWidget {
  const _LiveSettingsSheet();

  @override
  Widget build(BuildContext context) {
    final settings = context.appState.settings.liveChart;
    void update(LiveChartSettings Function(LiveChartSettings current) change) =>
        context.dispatch(
          SettingsChanged(
            (all) => all.copyWith(liveChart: change(all.liveChart)),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        const SheetHeader(title: 'Exibição do perfil'),
        SettingSection(
          title: 'Linhas de referência',
          note: switch (settings.references) {
            ReferenceLines.both =>
              '2 MPa: limite crítico mais usado. '
                  '4 MPa: restrição forte às raízes.',
            ReferenceLines.two =>
              'Limite crítico mais usado para o crescimento de raízes.',
            ReferenceLines.four => 'Restrição forte ao crescimento de raízes.',
            ReferenceLines.none => 'Sem linhas de destaque no gráfico.',
          },
          child: Segmented(
            selected: settings.references,
            onChanged: (value) =>
                update((current) => current.copyWith(references: value)),
            choices: [
              for (final lines in ReferenceLines.values)
                (
                  value: lines,
                  label: switch (lines) {
                    ReferenceLines.both => '2 e 4',
                    ReferenceLines.two => '2 MPa',
                    ReferenceLines.four => '4 MPa',
                    ReferenceLines.none => 'Nenhuma',
                  },
                ),
            ],
          ),
        ),
        SettingSection(
          title: 'Legenda',
          child: Segmented(
            selected: settings.legend,
            onChanged: (value) =>
                update((current) => current.copyWith(legend: value)),
            choices: legendChoices,
          ),
        ),
        RowGroup(
          children: [
            ToggleRow(
              label: 'Mostrar valores (MPa)',
              value: settings.showValues,
              onChanged: (value) =>
                  update((current) => current.copyWith(showValues: value)),
            ),
            ToggleRow(
              label: 'Cores das classes',
              value: settings.classColors,
              onChanged: (value) =>
                  update((current) => current.copyWith(classColors: value)),
            ),
            ToggleRow(
              label: 'Linhas verticais',
              value: settings.verticalLines,
              onChanged: (value) =>
                  update((current) => current.copyWith(verticalLines: value)),
            ),
            ToggleRow(
              label: 'Mostrar pico do perfil',
              value: settings.showPeak,
              onChanged: (value) =>
                  update((current) => current.copyWith(showPeak: value)),
            ),
          ],
        ),
      ],
    );
  }
}
