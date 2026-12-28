import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../design_system/art/icons.dart';
import '../design_system/art/logo.dart';
import '../design_system/pressable.dart';
import '../design_system/tokens.dart';
import '../features/collect/point_saved_overlay.dart';
import '../state/app_event.dart';
import 'app_scope.dart';
import 'routes.dart';
import 'storage_banner.dart';

/// Abas do app, na ordem do menu.
enum AppTab { collect, reports, equipment, export, about }

typedef _TabLook = ({String label, AppIcon icon});

extension _TabLooks on AppTab {
  _TabLook get look => switch (this) {
    AppTab.collect => (label: 'Coletar', icon: AppIcon.collect),
    AppTab.reports => (label: 'Relatórios', icon: AppIcon.reports),
    AppTab.equipment => (label: 'Equipamentos', icon: AppIcon.equipment),
    AppTab.export => (label: 'Exportar', icon: AppIcon.export),
    AppTab.about => (label: 'Sobre', icon: AppIcon.info),
  };
}

/// Moldura das telas: menu embaixo no celular e ao lado em telas largas.
final class AppShell extends StatefulWidget {
  const AppShell({required this.shell, required this.location, super.key});

  final StatefulNavigationShell shell;
  final String location;

  @override
  State<AppShell> createState() => _AppShellState();
}

final class _AppShellState extends State<AppShell> {
  /// Aba marcada no menu. Durante um arraste, é a que ocupa mais a tela.
  late int _marked = widget.shell.currentIndex;

  bool _onSwipe(ScrollUpdateNotification notification) {
    if (notification.metrics case PageMetrics(:final page?)) {
      final index = page.round();
      if (index != _marked) setState(() => _marked = index);
    }
    return false;
  }

  @override
  void didUpdateWidget(AppShell old) {
    super.didUpdateWidget(old);
    _marked = widget.shell.currentIndex;
    if (old.location == widget.location) return;
    // O botão Voltar do navegador troca a tela por baixo de uma folha aberta.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(
        context,
        rootNavigator: true,
      ).popUntil((route) => route.settings is Page);
    });
  }

  void _open(AppTab tab) => widget.shell.goBranch(
    tab.index,
    // Tocar na aba atual volta ao começo dela.
    initialLocation: tab.index == widget.shell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    final current = AppTab.values[widget.shell.currentIndex];
    final marked = AppTab.values[_marked];
    final wide = isWide(context);
    final body = Column(
      children: [
        const StorageBanner(),
        Expanded(
          child: NotificationListener<ScrollUpdateNotification>(
            onNotification: _onSwipe,
            child: widget.shell,
          ),
        ),
      ],
    );
    return AppSurface(
      child: Stack(
        children: [
          wide
              ? SafeArea(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SideMenu(current: marked, onOpen: _open),
                      Expanded(child: body),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Expanded(child: SafeArea(bottom: false, child: body)),
                    _BottomMenu(current: marked, onOpen: _open),
                  ],
                ),
          if (current == AppTab.collect)
            Positioned.fill(
              child: PointSavedOverlay(
                onSeeMap: (point) {
                  context
                    ..dispatch(const NextPointStarted())
                    ..go(Routes.fieldReport(point.fieldId, pointId: point.id));
                },
              ),
            ),
        ],
      ),
    );
  }
}

final class _BottomMenu extends StatelessWidget {
  const _BottomMenu({required this.current, required this.onOpen});

  final AppTab current;
  final ValueChanged<AppTab> onOpen;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.surface,
      border: Border(top: BorderSide(color: AppColors.borderSoft)),
    ),
    child: SafeArea(
      top: false,
      child: SizedBox(
        height: 68,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final tab in AppTab.values)
              Expanded(
                child: _MenuItem(
                  tab: tab,
                  active: tab == current,
                  onPressed: () => onOpen(tab),
                  builder: (icon, label) => Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 3,
                    children: [
                      icon,
                      FittedBox(fit: BoxFit.scaleDown, child: label),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

final class _SideMenu extends StatelessWidget {
  const _SideMenu({required this.current, required this.onOpen});

  final AppTab current;
  final ValueChanged<AppTab> onOpen;

  @override
  Widget build(BuildContext context) => Container(
    width: 216,
    padding: const EdgeInsets.fromLTRB(14, 22, 14, 14),
    decoration: const BoxDecoration(
      color: AppColors.surface,
      border: Border(right: BorderSide(color: AppColors.borderSoft)),
    ),
    child: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 16),
            child: Row(
              spacing: 10,
              children: [
                const LogoBadge(size: 36),
                Text.rich(
                  TextSpan(
                    text: 'Stolf',
                    style: appText(20, weight: FontWeight.w800, spacing: -0.4),
                    children: const [
                      TextSpan(
                        text: 'App',
                        style: TextStyle(color: AppColors.folha),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          for (final tab in AppTab.values)
            _MenuItem(
              tab: tab,
              active: tab == current,
              fontSize: 14,
              onPressed: () => onOpen(tab),
              builder: (icon, label) => Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: tab == current ? AppColors.leafTint : null,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    icon,
                    Expanded(child: label),
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

final class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.tab,
    required this.active,
    required this.onPressed,
    required this.builder,
    this.fontSize = 11,
  });

  final AppTab tab;
  final bool active;
  final VoidCallback onPressed;
  final double fontSize;
  final Widget Function(Widget icon, Widget label) builder;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.folha : AppColors.textMuted;
    return Pressable(
      role: PressRole.tab,
      selected: active,
      label: tab.look.label,
      radius: 14,
      onPressed: onPressed,
      child: builder(
        AppIconView(tab.look.icon, color: color, weight: active ? 2.2 : 2),
        Text(
          tab.look.label,
          maxLines: 1,
          style: appText(
            fontSize,
            weight: active ? FontWeight.w800 : FontWeight.w600,
            color: color,
          ),
        ),
      ),
    );
  }
}
