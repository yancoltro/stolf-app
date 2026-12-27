import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/format.dart';
import '../../design_system/art/icons.dart';
import '../../design_system/buttons.dart';
import '../../design_system/fields.dart';
import '../../design_system/overlays.dart';
import '../../design_system/pressable.dart';
import '../../design_system/selection.dart';
import '../../design_system/surfaces.dart';
import '../../design_system/tokens.dart';
import '../../domain/sheet_document.dart';
import '../../state/app_event.dart';
import '../../state/settings.dart';

/// Conta, pasta e planilhas do envio ao Google Drive.
final class DriveSection extends StatelessWidget {
  const DriveSection({
    required this.documents,
    required this.folder,
    required this.account,
    required this.busy,
    required this.onConnect,
    required this.onDisconnect,
    super.key,
  });

  final List<SheetDocument> documents;
  final String folder;

  /// E-mail conectado, ou `null` antes de entrar.
  final String? account;
  final bool busy;
  final VoidCallback onConnect;
  final VoidCallback onDisconnect;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      const SectionLabel('Google Drive'),
      RowGroup(
        filled: true,
        children: [
          _DriveRow(
            icon: AppIcon.drive,
            title: account == null
                ? 'Nenhuma conta conectada'
                : 'Conta Google conectada',
            subtitle: account ?? 'Entre para enviar as planilhas',
            action: AppButton(
              text: account == null ? 'Entrar com Google' : 'Trocar',
              label: account == null ? null : 'Trocar conta Google',
              tone: account == null ? ButtonTone.dark : ButtonTone.outline,
              height: 40,
              radius: 12,
              fontSize: 13,
              onPressed: busy
                  ? null
                  : account == null
                  ? onConnect
                  : onDisconnect,
            ),
          ),
          Pressable(
            label: 'Trocar pasta de destino. Atual: Meu Drive / $folder',
            radius: 8,
            onPressed: () => showAppSheet<void>(
              context,
              label: 'Escolher pasta',
              builder: (_) => const _FolderSheet(),
            ),
            child: _DriveRow(
              icon: AppIcon.folder,
              title: 'Meu Drive / $folder',
              subtitle: folder == defaultDriveFolder
                  ? 'Pasta padrão'
                  : 'Pasta escolhida',
              action: Text(
                'Trocar',
                style: appText(
                  13,
                  weight: FontWeight.w800,
                  color: AppColors.folha,
                ),
              ),
            ),
          ),
        ],
      ),
      _SheetTree(documents),
    ],
  );
}

final class _DriveRow extends StatelessWidget {
  const _DriveRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.action,
  });

  final AppIcon icon;
  final String title;
  final String subtitle;
  final Widget action;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 56),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    child: Row(
      spacing: 12,
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.hairline,
            shape: BoxShape.circle,
          ),
          child: AppIconView(icon, size: 18, color: AppColors.folha),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: appText(14, weight: FontWeight.w700),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: appText(12, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        action,
      ],
    ),
  );
}

/// Prévia do que será criado no Drive.
final class _SheetTree extends StatelessWidget {
  const _SheetTree(this.documents);

  static const _visibleTabs = 3;

  final List<SheetDocument> documents;

  @override
  Widget build(BuildContext context) {
    final sample = documents.first;
    final hiddenTabs =
        documents.fold(0, (sum, document) => sum + document.tabs.length) -
        sample.tabs.take(_visibleTabs).length;
    return AppCard(
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text(
            documents.length == 1
                ? 'Será criado ou atualizado no Drive:'
                : '${documents.length} planilhas, uma por talhão, por exemplo:',
            style: appText(
              12,
              weight: FontWeight.w700,
              color: AppColors.textMuted,
            ),
          ),
          Row(
            spacing: 8,
            children: [
              const AppIconView(
                AppIcon.sheet,
                size: 18,
                color: AppColors.folha,
              ),
              Expanded(
                child: Text(
                  '${sample.title} (planilha)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: appText(14, weight: FontWeight.w800),
                ),
              ),
            ],
          ),
          for (final tab in sample.tabs.take(_visibleTabs))
            Padding(
              padding: const EdgeInsets.only(left: 26),
              child: Row(
                spacing: 8,
                children: [
                  Text(
                    'aba',
                    style: appText(
                      11,
                      weight: FontWeight.w800,
                      color: AppColors.folha,
                    ),
                  ),
                  Text(tab.title, style: appText(13)),
                  Text(
                    counted(tab.pointCount, 'ponto', 'pontos'),
                    style: appText(11, color: AppColors.textFaint),
                  ),
                ],
              ),
            ),
          if (hiddenTabs > 0)
            Padding(
              padding: const EdgeInsets.only(left: 26),
              child: Text(
                '+ ${counted(hiddenTabs, 'aba', 'abas')}'
                '${documents.length > 1 ? ' nos outros talhões' : ''}',
                style: appText(13),
              ),
            ),
        ],
      ),
    );
  }
}

final class _FolderSheet extends StatefulWidget {
  const _FolderSheet();

  @override
  State<_FolderSheet> createState() => _FolderSheetState();
}

final class _FolderSheetState extends State<_FolderSheet> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _choose(String folder) {
    final name = folder.trim();
    if (name.isEmpty) return;
    context.dispatch(
      SettingsChanged(context.appState.settings.copyWith(driveFolder: name)),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final current = context.appState.settings.driveFolder;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        const SheetHeader(title: 'Pasta de destino'),
        RowGroup(
          children: [
            RadioRow(
              title: 'Meu Drive / $defaultDriveFolder',
              subtitle: 'Pasta padrão, criada pelo app',
              selected: current == defaultDriveFolder,
              onPressed: () => _choose(defaultDriveFolder),
            ),
            if (current != defaultDriveFolder)
              RadioRow(
                title: 'Meu Drive / $current',
                subtitle: 'Usada na última exportação',
                selected: true,
                onPressed: () => _choose(current),
              ),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: 8,
          children: [
            Expanded(
              child: AppTextField(
                controller: _name,
                label: 'Ou use outra pasta',
                placeholder: 'Nome da pasta',
                onSubmitted: _choose,
              ),
            ),
            AppButton(
              text: 'Usar',
              height: 48,
              radius: 14,
              fontSize: 14,
              padding: 16,
              onPressed: () => _choose(_name.text),
            ),
          ],
        ),
        Text(
          'O app cria a pasta no seu Drive. Por segurança, ele só acessa os '
          'arquivos e as pastas que ele mesmo criou.',
          style: appText(12, color: AppColors.textMuted),
        ),
      ],
    );
  }
}
