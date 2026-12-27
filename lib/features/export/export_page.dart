import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scope.dart';
import '../../app/page_frame.dart';
import '../../app/routes.dart';
import '../../core/format.dart';
import '../../core/local_date.dart';
import '../../design_system/art/icons.dart';
import '../../design_system/buttons.dart';
import '../../design_system/overlays.dart';
import '../../design_system/pressable.dart';
import '../../design_system/selection.dart';
import '../../design_system/surfaces.dart';
import '../../design_system/tokens.dart';
import '../../domain/export_table.dart';
import '../../services/file_exporter.dart';
import 'drive_section.dart';
import 'export_view.dart';

/// Leva os dados para fora do app.
final class ExportPage extends StatefulWidget {
  const ExportPage({super.key});

  @override
  State<ExportPage> createState() => _ExportPageState();
}

final class _ExportPageState extends State<ExportPage> {
  ExportDestination _destination = ExportDestination.csv;
  ScopeChoice _choice = ScopeChoice.single;
  ExportOptions _options = const ExportOptions();
  String? _account;
  bool _busy = false;

  Future<void> _exportCsv(ExportScope scope) async {
    final services = context.services;
    final files = exportFiles(
      scope,
      _options,
      today: LocalDate.of(services.clock()),
    );
    final outcome = await services.exporter.export(files);
    if (!mounted) return;
    switch (outcome) {
      case ExportOutcome.shared || ExportOutcome.downloaded:
        showToast(
          context,
          title: files.first.name,
          message: 'Pronto para WhatsApp, e-mail ou Drive',
        );
      case ExportOutcome.cancelled:
        break;
      case ExportOutcome.failed:
        showToast(
          context,
          title: 'Não foi possível gerar o arquivo',
          message: 'Seus dados continuam salvos. Tente de novo.',
          success: false,
        );
    }
  }

  void _selectDestination(ExportDestination destination) {
    setState(() => _destination = destination);
    switch (destination) {
      case ExportDestination.drive:
        // Uma falha aqui é explicada quando o usuário tentar entrar.
        context.services.drive!.prepare().ignore();
      case ExportDestination.csv ||
          ExportDestination.pdf ||
          ExportDestination.stolfSheet:
        break;
    }
  }

  Future<void> _connect() async {
    final account = await context.services.drive!.connect();
    if (mounted) setState(() => _account = account);
  }

  Future<void> _sendToDrive(
    ExportScope scope,
    List<FieldSurvey> surveys,
  ) async {
    final folder = context.appState.settings.driveFolder;
    final documents = driveDocuments(scope, surveys, _options);
    if (_account == null) await _connect();
    if (!mounted) return;
    await context.services.drive!.upload(documents, folderName: folder);
    if (!mounted) return;
    showToast(
      context,
      title: driveResultTitle(documents),
      message: 'Salvo em Meu Drive / $folder',
    );
  }

  /// Roda uma tarefa do Drive por vez e explica a falha.
  Future<void> _driveTask(Future<void> Function() task) async {
    setState(() => _busy = true);
    try {
      await task();
    } on Object {
      if (mounted) {
        showToast(
          context,
          title: 'Não foi possível acessar o Google Drive',
          message: 'Verifique a internet e a permissão da conta.',
          success: false,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.appState;
    final surveys = exportableSurveys(state);
    final single = suggestedSurvey(surveys, state.currentField.id);
    if (single == null) return const _NothingToExport();

    final scope = switch (_choice) {
      ScopeChoice.single => SingleSurveyScope(single),
      ScopeChoice.all => AllSurveysScope(surveys),
    };
    final driveEnabled = context.services.drive != null;
    return PageFrame(
      footer: switch (_destination) {
        ExportDestination.csv ||
        ExportDestination.pdf ||
        ExportDestination.stolfSheet => AppButton(
          text: 'Exportar e compartilhar',
          icon: AppIcon.export,
          tone: ButtonTone.bright,
          height: 56,
          radius: 18,
          fontSize: 16,
          onPressed: () => _exportCsv(scope),
        ),
        ExportDestination.drive => AppButton(
          text: switch ((_busy, _account)) {
            (true, _) => 'Enviando…',
            (false, null) => 'Entrar e enviar para o Drive',
            (false, _) => 'Enviar para o Google Drive',
          },
          icon: AppIcon.export,
          tone: ButtonTone.bright,
          height: 56,
          radius: 18,
          fontSize: 16,
          onPressed: _busy
              ? null
              : () => _driveTask(() => _sendToDrive(scope, surveys)),
        ),
      },
      children: [
        const PageHeader(
          title: 'Exportar',
          subtitle: 'Leve os dados para a planilha',
        ),
        _Destinations(
          selected: _destination,
          driveEnabled: driveEnabled,
          onSelected: _selectDestination,
        ),
        const SectionLabel('O que exportar'),
        _ScopeCard(
          title: singleScopeTitle(
            single,
            today: LocalDate.of(context.services.clock()),
          ),
          subtitle: singleScopeSubtitle(single),
          selected: _choice == ScopeChoice.single,
          onPressed: () => setState(() => _choice = ScopeChoice.single),
        ),
        _ScopeCard(
          title: 'Todas as coletas',
          subtitle: allScopeSubtitle(surveys),
          selected: _choice == ScopeChoice.all,
          onPressed: () => setState(() => _choice = ScopeChoice.all),
        ),
        const SectionLabel('Incluir'),
        _IncludeOptions(
          options: _options,
          onChanged: (value) => setState(() => _options = value),
        ),
        switch (_destination) {
          ExportDestination.csv ||
          ExportDestination.pdf ||
          ExportDestination.stolfSheet => _CsvSection(
            table: resultsTable(scope, _options),
            rawReadings: _options.rawReadings,
          ),
          ExportDestination.drive => DriveSection(
            documents: driveDocuments(scope, surveys, _options),
            folder: state.settings.driveFolder,
            account: _account,
            busy: _busy,
            onConnect: () => _driveTask(_connect),
            onDisconnect: () => _driveTask(() async {
              await context.services.drive!.disconnect();
              if (mounted) setState(() => _account = null);
            }),
          ),
        },
      ],
    );
  }
}

final class _Destinations extends StatelessWidget {
  const _Destinations({
    required this.selected,
    required this.driveEnabled,
    required this.onSelected,
  });

  final ExportDestination selected;
  final bool driveEnabled;
  final ValueChanged<ExportDestination> onSelected;

  @override
  Widget build(BuildContext context) {
    Widget option(ExportDestination destination) {
      final (label, available) = switch (destination) {
        ExportDestination.csv => ('Arquivo CSV', true),
        ExportDestination.drive => ('Google Drive', driveEnabled),
        ExportDestination.pdf => ('Arquivo PDF', false),
        ExportDestination.stolfSheet => ('Planilha Stolf', false),
      };
      return Expanded(
        child: available
            ? _availableOption(destination, label)
            : _SoonOption(label),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE6EBDD),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        spacing: 4,
        children: [
          for (final pair in const [
            (ExportDestination.csv, ExportDestination.drive),
            (ExportDestination.pdf, ExportDestination.stolfSheet),
          ])
            Row(spacing: 4, children: [option(pair.$1), option(pair.$2)]),
        ],
      ),
    );
  }

  Widget _availableOption(ExportDestination destination, String label) =>
      Pressable(
        role: PressRole.radio,
        selected: destination == selected,
        label: label,
        radius: 10,
        onPressed: () => onSelected(destination),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: destination == selected ? raisedDecoration : null,
          child: Text(label, style: appText(13, weight: FontWeight.w800)),
        ),
      );
}

final class _SoonOption extends StatelessWidget {
  const _SoonOption(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: false,
    label: '$label, em breve',
    excludeSemantics: true,
    child: DashedBox(
      radius: 10,
      strokeWidth: 1,
      child: SizedBox(
        height: 40,
        child: Center(
          child: Text.rich(
            TextSpan(
              text: label,
              style: appText(
                13,
                weight: FontWeight.w800,
                color: AppColors.textFaint,
              ),
              children: [
                TextSpan(
                  text: '  em breve',
                  style: appText(
                    10,
                    weight: FontWeight.w700,
                    color: AppColors.textFaint,
                  ),
                ),
              ],
            ),
            maxLines: 1,
          ),
        ),
      ),
    ),
  );
}

final class _ScopeCard extends StatelessWidget {
  const _ScopeCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => RadioCard(
    selected: selected,
    onPressed: onPressed,
    label: '$title. $subtitle',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: appText(15, weight: FontWeight.w700),
        ),
        Text(subtitle, style: appText(12, color: AppColors.textMuted)),
      ],
    ),
  );
}

final class _IncludeOptions extends StatelessWidget {
  const _IncludeOptions({required this.options, required this.onChanged});

  final ExportOptions options;
  final ValueChanged<ExportOptions> onChanged;

  @override
  Widget build(BuildContext context) => RowGroup(
    filled: true,
    children: [
      ToggleRow(
        height: 50,
        label: 'Resistência por camada de 5 cm',
        value: options.layers,
        onChanged: (value) => onChanged(options.copyWith(layers: value)),
      ),
      ToggleRow(
        height: 50,
        label: 'Coordenadas GPS',
        value: options.gps,
        onChanged: (value) => onChanged(options.copyWith(gps: value)),
      ),
      ToggleRow(
        height: 50,
        label: 'Leituras brutas (golpe e profundidade)',
        value: options.rawReadings,
        onChanged: (value) => onChanged(options.copyWith(rawReadings: value)),
      ),
    ],
  );
}

final class _CsvSection extends StatelessWidget {
  const _CsvSection({required this.table, required this.rawReadings});

  final ExportTable table;
  final bool rawReadings;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Row(
        children: [
          const Expanded(child: SectionLabel('Prévia do CSV')),
          Text(
            counted(table.rows.length, 'linha', 'linhas'),
            style: appText(
              12,
              weight: FontWeight.w700,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.mata,
          borderRadius: BorderRadius.circular(14),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Text(
            csvPreview(table),
            style: appText(
              10,
              color: const Color(0xFFDDEBD0),
              height: 1.6,
            ).copyWith(fontFamily: monoFontFamily),
          ),
        ),
      ),
      Text(
        rawReadings
            ? 'Também gera leituras_brutas.csv com cada golpe e a profundidade '
                  'lida.'
            : 'Separador vírgula, decimal com ponto, UTF-8.',
        style: appText(12, color: AppColors.textMuted),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.mata,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'CSV',
              style: appText(
                12,
                weight: FontWeight.w800,
                color: AppColors.surface,
              ),
            ),
          ),
          for (final format in const ['XLSX', 'KMZ'])
            DashedBox(
              radius: 10,
              strokeWidth: 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                child: Text(
                  '$format em breve',
                  style: appText(
                    12,
                    weight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
        ],
      ),
    ],
  );
}

final class _NothingToExport extends StatelessWidget {
  const _NothingToExport();

  @override
  Widget build(BuildContext context) => PageFrame(
    children: [
      const PageHeader(
        title: 'Exportar',
        subtitle: 'Leve os dados para a planilha',
      ),
      AppCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              'Ainda não há dados para exportar',
              textAlign: TextAlign.center,
              style: appText(18, weight: FontWeight.w800),
            ),
            Text(
              'Conclua um ponto na tela de coleta. Depois, a planilha com as '
              'resistências sai daqui.',
              textAlign: TextAlign.center,
              style: appText(14, color: AppColors.textMuted, height: 1.4),
            ),
            AppButton(
              text: 'Coletar primeiro ponto',
              onPressed: () => context.go(Routes.collect),
            ),
          ],
        ),
      ),
    ],
  );
}
