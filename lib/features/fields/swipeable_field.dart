import 'package:flutter/widgets.dart';

import '../../design_system/art/icons.dart';
import '../../design_system/swipe_actions.dart';
import '../../design_system/tokens.dart';
import '../../domain/survey.dart';
import 'field_actions.dart';

/// Explicação do gesto de [SwipeableField], para o "i" de cada tela.
const fieldSwipeHint =
    'Deslize um talhão para a direita para editar o nome, ou para a esquerda '
    'para excluir.';

/// Talhão de uma lista: deslizar para a direita edita, e para a esquerda
/// exclui.
final class SwipeableField extends StatelessWidget {
  const SwipeableField({
    required this.field,
    required this.radius,
    required this.child,
    this.onDeleted,
    super.key,
  });

  final Field field;
  final double radius;
  final Widget child;

  /// Chamado depois de confirmar a exclusão.
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context) => SwipeActions(
    radius: radius,
    onRight: SwipeAction(
      text: 'Editar',
      label: 'Editar ${field.name}',
      icon: AppIcon.edit,
      color: AppColors.folha,
      onTriggered: () => showRenameField(context, field),
    ),
    onLeft: SwipeAction(
      text: 'Excluir',
      label: 'Excluir ${field.name}',
      icon: AppIcon.trash,
      color: AppColors.warning,
      onTriggered: () => showDeleteField(context, field, onDeleted: onDeleted),
    ),
    child: child,
  );
}
