import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../features/about/about_page.dart';
import '../features/collect/collect_page.dart';
import '../features/equipment/equipment_page.dart';
import '../features/equipment/new_equipment_page.dart';
import '../features/export/export_page.dart';
import '../features/reports/field_report_page.dart';
import '../features/reports/reports_page.dart';
import '../features/splash/splash_page.dart';
import 'app_shell.dart';
import 'feature_flags.dart';
import 'routes.dart';
import 'tab_pages.dart';

/// Rotas do app. [initialLocation] só é usada quando o endereço está vazio.
GoRouter buildRouter({
  required FeatureFlags flags,
  String initialLocation = Routes.splash,
}) => GoRouter(
  initialLocation: initialLocation,
  // Endereço desconhecido: volta para a tela principal.
  onException: (_, _, router) => router.go(Routes.collect),
  routes: [
    GoRoute(
      path: Routes.splash,
      pageBuilder: (context, state) => NoTransitionPage(
        child: SplashPage(
          // Sem entrada no histórico: Voltar não reabre a abertura.
          onDone: () => context.replace(Routes.collect),
        ),
      ),
    ),
    StatefulShellRoute(
      navigatorContainerBuilder: (context, shell, children) => TabPages(
        current: shell.currentIndex,
        onSwiped: shell.goBranch,
        children: children,
      ),
      pageBuilder: (context, state, shell) => NoTransitionPage(
        key: state.pageKey,
        child: AppShell(shell: shell, location: state.uri.toString()),
      ),
      branches: [for (final tab in AppTab.values) _branchOf(tab, flags)],
    ),
  ],
);

StatefulShellBranch _branchOf(AppTab tab, FeatureFlags flags) =>
    StatefulShellBranch(
      // A aba vizinha precisa estar pronta para aparecer durante o arraste.
      preload: true,
      routes: [
        switch (tab) {
          AppTab.collect => _page(Routes.collect, const CollectPage()),
          AppTab.reports => _page(
            Routes.reports,
            const ReportsPage(),
            children: [
              GoRoute(
                path: ':fieldId',
                pageBuilder: (context, state) => NoTransitionPage(
                  key: ValueKey(state.uri.toString()),
                  child: FieldReportPage(
                    fieldId: state.pathParameters['fieldId']!,
                    initialPointId:
                        state.uri.queryParameters[Routes.pointParameter],
                  ),
                ),
              ),
            ],
          ),
          AppTab.equipment => _page(
            Routes.equipment,
            const EquipmentPage(),
            children: [
              GoRoute(
                path: 'novo',
                redirect: (_, _) =>
                    flags.customEquipment ? null : Routes.equipment,
                pageBuilder: (_, _) =>
                    const NoTransitionPage(child: NewEquipmentPage()),
              ),
            ],
          ),
          AppTab.export => _page(Routes.export, const ExportPage()),
          AppTab.about => _page(Routes.about, const AboutPage()),
        },
      ],
    );

GoRoute _page(
  String path,
  Widget page, {
  List<RouteBase> children = const [],
}) => GoRoute(
  path: path,
  pageBuilder: (_, _) => NoTransitionPage(child: page),
  routes: children,
);
