import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../design_system/tokens.dart';
import 'app_scope.dart';
import 'router.dart';
import 'routes.dart';

final class StolfApp extends StatefulWidget {
  const StolfApp({
    required this.services,
    this.initialLocation = Routes.splash,
    super.key,
  });

  final AppServices services;
  final String initialLocation;

  @override
  State<StolfApp> createState() => _StolfAppState();
}

final class _StolfAppState extends State<StolfApp> {
  /// Acima disso, os números da coleta deixariam de caber no celular.
  static const _maximumTextScale = 1.25;

  late final GoRouter _router = buildRouter(
    flags: widget.services.flags,
    initialLocation: widget.initialLocation,
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    services: widget.services,
    child: MaterialApp.router(
      title: 'StolfApp',
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      color: AppColors.mata,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.folha,
          surface: AppColors.surface,
        ),
        scaffoldBackgroundColor: AppColors.palha,
        fontFamily: appFontFamily,
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: AppColors.folha,
          selectionColor: Color(0x666BA539),
          selectionHandleColor: AppColors.folha,
        ),
      ),
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: _maximumTextScale,
        child: child!,
      ),
    ),
  );
}
