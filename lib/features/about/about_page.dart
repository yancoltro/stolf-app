import 'package:flutter/widgets.dart';

import '../../app/app_info.dart';
import '../../app/page_frame.dart';
import '../../design_system/art/logo.dart';
import '../../design_system/buttons.dart';
import '../../design_system/page_layout.dart';
import '../../design_system/surfaces.dart';
import '../../design_system/tokens.dart';
import 'references.dart';

/// Versão, créditos e referências.
final class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) => PageFrame(
    builder: (layout) => PageContent(
      children: [
        const PageHeader(
          title: 'Sobre',
          subtitle: 'Versão, créditos e referências',
          showLogo: false,
        ),
        ...switch (layout) {
          PageLayout.stacked => const [
            _Identity(),
            _Project(),
            _References(),
            _Acknowledgements(),
            _Sponsors(),
          ],
          PageLayout.columns => const [
            PageColumns(
              first: [
                _Identity(),
                _Project(),
                _Acknowledgements(),
                _Sponsors(),
              ],
              second: [_References()],
            ),
          ],
        },
        Text(
          'StolfApp · projeto acadêmico · 2026',
          textAlign: TextAlign.center,
          style: appText(11, color: AppColors.textFaint),
        ),
      ],
    ),
  );
}

final class _Project extends StatelessWidget {
  const _Project();

  @override
  Widget build(BuildContext context) => _Section(
    title: 'O projeto',
    children: [
      Text(
        'Projeto acadêmico que oferece uma interface digital para o '
        'penetrômetro de impacto modelo IAA/Planalsucar-Stolf. O método, o '
        'aparelho e as fórmulas de cálculo são de Romualdo Stolf e '
        'colaboradores. O app organiza a coleta, faz as contas e '
        'apresenta os resultados.',
        style: appText(14, height: 1.5),
      ),
    ],
  );
}

final class _Acknowledgements extends StatelessWidget {
  const _Acknowledgements();

  @override
  Widget build(BuildContext context) => _Section(
    title: 'Agradecimentos',
    children: [
      DashedBox(
        color: const Color(0xFFC9D2C0),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            'Espaço para os seus agradecimentos: orientação, instituição, '
            'laboratório, colegas que ajudaram na coleta de campo e o '
            'autor do método.',
            style: appText(13, height: 1.5, color: AppColors.textFaint),
          ),
        ),
      ),
    ],
  );
}

final class _Sponsors extends StatelessWidget {
  const _Sponsors();

  @override
  Widget build(BuildContext context) => _Section(
    title: 'Patrocinadores e apoio',
    children: [
      Row(
        spacing: 8,
        children: [
          for (var slot = 0; slot < 3; slot++)
            Expanded(
              child: DashedBox(
                color: const Color(0xFFC9D2C0),
                child: SizedBox(
                  height: 56,
                  child: Center(
                    child: Text(
                      'Logo',
                      style: appText(
                        11,
                        weight: FontWeight.w700,
                        color: AppColors.textFaint,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      Text(
        'Instituições de fomento, empresas parceiras ou laboratórios.',
        style: appText(11, color: AppColors.textFaint),
      ),
    ],
  );
}

final class _Identity extends StatelessWidget {
  const _Identity();

  @override
  Widget build(BuildContext context) => AppCard(
    radius: 18,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Row(
      spacing: 14,
      children: [
        const LogoBadge(size: 64),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text.rich(
                TextSpan(
                  text: 'Stolf',
                  style: appText(22, weight: FontWeight.w800, spacing: -0.4),
                  children: const [
                    TextSpan(
                      text: 'App',
                      style: TextStyle(color: AppColors.folha),
                    ),
                  ],
                ),
              ),
              Text(
                'Compactação do solo, do golpe ao mapa.',
                style: appText(13, color: AppColors.textMuted),
              ),
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.hairline,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Versão $appVersion',
                  style: appText(12, weight: FontWeight.w800, tabular: true),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

final class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children, this.trailing});

  final String title;
  final String? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
    radius: 18,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          children: [
            Expanded(child: SectionLabel(title)),
            if (trailing case final trailing?)
              Text(trailing, style: appText(12, color: AppColors.textMuted)),
          ],
        ),
        ...children,
      ],
    ),
  );
}

final class _References extends StatefulWidget {
  const _References();

  @override
  State<_References> createState() => _ReferencesState();
}

final class _ReferencesState extends State<_References> {
  static const _shownAtFirst = 4;

  bool _open = false;

  @override
  Widget build(BuildContext context) => _Section(
    title: 'Referências',
    trailing: '${references.length} obras',
    children: [
      for (final reference
          in _open ? references : references.take(_shownAtFirst))
        Container(
          padding: const EdgeInsets.only(top: 8),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.hairline)),
          ),
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  reference.use,
                  style: appText(
                    12,
                    weight: FontWeight.w800,
                    color: AppColors.folha,
                  ),
                ),
                Text(reference.text, style: appText(12.5, height: 1.45)),
              ],
            ),
          ),
        ),
      AppButton(
        text: _open
            ? 'Mostrar menos'
            : 'Ver todas as ${references.length} referências',
        tone: ButtonTone.outline,
        height: 44,
        radius: 12,
        fontSize: 13,
        onPressed: () => setState(() => _open = !_open),
      ),
    ],
  );
}
