import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scope.dart';
import '../../app/routes.dart';
import '../../core/format.dart';
import '../../core/local_date.dart';
import '../../design_system/art/icons.dart';
import '../../design_system/buttons.dart';
import '../../design_system/pressable.dart';
import '../../design_system/tokens.dart';
import '../../domain/survey.dart';
import '../../services/location_service.dart';
import '../../state/app_event.dart';
import '../../state/app_state.dart';
import 'field_sheet.dart';
import 'gps_chip.dart';
import 'live_profile_card.dart';
import 'register_button.dart';
import 'register_view.dart';
import 'rod_card.dart';

/// Altura a partir da qual cabe a haste no tamanho do design.
const _roomyHeight = 700.0;

final class CollectPage extends StatefulWidget {
  const CollectPage({super.key});

  @override
  State<CollectPage> createState() => _CollectPageState();
}

final class _CollectPageState extends State<CollectPage> {
  @override
  void initState() {
    super.initState();
    context.services.location.start();
  }

  void _register() {
    HapticFeedback.mediumImpact();
    context.dispatch(const ReadingRegistered());
  }

  void _finish() {
    final services = context.services;
    // O som acompanha a animação do golpe.
    if (!MediaQuery.disableAnimationsOf(context)) {
      services.sound.playImpact();
    }
    context.dispatch(
      PointFinished(
        pointId: services.newId(),
        finishedAt: services.clock(),
        location: fixOf(services.location.status.value),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.appState;
    // Com o resumo aberto, a tela atrás continua mostrando o ponto salvo.
    final (draft, number) = switch (state.stage) {
      final Collecting draft => (
        draft,
        nextPointNumber(
          state.points,
          state.currentField.id,
          LocalDate.of(context.services.clock()),
        ),
      ),
      PointSaved(:final pointId) => _savedDraft(state, pointId),
    };
    final controls = [
      _Header(number: number, equipmentName: state.activeEquipment.name),
      _FieldButton(field: state.currentField),
    ];
    final register = RegisterButton(
      view: registerViewOf(draft),
      onRegister: _register,
    );
    LiveProfileCard profile(double height) => LiveProfileCard(
      draft: draft,
      equipment: state.activeEquipment,
      settings: state.settings.liveChart,
      chartHeight: height,
    );
    final actions = _Actions(draft: draft, onFinish: _finish);

    return LayoutBuilder(
      builder: (context, constraints) {
        final rod = RodCard(
          draft: draft,
          height: constraints.maxHeight >= _roomyHeight ? 200 : 168,
        );
        return constraints.maxWidth >= 720 && !isUpright(context)
            ? _WideLayout(
                controls: [...controls, rod, register, actions],
                profile: profile(_wideChartHeight(constraints)),
              )
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 12,
                        children: [
                          ...controls,
                          rod,
                          register,
                          profile(_stackedChartHeight(constraints)),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: actions,
                  ),
                ],
              );
      },
    );
  }

  /// No celular, o gráfico tem a altura do design. No tablet em pé, ele ocupa
  /// o que sobra debaixo dos controles.
  static double _stackedChartHeight(BoxConstraints constraints) =>
      constraints.maxWidth >= 600
      ? ((constraints.maxHeight - 610) / 1.5).clamp(162, 500)
      : 162;

  /// O gráfico ocupa a altura disponível ao lado dos controles.
  static double _wideChartHeight(BoxConstraints constraints) =>
      ((constraints.maxHeight - 120) / 1.5).clamp(200, 460);

  static (Collecting, int) _savedDraft(AppState state, String pointId) {
    final point = state.points.where((p) => p.id == pointId).firstOrNull;
    return point == null
        ? (const Collecting(), 1)
        : (
            Collecting(readings: point.readings, depthCm: point.maxDepthCm),
            point.number,
          );
  }
}

final class _WideLayout extends StatelessWidget {
  const _WideLayout({required this.controls, required this.profile});

  final List<Widget> controls;
  final Widget profile;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(24),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 24,
          children: [
            SizedBox(
              width: 360,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: controls,
              ),
            ),
            Expanded(child: profile),
          ],
        ),
      ),
    ),
  );
}

final class _Header extends StatelessWidget {
  const _Header({required this.number, required this.equipmentName});

  final int number;
  final String equipmentName;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: 8,
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(
            'Novo ponto',
            style: appText(
              13,
              weight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          Semantics(
            header: true,
            child: Text(
              pointLabel(number),
              style: appText(
                34,
                weight: FontWeight.w800,
                spacing: -0.5,
                height: 1,
              ),
            ),
          ),
        ],
      ),
      Expanded(
        child: Wrap(
          alignment: WrapAlignment.end,
          spacing: 6,
          runSpacing: 6,
          children: [
            const GpsChip(),
            Pressable(
              radius: 16,
              label: 'Equipamento: $equipmentName',
              onPressed: () => context.go(Routes.equipment),
              child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 110),
                      child: Text(
                        equipmentName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: appText(12, weight: FontWeight.w700),
                      ),
                    ),
                    const AppIconView(
                      AppIcon.chevronRight,
                      size: 12,
                      weight: 2.5,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

final class _FieldButton extends StatelessWidget {
  const _FieldButton({required this.field});

  final Field field;

  @override
  Widget build(BuildContext context) {
    final today = LocalDate.of(context.services.clock());
    return Pressable(
      label: 'Trocar talhão. Atual: ${field.name}, coleta de ${today.full}',
      onPressed: () => showFieldSheet(context),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border, width: 1.5),
        ),
        child: Row(
          spacing: 10,
          children: [
            const AppIconView(AppIcon.layers, size: 20, color: AppColors.folha),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    field.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: appText(14, weight: FontWeight.w700),
                  ),
                  Text(
                    'Coleta de ${today.full}',
                    style: appText(11, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            Text(
              'Trocar',
              style: appText(
                13,
                weight: FontWeight.w800,
                color: AppColors.folha,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _Actions extends StatelessWidget {
  const _Actions({required this.draft, required this.onFinish});

  final Collecting draft;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      Expanded(
        flex: 3,
        child: AppButton(
          text: 'Desfazer',
          label: 'Desfazer última leitura',
          icon: AppIcon.undo,
          tone: ButtonTone.outline,
          height: 50,
          padding: 6,
          onPressed: draft.readings.isEmpty
              ? null
              : () => context.dispatch(const LastReadingUndone()),
        ),
      ),
      Expanded(
        flex: 5,
        child: AppButton(
          text: 'Concluir ponto',
          icon: AppIcon.check,
          tone: ButtonTone.bright,
          height: 50,
          onPressed: draft.canFinish ? onFinish : null,
        ),
      ),
    ],
  );
}
