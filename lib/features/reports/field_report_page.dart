import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scope.dart';
import '../../app/routes.dart';
import '../../chart/chart_fullscreen.dart';
import '../../chart/chart_header.dart';
import '../../chart/chart_painter.dart';
import '../../chart/chart_view.dart';
import '../../chart/report_scene.dart';
import '../../core/format.dart';
import '../../core/local_date.dart';
import '../../design_system/art/icons.dart';
import '../../design_system/buttons.dart';
import '../../design_system/selection.dart';
import '../../design_system/surfaces.dart';
import '../../design_system/tokens.dart';
import '../../domain/profile.dart';
import '../../domain/soil_class.dart';
import '../../domain/survey.dart';
import '../../state/settings.dart';
import '../collect/live_profile_card.dart' show describeLayers;
import 'field_map.dart';
import 'map_fullscreen.dart';
import 'map_selection.dart';
import 'map_viewpoint.dart';
import 'soil_legend.dart';
import 'terrain_map.dart';
import 'report_settings_sheets.dart';

/// Relatório de um talhão: mapa e gráfico de uma coleta.
final class FieldReportPage extends StatefulWidget {
  const FieldReportPage({
    required this.fieldId,
    this.initialPointId,
    super.key,
  });

  final String fieldId;

  /// Ponto aberto a partir de "Ver no mapa".
  final String? initialPointId;

  @override
  State<FieldReportPage> createState() => _FieldReportPageState();
}

final class _FieldReportPageState extends State<FieldReportPage> {
  LocalDate? _date;
  late MapSelection? _selection = switch (widget.initialPointId) {
    null => null,
    final id => SingleSelection(PointTarget(id)),
  };
  final ValueNotifier<Viewpoint> _viewpoint = ValueNotifier(const WholeField());

  @override
  void dispose() {
    _viewpoint.dispose();
    super.dispose();
  }

  /// Outra coleta tem outros pontos: o mapa volta a mostrar todos.
  void _onDate(LocalDate date) {
    setState(() => _date = date);
    _viewpoint.value = const WholeField();
  }

  /// O lugar ajustado na tela cheia continua à vista no relatório.
  Future<void> _openMap(
    Survey survey, {
    required String title,
    required MapSelection selection,
  }) async {
    final viewpoint = await showMapFullscreen(
      context,
      title: title,
      survey: survey,
      selection: selection,
      viewpoint: _viewpoint.value,
      onChanged: (selection) => setState(() => _selection = selection),
    );
    if (mounted) _viewpoint.value = viewpoint;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.appState;
    final field = state.fields
        .where((field) => field.id == widget.fieldId)
        .firstOrNull;
    final surveys = surveysOf(state.points, widget.fieldId);
    if (field == null || surveys.isEmpty) return const _MissingReport();

    final initialDate = state.points
        .where((point) => point.id == widget.initialPointId)
        .firstOrNull
        ?.date;
    final date = _date ?? initialDate;
    final survey = surveys.firstWhere(
      (survey) => survey.date == date,
      orElse: () => surveys.first,
    );
    final map = state.settings.map;
    final selection = keepAvailable(_selection, {
      for (final point in survey.points) PointTarget(point.id),
      if (hasMean(survey, showMean: map.showMean)) const MeanTarget(),
    }, fallback: PointTarget(_mostResistant(survey).id));

    final header = BackHeader(
      title: field.name,
      subtitle:
          'Relatórios · '
          '${counted(survey.points.length, 'ponto', 'pontos')}',
      backLabel: 'Voltar para a lista de talhões',
      onBack: () => context.go(Routes.reports),
    );
    final dates = _DateChips(
      dates: [for (final survey in surveys) survey.date],
      selected: survey.date,
      onSelected: _onDate,
    );
    Widget mapSection(double height, MapGestures gestures) => _MapSection(
      survey: survey,
      settings: map,
      selection: selection,
      height: height,
      gestures: gestures,
      viewpoint: _viewpoint,
      onChanged: (selection) => setState(() => _selection = selection),
      onOpen: () => _openMap(survey, title: field.name, selection: selection),
    );
    Widget chart(double height) => _ReportChartCard(
      survey: survey,
      selection: selection,
      settings: state.settings.reportChart,
      height: height,
      onClear: () => setState(() => _selection = withoutComparison(selection)),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 720 && !isUpright(context);
        final available = constraints.maxHeight;
        final stacked = _stackedLayout(constraints);
        return SingleChildScrollView(
          padding: constraints.maxWidth >= 720
              ? const EdgeInsets.all(24)
              : const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  header,
                  dates,
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 24,
                      children: [
                        Expanded(
                          child: mapSection(
                            (available - 260).clamp(260, 520),
                            MapGestures.draggable,
                          ),
                        ),
                        Expanded(
                          child: chart(
                            ((available - 220) / 1.5).clamp(270, 440),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    mapSection(stacked.map, stacked.gestures),
                    chart(stacked.chart),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Mapa em cima do gráfico. No celular, com as alturas do design. No tablet
  /// em pé, os dois dividem a altura da tela, e a página não precisa rolar.
  static ({double map, double chart, MapGestures gestures}) _stackedLayout(
    BoxConstraints constraints,
  ) {
    const phone = (map: 230.0, chart: 276.0, gestures: MapGestures.insidePage);
    if (constraints.maxWidth < 600) return phone;
    final free = constraints.maxHeight - 306;
    return free < 480
        ? phone
        : (
            map: math.min(free * 0.44, 520),
            chart: math.min(free * 0.56 / 1.5, 440),
            gestures: MapGestures.draggable,
          );
  }

  /// Ponto com o maior pico: o que mais pede atenção.
  static SamplePoint _mostResistant(Survey survey) {
    double peakOfPoint(SamplePoint point) =>
        standardPeakOf(point.profile)?.megapascals ?? 0;
    return survey.points.reduce(
      (best, point) => peakOfPoint(point) > peakOfPoint(best) ? point : best,
    );
  }
}

final class _MissingReport extends StatelessWidget {
  const _MissingReport();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          Text(
            'Este talhão não tem pontos coletados.',
            textAlign: TextAlign.center,
            style: appText(16, weight: FontWeight.w700),
          ),
          AppButton(
            text: 'Voltar para Relatórios',
            onPressed: () => context.go(Routes.reports),
          ),
        ],
      ),
    ),
  );
}

final class _DateChips extends StatelessWidget {
  const _DateChips({
    required this.dates,
    required this.selected,
    required this.onSelected,
  });

  final List<LocalDate> dates;
  final LocalDate selected;
  final ValueChanged<LocalDate> onSelected;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      Text(
        'Coleta',
        style: appText(12, weight: FontWeight.w700, color: AppColors.textMuted),
      ),
      Expanded(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: 6,
            children: [
              for (final date in dates)
                ChoicePill(
                  label: date.full,
                  selected: date == selected,
                  height: 32,
                  fontSize: 12,
                  radius: 10,
                  onPressed: () => onSelected(date),
                ),
            ],
          ),
        ),
      ),
    ],
  );
}

final class _MapSection extends StatelessWidget {
  const _MapSection({
    required this.survey,
    required this.settings,
    required this.selection,
    required this.height,
    required this.gestures,
    required this.viewpoint,
    required this.onChanged,
    required this.onOpen,
  });

  final Survey survey;
  final MapSettings settings;
  final MapSelection selection;
  final double height;
  final MapGestures gestures;
  final ValueNotifier<Viewpoint> viewpoint;
  final ValueChanged<MapSelection> onChanged;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                text: 'Cores do mapa: ',
                style: appText(12, color: AppColors.textMuted),
                children: [
                  TextSpan(
                    text: metricLabel(settings.metric),
                    style: appText(12, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
          if (survey.points.any((point) => point.location != null))
            AppIconButton(
              icon: AppIcon.expand,
              label: 'Abrir mapa em tela cheia',
              onPressed: onOpen,
            ),
          AppIconButton(
            icon: AppIcon.settings,
            label: 'Configurar mapa',
            onPressed: () => showMapSettings(context),
          ),
        ],
      ),
      FieldMap(
        survey: survey,
        settings: settings,
        selection: selection,
        mapHeight: height,
        gestures: gestures,
        viewpoint: viewpoint,
        onChanged: onChanged,
      ),
      if (settings.showLegend)
        const Padding(padding: EdgeInsets.only(top: 8), child: SoilLegend()),
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          switch (selection) {
            SingleSelection() => 'Toque longo em um ponto para comparar perfis',
            ComparedSelection() => 'Toque longo para incluir ou tirar pontos',
          },
          textAlign: TextAlign.center,
          style: appText(11, color: AppColors.textFaint),
        ),
      ),
    ],
  );
}

final class _ReportChartCard extends StatelessWidget {
  const _ReportChartCard({
    required this.survey,
    required this.selection,
    required this.settings,
    required this.height,
    required this.onClear,
  });

  final Survey survey;
  final MapSelection selection;
  final ReportChartSettings settings;
  final double height;
  final VoidCallback onClear;

  MeanProfile get _mean =>
      MeanProfile([for (final point in survey.points) point.profile]);

  SamplePoint _point(String id) =>
      survey.points.firstWhere((point) => point.id == id);

  Profile _profileOf(MapTarget target) => switch (target) {
    PointTarget(:final pointId) => _point(pointId).profile,
    MeanTarget() => _mean,
  };

  String _nameOf(MapTarget target) => switch (target) {
    PointTarget(:final pointId) => pointLabel(_point(pointId).number),
    MeanTarget() => 'MÉDIA',
  };

  String _subtitleOf(MapTarget target) => switch (target) {
    PointTarget(:final pointId) => _pointSubtitle(_point(pointId)),
    MeanTarget() => 'Média dos ${survey.points.length} pontos',
  };

  static String _pointSubtitle(SamplePoint point) => [
    '${point.date.dayAndMonth}, ${clockTime(point.finishedAt)}',
    if (point.location == null) 'sem GPS',
  ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final (title, subtitle, subject) = switch (selection) {
      SingleSelection(:final target) => (
        _nameOf(target),
        _subtitleOf(target),
        SingleSubject(_profileOf(target)) as ReportSubject,
      ),
      ComparedSelection(:final targets) => (
        'VÁRIOS',
        'Comparando ${targets.length} pontos',
        ComparisonSubject([
          for (final (index, target) in targets.indexed)
            ComparedProfile(
              name: _nameOf(target),
              profile: _profileOf(target),
              color: comparisonPalette[index],
            ),
        ]),
      ),
    };
    final extent = reportExtentCm([
      for (final point in survey.points) point.profile,
    ]);
    ChartHeader header({List<Widget> actions = const []}) => ChartHeader(
      title: title,
      subtitle: subtitle,
      peak: settings.showPeak ? _peakOf(subject) : null,
      actions: actions,
    );
    SceneBuilder sceneBuilder() =>
        (size, {window, tipDepthCm}) => buildReportScene(
          subject: subject,
          settings: settings,
          extentCm: extent,
          size: size,
          measure: measureText,
          window: window,
          tipDepthCm: tipDepthCm,
        );
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          header(
            actions: [
              ...switch (selection) {
                ComparedSelection() => [
                  AppButton(
                    text: 'Limpar',
                    label: 'Limpar comparação',
                    tone: ButtonTone.outline,
                    height: 32,
                    radius: 16,
                    fontSize: 12,
                    onPressed: onClear,
                  ),
                ],
                SingleSelection() => const <Widget>[],
              },
              AppIconButton(
                icon: AppIcon.settings,
                label: 'Configurar gráfico',
                onPressed: () => showChartSettings(context),
              ),
            ],
          ),
          ChartPreview(
            height: height,
            buildScene: sceneBuilder(),
            description: _describe(title, subject),
            onOpen: () => showChartFullscreen(
              context,
              label: 'Gráfico em tela cheia',
              header: header(),
              buildScene: sceneBuilder(),
              extentCm: extent,
              minimumSpanCm: reportMinimumSpanCm,
            ),
          ),
        ],
      ),
    );
  }

  ({String text, SoilClass soilClass})? _peakOf(ReportSubject subject) {
    switch (subject) {
      case ComparisonSubject():
        return null;
      case SingleSubject(:final profile):
        final peak = peakOf(
          layersOf(profile, thicknessCm: settings.layerCm.toDouble()),
        );
        return peak == null
            ? null
            : (
                text:
                    '${megapascals(peak.megapascals)} · '
                    '${depthRange(peak.fromCm, peak.toCm)}',
                soilClass: classify(peak.megapascals),
              );
    }
  }

  String _describe(String title, ReportSubject subject) => switch (subject) {
    SingleSubject(:final profile) =>
      '$title. ${describeLayers(layersOf(profile, thicknessCm: settings.layerCm.toDouble()))}',
    ComparisonSubject(:final profiles) =>
      'Comparação entre ${[for (final item in profiles) item.name].join(', ')}.',
  };
}
