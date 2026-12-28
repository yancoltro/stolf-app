import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scope.dart';
import '../../app/page_frame.dart';
import '../../app/routes.dart';
import '../../app/tab_pages.dart';
import '../../core/format.dart';
import '../../design_system/art/icons.dart';
import '../../design_system/buttons.dart';
import '../../design_system/info_button.dart';
import '../../design_system/pressable.dart';
import '../../design_system/surfaces.dart';
import '../../design_system/swipe_actions.dart';
import '../../design_system/tokens.dart';
import '../../domain/examples.dart';
import '../../domain/soil_class.dart';
import '../../domain/survey.dart';
import '../../state/app_event.dart';
import 'field_actions.dart';
import 'soil_legend.dart';

/// Lista de talhões com o resumo da coleta mais recente.
final class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.appState;
    final summaries = summarizeFields(state.fields, state.points);
    if (summaries.isEmpty) return const _EmptyReports();
    final pointCount = summaries.fold(0, (sum, item) => sum + item.pointCount);
    return PageFrame(
      maxWidth: 960,
      children: [
        PageHeader(
          title: 'Relatórios',
          subtitle:
              '${counted(summaries.length, 'talhão', 'talhões')} · '
              '${counted(pointCount, 'ponto', 'pontos')}',
          info: const InfoButton(
            label: 'Sobre os talhões',
            title: 'Talhões',
            paragraphs: [
              'Os talhões são criados na tela de coleta.',
              'Sem nome, o app numera sozinho: Talhão\u00A01, Talhão\u00A02…',
              'Deslize um talhão para a direita para editar o nome, ou para a '
                  'esquerda para excluir.',
            ],
          ),
        ),
        const SoilClassKey(),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 12.0;
            final columns = constraints.maxWidth >= 680 && !isUpright(context)
                ? 2
                : 1;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final summary in summaries)
                  SizedBox(
                    key: ValueKey(summary.field.id),
                    width: width,
                    child: _SwipeableField(summary),
                  ),
              ],
            );
          },
        ),
        if (state.hasExamples)
          AppButton(
            text: 'Remover exemplos',
            tone: ButtonTone.outline,
            height: 44,
            fontSize: 13,
            onPressed: () => context.dispatch(const ExamplesRemoved()),
          ),
      ],
    );
  }
}

/// Deslizar para a direita edita, e para a esquerda exclui. O arraste que
/// começa aqui é do talhão, e não da troca de abas.
final class _SwipeableField extends StatelessWidget {
  const _SwipeableField(this.summary);

  final FieldSummary summary;

  @override
  Widget build(BuildContext context) => TabSwipeBarrier(
    child: SwipeActions(
      radius: 18,
      onRight: SwipeAction(
        text: 'Editar',
        label: 'Editar ${summary.field.name}',
        icon: AppIcon.edit,
        color: AppColors.folha,
        onTriggered: () => showRenameField(context, summary.field),
      ),
      onLeft: SwipeAction(
        text: 'Excluir',
        label: 'Excluir ${summary.field.name}',
        icon: AppIcon.trash,
        color: AppColors.warning,
        onTriggered: () => showDeleteField(context, summary),
      ),
      child: _FieldCard(summary),
    ),
  );
}

final class _FieldCard extends StatelessWidget {
  const _FieldCard(this.summary);

  final FieldSummary summary;

  @override
  Widget build(BuildContext context) {
    final details = [
      summary.latest.date.full,
      counted(summary.surveyCount, 'coleta', 'coletas'),
      counted(summary.pointCount, 'ponto', 'pontos'),
    ].join(' · ');
    final critical = summary.tally.critical;
    final note = critical == 0
        ? 'Nenhum ponto acima de 2 MPa'
        : '$critical de ${counted(summary.tally.total, 'ponto', 'pontos')} '
              'acima de 2 MPa';
    // Com várias coletas, a barra e a nota são só da mais recente.
    final scopedNote = summary.surveyCount > 1 ? 'Última coleta: $note' : note;
    return Pressable(
      radius: 18,
      label: '${summary.field.name}. $details. $scopedNote',
      onPressed: () => context.go(Routes.fieldReport(summary.field.id)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderSoft, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Row(
              spacing: 10,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.leafTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const AppIconView(
                    AppIcon.layers,
                    color: AppColors.folha,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        summary.field.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: appText(16, weight: FontWeight.w700),
                      ),
                      Text(
                        details,
                        style: appText(12, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                const AppIconView(
                  AppIcon.chevronRight,
                  size: 18,
                  color: AppColors.textMuted,
                  weight: 2.4,
                ),
              ],
            ),
            _ClassBar(summary.tally),
            Text(scopedNote, style: appText(12, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

/// Proporção de pontos em cada classe.
final class _ClassBar extends StatelessWidget {
  const _ClassBar(this.tally);

  final ClassTally tally;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(5),
    child: SizedBox(
      height: 10,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 2,
        children: [
          for (final soilClass in SoilClass.values)
            if (tally[soilClass] > 0)
              Expanded(
                flex: tally[soilClass],
                child: ColoredBox(color: soilClass.color),
              ),
        ],
      ),
    ),
  );
}

final class _EmptyReports extends StatelessWidget {
  const _EmptyReports();

  @override
  Widget build(BuildContext context) => PageFrame(
    children: [
      const PageHeader(title: 'Relatórios', subtitle: 'Nenhum ponto coletado'),
      AppCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              'Os relatórios aparecem aqui',
              textAlign: TextAlign.center,
              style: appText(18, weight: FontWeight.w800),
            ),
            Text(
              'Conclua um ponto na tela de coleta para ver o mapa e o gráfico '
              'de resistência do talhão.',
              textAlign: TextAlign.center,
              style: appText(14, color: AppColors.textMuted, height: 1.4),
            ),
            AppButton(
              text: 'Coletar primeiro ponto',
              onPressed: () => context.go(Routes.collect),
            ),
            AppButton(
              text: 'Ver com dados de exemplo',
              tone: ButtonTone.outline,
              onPressed: () {
                final examples = exampleData();
                context.dispatch(
                  ExamplesLoaded(
                    fields: examples.fields,
                    points: examples.points,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    ],
  );
}
