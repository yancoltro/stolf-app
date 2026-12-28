import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/format.dart';
import '../../design_system/buttons.dart';
import '../../design_system/fields.dart';
import '../../design_system/overlays.dart';
import '../../design_system/tokens.dart';
import '../../domain/survey.dart';
import '../../state/app_event.dart';
import '../../state/app_state.dart';

Future<void> showRenameField(BuildContext context, Field field) =>
    showAppSheet<void>(
      context,
      label: 'Editar talhão',
      builder: (_) => _RenameSheet(field),
    );

/// Pede confirmação, porque os pontos só existem neste aparelho.
Future<void> showDeleteField(BuildContext context, FieldSummary summary) async {
  final confirmed = await showAppSheet<bool>(
    context,
    label: 'Excluir talhão',
    builder: (_) => _DeleteSheet(summary),
  );
  if (confirmed != true || !context.mounted) return;
  final services = context.services;
  context.dispatch(
    FieldDeleted(
      fieldId: summary.field.id,
      replacementId: services.newId(),
      deletedAt: services.clock(),
    ),
  );
  showToast(context, title: '${summary.field.name} excluído');
}

final class _RenameSheet extends StatefulWidget {
  const _RenameSheet(this.field);

  final Field field;

  @override
  State<_RenameSheet> createState() => _RenameSheetState();
}

final class _RenameSheetState extends State<_RenameSheet> {
  late final _name = TextEditingController(text: widget.field.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    context.dispatch(FieldRenamed(fieldId: widget.field.id, name: _name.text));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final problem = renameProblem(
      context.appState.fields,
      widget.field,
      _name.text,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        const _SheetTitle('Editar talhão'),
        AppTextField(
          controller: _name,
          label: 'Nome do talhão',
          errorText: switch (problem) {
            RenameProblem.taken => 'Já existe um talhão com esse nome.',
            RenameProblem.blank => 'Digite um nome para o talhão.',
            null => null,
          },
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => problem == null ? _save() : null,
        ),
        _SheetButtons(
          confirm: AppButton(
            text: 'Salvar',
            onPressed: problem == null ? _save : null,
          ),
        ),
      ],
    );
  }
}

final class _DeleteSheet extends StatelessWidget {
  const _DeleteSheet(this.summary);

  final FieldSummary summary;

  @override
  Widget build(BuildContext context) {
    final surveys = counted(summary.surveyCount, 'coleta', 'coletas');
    final points = counted(summary.pointCount, 'ponto', 'pontos');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        _SheetTitle('Excluir ${summary.field.name}?'),
        Text(
          [
            'Isto apaga $surveys e $points deste aparelho, e não dá para '
                'desfazer.',
            if (_hasDraftIn(context.appState, summary.field.id))
              'O ponto em andamento também será apagado.',
          ].join(' '),
          style: appText(14, color: AppColors.textMuted, height: 1.4),
        ),
        _SheetButtons(
          confirm: AppButton(
            text: 'Excluir',
            tone: ButtonTone.danger,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ),
      ],
    );
  }
}

/// Há golpes registrados em um ponto deste talhão que ainda não terminou.
bool _hasDraftIn(AppState state, String fieldId) =>
    state.currentField.id == fieldId &&
    switch (state.stage) {
      Collecting(:final readings) => readings.isNotEmpty,
      PointSaved() => false,
    };

final class _SheetTitle extends StatelessWidget {
  const _SheetTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(text, style: appText(20, weight: FontWeight.w800)),
  );
}

final class _SheetButtons extends StatelessWidget {
  const _SheetButtons({required this.confirm});

  final Widget confirm;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      Expanded(
        child: AppButton(
          text: 'Cancelar',
          tone: ButtonTone.outline,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      Expanded(child: confirm),
    ],
  );
}
