import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/format.dart';
import '../../design_system/buttons.dart';
import '../../design_system/overlays.dart';
import '../../design_system/pressable.dart';
import '../../design_system/tokens.dart';
import '../../services/location_service.dart';

/// Precisão até a qual a posição serve bem para o mapa do talhão.
const goodAccuracyM = 10.0;
const fairAccuracyM = 50.0;

typedef _GpsLook = ({String label, Color dot, String title, String help});

_GpsLook _lookOf(LocationStatus status) => switch (status) {
  LocationFixed(:final point) => (
    label: 'GPS ±${point.accuracyM.round()} m',
    dot: switch (point.accuracyM) {
      <= goodAccuracyM => AppColors.folha,
      <= fairAccuracyM => const Color(0xFFD9A21B),
      _ => AppColors.warning,
    },
    title: 'GPS ligado',
    help:
        'Posição: ${coordinate(point.latitude)}; '
        '${coordinate(point.longitude)}, com erro de até '
        '${point.accuracyM.round()} m. Ela é gravada quando você conclui o '
        'ponto.',
  ),
  LocationSearching() => (
    label: 'Buscando GPS',
    dot: const Color(0xFFD9A21B),
    title: 'Buscando sinal de GPS',
    help:
        'Pode levar alguns segundos a céu aberto. Se o navegador perguntar, '
        'permita o acesso à localização. Você pode coletar enquanto isso.',
  ),
  LocationDenied() => (
    label: 'Sem GPS',
    dot: AppColors.warning,
    title: 'Localização não permitida',
    help:
        'Libere a localização para este app nas configurações do navegador ou '
        'do aparelho e tente de novo. Os pontos podem ser coletados sem GPS, '
        'mas ficam fora do mapa.',
  ),
  LocationUnavailable() => (
    label: 'Sem GPS',
    dot: AppColors.warning,
    title: 'Sem sinal de GPS',
    help:
        'O aparelho não informou a posição. Verifique se a localização está '
        'ligada e tente de novo. Os pontos podem ser coletados sem GPS, mas '
        'ficam fora do mapa.',
  ),
};

/// Situação do GPS. Um toque explica e permite tentar de novo.
final class GpsChip extends StatelessWidget {
  const GpsChip({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: context.services.location.status,
    builder: (context, status, _) {
      final look = _lookOf(status);
      return Pressable(
        radius: 16,
        label: '${look.label}. Ver detalhes',
        onPressed: () => showAppSheet<void>(
          context,
          label: 'Detalhes do GPS',
          builder: (_) => const _GpsSheet(),
        ),
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AppColors.leafTint,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: look.dot,
                  shape: BoxShape.circle,
                ),
                child: const SizedBox.square(dimension: 8),
              ),
              Text(look.label, style: appText(12, weight: FontWeight.w700)),
            ],
          ),
        ),
      );
    },
  );
}

final class _GpsSheet extends StatelessWidget {
  const _GpsSheet();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: context.services.location.status,
    builder: (context, status, _) {
      final look = _lookOf(status);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          SheetHeader(title: look.title),
          Text(look.help, style: appText(14, height: 1.5)),
          switch (status) {
            LocationDenied() || LocationUnavailable() => AppButton(
              text: 'Tentar de novo',
              onPressed: context.services.location.start,
            ),
            LocationFixed() || LocationSearching() => const SizedBox.shrink(),
          },
        ],
      );
    },
  );
}
