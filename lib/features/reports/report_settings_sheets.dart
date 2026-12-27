import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/format.dart';
import '../../design_system/art/icons.dart';
import '../../design_system/buttons.dart';
import '../../design_system/fields.dart';
import '../../design_system/overlays.dart';
import '../../design_system/selection.dart';
import '../../design_system/surfaces.dart';
import '../../design_system/tokens.dart';
import '../../domain/map_metric.dart';
import '../../domain/map_source.dart';
import '../../state/app_event.dart';
import '../../state/reducer.dart';
import '../../state/settings.dart';
import '../shared_options.dart';

Future<void> showMapSettings(BuildContext context) => showAppSheet<void>(
  context,
  label: 'Configurar mapa',
  builder: (_) => const _MapSettingsSheet(),
);

Future<void> showChartSettings(BuildContext context) => showAppSheet<void>(
  context,
  label: 'Configurar gráfico',
  builder: (_) => const _ChartSettingsSheet(),
);

/// Nome curto do critério de cor do mapa.
String metricLabel(MapMetric metric) => switch (metric) {
  ProfilePeak() => 'Pico do perfil',
  TopsoilPeak() => '0–20 cm',
  SubsoilPeak() => '20–40 cm',
  CustomRangePeak(:final fromCm, :final toCm) => depthRange(fromCm, toCm),
  ProfileMean() => 'Média do perfil',
};

String backgroundLabel(MapBackground background) => switch (background) {
  MapBackground.satellite => 'Satélite',
  MapBackground.streets => 'Ruas',
};

final class _MapSettingsSheet extends StatelessWidget {
  const _MapSettingsSheet();

  static const _defaultRange = CustomRangePeak(fromCm: 0, toCm: 20);

  @override
  Widget build(BuildContext context) {
    final settings = context.appState.settings.map;
    final tiles = context.services.mapTiles;
    void update(MapSettings Function(MapSettings current) change) => context
        .dispatch(SettingsChanged((all) => all.copyWith(map: change(all.map))));
    void pick(MapMetric metric) =>
        update((current) => current.copyWith(metric: metric));
    final metric = settings.metric;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        const SheetHeader(title: 'Exibição do mapa'),
        if (tiles.backgrounds.length > 1)
          SettingSection(
            title: 'Fundo do mapa',
            note:
                'As imagens vêm da internet. O fornecedor recebe a região que '
                'está na tela, nunca as suas leituras.',
            child: Segmented(
              choices: [
                for (final background in tiles.backgrounds)
                  (value: background, label: backgroundLabel(background)),
              ],
              selected: tiles.sourceFor(settings.background).background,
              onChanged: (background) =>
                  update((current) => current.copyWith(background: background)),
            ),
          ),
        SettingSection(
          title: 'Cor dos pontos',
          child: RowGroup(
            children: [
              RadioRow(
                title: 'Pico do perfil',
                subtitle: 'Maior valor do ponto, em qualquer profundidade',
                selected: metric is ProfilePeak,
                onPressed: () => pick(const ProfilePeak()),
              ),
              RadioRow(
                title: '0–20 cm',
                subtitle: 'Maior valor na camada superficial',
                selected: metric is TopsoilPeak,
                onPressed: () => pick(const TopsoilPeak()),
              ),
              RadioRow(
                title: '20–40 cm',
                subtitle: 'Maior valor na camada subsuperficial',
                selected: metric is SubsoilPeak,
                onPressed: () => pick(const SubsoilPeak()),
              ),
              RadioRow(
                title: 'Intervalo personalizado',
                subtitle:
                    'Maior valor entre as profundidades que você escolher',
                selected: metric is CustomRangePeak,
                onPressed: () =>
                    pick(metric is CustomRangePeak ? metric : _defaultRange),
              ),
              RadioRow(
                title: 'Média do perfil',
                subtitle: 'Média de todas as leituras do ponto',
                selected: metric is ProfileMean,
                onPressed: () => pick(const ProfileMean()),
              ),
            ],
          ),
        ),
        if (metric case final CustomRangePeak range)
          _RangeEditor(range: range, onChanged: pick),
        RowGroup(
          children: [
            ToggleRow(
              label: 'Mostrar legenda',
              value: settings.showLegend,
              onChanged: (value) =>
                  update((current) => current.copyWith(showLegend: value)),
            ),
            ToggleRow(
              label: 'Mostrar ponto médio (M)',
              value: settings.showMean,
              onChanged: (value) =>
                  update((current) => current.copyWith(showMean: value)),
            ),
          ],
        ),
      ],
    );
  }
}

final class _RangeEditor extends StatelessWidget {
  const _RangeEditor({required this.range, required this.onChanged});

  final CustomRangePeak range;
  final ValueChanged<CustomRangePeak> onChanged;

  /// Só aplica um intervalo válido: início antes do fim e dentro do limite.
  void _apply(double? from, double? to) {
    if (from == null || to == null || from >= to || to > maximumDepthCm) return;
    onChanged(CustomRangePeak(fromCm: from, toCm: to));
  }

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      const _RangeWord('De'),
      _RangeBox(
        value: compact(range.fromCm),
        label: 'Início do intervalo em cm',
        onChanged: (text) => _apply(parseDecimal(text), range.toCm),
      ),
      const _RangeWord('a'),
      _RangeBox(
        value: compact(range.toCm),
        label: 'Fim do intervalo em cm',
        onChanged: (text) => _apply(range.fromCm, parseDecimal(text)),
      ),
      const _RangeWord('cm'),
    ],
  );
}

final class _RangeWord extends StatelessWidget {
  const _RangeWord(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: appText(13, weight: FontWeight.w700, color: AppColors.textMuted),
  );
}

final class _RangeBox extends StatelessWidget {
  const _RangeBox({
    required this.value,
    required this.label,
    required this.onChanged,
  });

  final String value;
  final String label;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    width: 64,
    height: 38,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.folha, width: 2),
    ),
    child: InlineNumberField(
      value: value,
      label: label,
      textAlign: TextAlign.center,
      onChanged: onChanged,
    ),
  );
}

final class _ChartSettingsSheet extends StatefulWidget {
  const _ChartSettingsSheet();

  @override
  State<_ChartSettingsSheet> createState() => _ChartSettingsSheetState();
}

final class _ChartSettingsSheetState extends State<_ChartSettingsSheet> {
  bool _showInfo = false;

  @override
  Widget build(BuildContext context) {
    final settings = context.appState.settings.reportChart;
    void update(_Change change) => context.dispatch(
      SettingsChanged(
        (all) => all.copyWith(reportChart: change(all.reportChart)),
      ),
    );
    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            SheetHeader(
              title: 'Exibição do gráfico',
              trailing: AppIconButton(
                icon: AppIcon.info,
                label: 'Sobre estas configurações',
                onPressed: () => setState(() => _showInfo = !_showInfo),
              ),
            ),
            Segmented(
              height: 40,
              selected: settings.type,
              onChanged: (value) =>
                  update((current) => current.copyWith(type: value)),
              choices: [
                for (final type in ChartType.values)
                  (
                    value: type,
                    label: switch (type) {
                      ChartType.stolf => 'Stolf',
                      ChartType.bars => 'Barras',
                    },
                  ),
              ],
            ),
            _LayerSection(settings: settings, onChanged: update),
            _StepSection(settings: settings, onChanged: update),
            _CriticalSection(settings: settings, onChanged: update),
            SettingSection(
              title: 'Linhas verticais',
              child: Segmented(
                selected: settings.verticalLines,
                onChanged: (value) =>
                    update((current) => current.copyWith(verticalLines: value)),
                choices: [
                  for (final lines in VerticalLines.values)
                    (
                      value: lines,
                      label: switch (lines) {
                        VerticalLines.all => 'Todas',
                        VerticalLines.criticalOnly => 'Só a crítica',
                        VerticalLines.none => 'Nenhuma',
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
            _Toggles(settings: settings, onChanged: update),
          ],
        ),
        if (_showInfo)
          const Positioned(left: 0, top: 44, width: 250, child: _InfoPopover()),
      ],
    );
  }
}

final class _InfoPopover extends StatelessWidget {
  const _InfoPopover();

  @override
  Widget build(BuildContext context) {
    final text = appText(12, color: AppColors.surface, height: 1.4);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.mata,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0x4D1E3A2A),
              offset: Offset(0, 8),
              blurRadius: 24,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(
              'Informações',
              style: text.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              'Configure o gráfico de acordo com a sua preferência.',
              style: text,
            ),
            Text(
              'A escolha vale para todos os pontos e relatórios e fica salva '
              'para as próximas vezes.',
              style: text,
            ),
          ],
        ),
      ),
    );
  }
}

typedef _Change = ReportChartSettings Function(ReportChartSettings current);
typedef _Update = void Function(_Change change);

final class _LayerSection extends StatelessWidget {
  const _LayerSection({required this.settings, required this.onChanged});

  final ReportChartSettings settings;
  final _Update onChanged;

  @override
  Widget build(BuildContext context) {
    final isPreset = ReportChartSettings.layerPresetsCm.contains(
      settings.layerCm,
    );
    return SettingSection(
      title: 'Resolução da profundidade',
      child: Row(
        spacing: 6,
        children: [
          for (final layer in ReportChartSettings.layerPresetsCm)
            ChoicePill(
              label: '$layer cm',
              selected: settings.layerCm == layer,
              onPressed: () =>
                  onChanged((current) => current.copyWith(layerCm: layer)),
            ),
          Expanded(
            child: CustomValueBox(
              value: isPreset ? '' : '${settings.layerCm}',
              unit: 'cm',
              label: 'Resolução personalizada em centímetros, de 1 a 40',
              active: !isPreset,
              onChanged: (text) {
                final layer = parseDecimal(text)?.round();
                if (layer != null &&
                    layer >= ReportChartSettings.minLayerCm &&
                    layer <= ReportChartSettings.maxLayerCm) {
                  onChanged((current) => current.copyWith(layerCm: layer));
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

final class _StepSection extends StatelessWidget {
  const _StepSection({required this.settings, required this.onChanged});

  final ReportChartSettings settings;
  final _Update onChanged;

  @override
  Widget build(BuildContext context) => SettingSection(
    title: 'Resolução de MPa',
    child: Row(
      spacing: 6,
      children: [
        for (final step in MpaStep.values)
          Expanded(
            child: ChoicePill(
              label: switch (step) {
                MpaStep.auto => 'Auto',
                MpaStep.half => '0,5',
                MpaStep.one => '1',
                MpaStep.two => '2',
              },
              selected: settings.step == step,
              onPressed: () =>
                  onChanged((current) => current.copyWith(step: step)),
            ),
          ),
      ],
    ),
  );
}

final class _CriticalSection extends StatelessWidget {
  const _CriticalSection({required this.settings, required this.onChanged});

  final ReportChartSettings settings;
  final _Update onChanged;

  @override
  Widget build(BuildContext context) {
    final critical = settings.criticalMpa;
    final isPreset = ReportChartSettings.criticalPresetsMpa.contains(critical);
    return SettingSection(
      title: 'Linha crítica',
      note: switch (critical) {
        2 => 'Limite mais usado para plantio convencional.',
        4 => 'Limite tolerado em plantio direto consolidado.',
        _ => 'Valor definido por você, entre 0,5 e 10 MPa.',
      },
      child: Row(
        spacing: 6,
        children: [
          for (final preset in ReportChartSettings.criticalPresetsMpa)
            ChoicePill(
              label: '${compact(preset)} MPa',
              selected: critical == preset,
              activeColor: AppColors.terra,
              onPressed: () =>
                  onChanged((current) => current.copyWith(criticalMpa: preset)),
            ),
          Expanded(
            child: CustomValueBox(
              value: isPreset ? '' : compact(critical),
              unit: 'MPa',
              label: 'Linha crítica personalizada em MPa, de 0,5 a 10',
              active: !isPreset,
              activeColor: AppColors.terra,
              onChanged: (text) {
                final value = parseDecimal(text);
                if (value != null &&
                    value >= ReportChartSettings.minCriticalMpa &&
                    value <= ReportChartSettings.maxCriticalMpa) {
                  onChanged(
                    (current) => current.copyWith(
                      criticalMpa: (value * 10).round() / 10,
                    ),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

final class _Toggles extends StatelessWidget {
  const _Toggles({required this.settings, required this.onChanged});

  final ReportChartSettings settings;
  final _Update onChanged;

  @override
  Widget build(BuildContext context) => RowGroup(
    children: [
      ToggleRow(
        label: 'Mostrar pico do perfil',
        value: settings.showPeak,
        onChanged: (value) =>
            onChanged((current) => current.copyWith(showPeak: value)),
      ),
      ToggleRow(
        label: 'Cores por classe',
        value: settings.classColors,
        onChanged: (value) =>
            onChanged((current) => current.copyWith(classColors: value)),
      ),
      ToggleRow(
        label: 'Mostrar valores (MPa)',
        value: settings.showValues,
        onChanged: (value) =>
            onChanged((current) => current.copyWith(showValues: value)),
      ),
      ToggleRow(
        label: 'Linhas horizontais',
        value: settings.horizontalLines,
        onChanged: (value) =>
            onChanged((current) => current.copyWith(horizontalLines: value)),
      ),
      ...switch (settings.type) {
        ChartType.stolf => [
          ToggleRow(
            label: 'Unir os pontos',
            value: settings.joinPoints,
            onChanged: (value) =>
                onChanged((current) => current.copyWith(joinPoints: value)),
          ),
          ToggleRow(
            label: 'Preencher com textura',
            value: settings.soilTexture,
            onChanged: (value) =>
                onChanged((current) => current.copyWith(soilTexture: value)),
          ),
        ],
        ChartType.bars => const <Widget>[],
      },
    ],
  );
}
