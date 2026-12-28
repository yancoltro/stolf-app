import 'package:flutter/widgets.dart';

import '../domain/soil_class.dart';
import 'art/icons.dart';
import 'art/dash_path.dart';
import 'art/logo.dart';
import 'buttons.dart';
import 'info_button.dart';
import 'tokens.dart';

/// Cartão branco.
final class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 20,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [
        BoxShadow(
          color: AppColors.cardShadow,
          offset: Offset(0, 1),
          blurRadius: 2,
        ),
      ],
    ),
    child: child,
  );
}

/// Título de seção em caixa alta.
final class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: text,
    excludeSemantics: true,
    child: Text(
      text.toUpperCase(),
      style: appText(
        12,
        weight: FontWeight.w800,
        color: AppColors.textMuted,
        spacing: 1,
      ),
    ),
  );
}

/// Seção de configuração: título, controle e nota.
final class SettingSection extends StatelessWidget {
  const SettingSection({
    required this.title,
    required this.child,
    this.note,
    super.key,
  });

  final String title;
  final Widget child;
  final String? note;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6,
    children: [
      SectionLabel(title),
      child,
      if (note case final note?)
        Text(note, style: appText(11, color: AppColors.textMuted)),
    ],
  );
}

/// Cabeçalho das telas principais.
final class PageHeader extends StatelessWidget {
  const PageHeader({
    required this.title,
    required this.subtitle,
    this.info,
    this.showLogo = true,
    super.key,
  });

  final String title;
  final String subtitle;

  /// Explicação logo após o título.
  final InfoButton? info;
  final bool showLogo;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(
              subtitle,
              style: appText(
                13,
                weight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: pageTitleHeight),
              child: Row(
                spacing: 2,
                children: [
                  Flexible(child: PageTitle(title, size: 28)),
                  ?info,
                ],
              ),
            ),
          ],
        ),
      ),
      if (showLogo) const LogoBadge(),
    ],
  );
}

/// Cabeçalho das telas internas, com a seta de voltar.
final class BackHeader extends StatelessWidget {
  const BackHeader({
    required this.title,
    required this.subtitle,
    required this.backLabel,
    required this.onBack,
    super.key,
  });

  final String title;
  final String subtitle;
  final String backLabel;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      // A seta, e não a área de toque, alinha com a margem da página.
      Transform.translate(
        offset: const Offset(-10, 0),
        child: AppIconButton(
          icon: AppIcon.back,
          label: backLabel,
          size: 44,
          iconSize: 22,
          weight: 2.6,
          color: AppColors.mata,
          onPressed: onBack,
        ),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: appText(
                12,
                weight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
            PageTitle(title, size: 24),
          ],
        ),
      ),
    ],
  );
}

/// Altura da linha do título, com ou sem botões ao lado: os títulos ficam
/// alinhados ao trocar de aba.
const pageTitleHeight = 40.0;

final class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {required this.size, super.key});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: appText(size, weight: FontWeight.w800, spacing: -0.5, height: 1.1),
    ),
  );
}

/// Amostra de cor com rótulo, usada nas legendas fora dos gráficos.
final class ColorKey extends StatelessWidget {
  const ColorKey({
    required this.color,
    required this.label,
    this.round = false,
    super.key,
  });

  final Color color;
  final String label;
  final bool round;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(round ? 5 : 3),
        ),
      ),
      Text(
        label,
        style: appText(11, weight: FontWeight.w700, color: AppColors.textMuted),
      ),
    ],
  );
}

/// Selo colorido com o pico do perfil.
final class PeakBadge extends StatelessWidget {
  const PeakBadge({required this.text, required this.soilClass, super.key});

  final String text;
  final SoilClass soilClass;

  @override
  Widget build(BuildContext context) => Semantics(
    label:
        'Pico do perfil: $text, resistência ${soilClass.label.toLowerCase()}',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: soilClass.color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        maxLines: 1,
        style: appText(
          12,
          weight: FontWeight.w800,
          color: soilClass.onColor,
          tabular: true,
        ),
      ),
    ),
  );
}

/// Contorno tracejado, para o que ainda não está disponível.
final class DashedBox extends StatelessWidget {
  const DashedBox({
    required this.child,
    this.radius = 12,
    this.color = AppColors.dashed,
    this.strokeWidth = 1.5,
    super.key,
  });

  final Widget child;
  final double radius;
  final Color color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DashedBorderPainter(radius, color, strokeWidth),
    child: child,
  );
}

final class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter(this.radius, this.color, this.strokeWidth);

  final double radius;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(strokeWidth / 2),
      Radius.circular(radius),
    );
    canvas.drawPath(
      dashPath(Path()..addRRect(shape), const [5, 4]),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.color != color ||
      old.radius != radius ||
      old.strokeWidth != strokeWidth;
}

/// Cartão de uma tela que ainda não tem o que mostrar. O texto e os botões
/// ficam no meio, sem esticar em telas largas.
final class EmptyCard extends StatelessWidget {
  const EmptyCard({
    required this.title,
    required this.message,
    required this.actions,
    super.key,
  });

  final String title;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(20),
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: appText(18, weight: FontWeight.w800),
            ),
            Text(
              message,
              textAlign: TextAlign.center,
              style: appText(14, color: AppColors.textMuted, height: 1.4),
            ),
            ...actions,
          ],
        ),
      ),
    ),
  );
}
