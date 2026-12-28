import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/format.dart';
import '../../core/local_date.dart';
import '../../design_system/buttons.dart';
import '../../design_system/fields.dart';
import '../../design_system/info_button.dart';
import '../../design_system/overlays.dart';
import '../../design_system/selection.dart';
import '../../design_system/tokens.dart';
import '../../domain/survey.dart';
import '../../state/app_event.dart';
import '../fields/swipeable_field.dart';

Future<void> showFieldSheet(BuildContext context) => showAppSheet<void>(
  context,
  label: 'Escolher talhão',
  builder: (_) => const _FieldSheet(),
);

/// Escolha ou criação do talhão da coleta.
final class _FieldSheet extends StatefulWidget {
  const _FieldSheet();

  @override
  State<_FieldSheet> createState() => _FieldSheetState();
}

final class _FieldSheetState extends State<_FieldSheet> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _select(String fieldId) {
    context.dispatch(FieldSelected(fieldId));
    Navigator.of(context).pop();
  }

  void _create() {
    final services = context.services;
    context.dispatch(
      FieldCreated(
        fieldId: services.newId(),
        name: _name.text,
        createdAt: services.clock(),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.appState;
    final fields = state.fields.where((field) => !field.isExample).toList();
    final today = LocalDate.of(context.services.clock());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Row(
              spacing: 2,
              children: [
                Flexible(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Onde você está coletando?',
                      style: appText(20, weight: FontWeight.w800),
                    ),
                  ),
                ),
                const InfoButton(
                  label: 'Sobre os talhões',
                  title: 'Talhões',
                  paragraphs: [fieldSwipeHint],
                ),
              ],
            ),
            Text(
              'Data da coleta: hoje, ${today.full}',
              style: appText(12, color: AppColors.textMuted),
            ),
          ],
        ),
        for (final field in fields)
          SwipeableField(
            key: ValueKey(field.id),
            field: field,
            radius: _FieldOption.radius,
            child: _FieldOption(
              field: field,
              pointCount: pointsOfField(state.points, field.id).length,
              selected: field.id == state.currentField.id,
              onPressed: () => _select(field.id),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: 8,
          children: [
            Expanded(
              child: AppTextField(
                controller: _name,
                label: 'Ou crie um novo talhão',
                placeholder: automaticFieldName(state.fields),
                onSubmitted: (_) => _create(),
              ),
            ),
            AppButton(
              text: 'Criar',
              height: 48,
              radius: 14,
              fontSize: 14,
              padding: 16,
              onPressed: _create,
            ),
          ],
        ),
      ],
    );
  }
}

final class _FieldOption extends StatelessWidget {
  const _FieldOption({
    required this.field,
    required this.pointCount,
    required this.selected,
    required this.onPressed,
  });

  static const radius = 14.0;

  final Field field;
  final int pointCount;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final info = pointCount == 0
        ? 'novo'
        : counted(pointCount, 'ponto', 'pontos');
    return RadioCard(
      selected: selected,
      onPressed: onPressed,
      label: '${field.name}, $info',
      minHeight: 48,
      radius: radius,
      trailing: Text(
        info,
        style: appText(12, weight: FontWeight.w600, color: AppColors.textMuted),
      ),
      child: Text(field.name, style: appText(15, weight: FontWeight.w700)),
    );
  }
}
