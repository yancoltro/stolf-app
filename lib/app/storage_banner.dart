import 'package:flutter/widgets.dart';

import '../design_system/buttons.dart';
import '../design_system/tokens.dart';
import '../state/state_persister.dart';
import 'app_scope.dart';

/// Aviso fixo quando os dados correm risco de não ser gravados.
final class StorageBanner extends StatelessWidget {
  const StorageBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    return switch (services.storage) {
      StorageHealth.unavailable => const _Banner(
        'Este navegador não permite guardar dados. O que você coletar some ao '
        'fechar a página: exporte antes de sair.',
      ),
      StorageHealth.unreadable => const _Banner(
        'Não foi possível abrir os dados salvos. Eles não foram apagados, mas '
        'as coletas novas não serão guardadas: exporte antes de sair.',
      ),
      StorageHealth.ready => ValueListenableBuilder(
        valueListenable: services.persister.status,
        builder: (context, status, _) => switch (status) {
          SaveStatus.failed => _Banner(
            'A última mudança não foi gravada. Verifique o espaço livre do '
            'aparelho.',
            onRetry: services.persister.retry,
          ),
          SaveStatus.saved || SaveStatus.saving => const SizedBox.shrink(),
        },
      ),
    };
  }
}

final class _Banner extends StatelessWidget {
  const _Banner(this.message, {this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    container: true,
    child: Container(
      color: AppColors.warning,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Text(
              message,
              style: appText(
                13,
                weight: FontWeight.w600,
                color: AppColors.surface,
              ),
            ),
          ),
          if (onRetry case final onRetry?)
            AppButton(
              text: 'Tentar de novo',
              tone: ButtonTone.outline,
              height: 40,
              radius: 12,
              fontSize: 13,
              onPressed: onRetry,
            ),
        ],
      ),
    ),
  );
}
