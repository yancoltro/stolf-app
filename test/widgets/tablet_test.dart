import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/app/routes.dart';
import 'package:stolf_app/chart/chart_view.dart';
import 'package:stolf_app/domain/examples.dart';
import 'package:stolf_app/features/collect/live_profile_card.dart';
import 'package:stolf_app/features/reports/field_map.dart';
import 'package:stolf_app/state/app_event.dart';
import 'package:stolf_app/state/reducer.dart';

import '../support/app.dart';
import '../support/fixtures.dart';

const _upright = {
  'tablet': Size(800, 1148),
  'tablet grande, com o menu ao lado': Size(1024, 1366),
};

void main() {
  setUpAll(loadAppFonts);

  final examples = exampleData();

  Finder register() => labeled(RegExp('^Registrar'));

  Future<List<Rect>> fieldCards(WidgetTester tester, Size size) async {
    final app = TestApp(
      state: reduce(
        initialState(),
        ExamplesLoaded(fields: examples.fields, points: examples.points),
      ),
    );
    await app.pump(tester, size: size, location: Routes.reports);
    return [
      for (final name in ['Talhão 3', 'Várzea norte'])
        tester.getRect(labeled(RegExp('^$name \\(exemplo\\)\\.'))),
    ];
  }

  Future<({Rect map, Rect chart, double hidden})> report(
    WidgetTester tester,
    Size size,
  ) async {
    final app = TestApp(
      state: reduce(
        initialState(),
        ExamplesLoaded(fields: examples.fields, points: examples.points),
      ),
    );
    await app.pump(
      tester,
      size: size,
      location: Routes.fieldReport(examples.fields.first.id),
    );
    final page = find.ancestor(
      of: find.byType(FieldMap),
      matching: find.byType(Scrollable),
    );
    return (
      map: tester.getRect(find.byType(FieldMap)),
      chart: tester.getRect(find.byType(ChartPreview)),
      hidden: tester
          .state<ScrollableState>(page.first)
          .position
          .maxScrollExtent,
    );
  }

  testWidgets('no tablet pequeno, o relatório também cabe sem rolar', (
    tester,
  ) async {
    final (:map, :chart, :hidden) = await report(tester, const Size(768, 954));
    expect(chart.top, greaterThan(map.bottom));
    expect(hidden, 0);
  });

  testWidgets('no celular, o relatório mantém as alturas do design', (
    tester,
  ) async {
    final (:map, :chart, :hidden) = await report(tester, const Size(390, 844));
    expect(chart.top, greaterThan(map.bottom));
    expect(chart.height, closeTo(276, 10));
    expect(hidden, greaterThan(0));
  });

  for (final (platform, scrolls) in const [
    (TargetPlatform.android, true),
    (TargetPlatform.windows, false),
  ]) {
    testWidgets(
      'em tela baixa, arrastar sobre o mapa '
      '${scrolls ? 'rola a página no tablet' : 'move o mapa no computador'}',
      (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        try {
          final (:map, chart: _, :hidden) = await report(
            tester,
            const Size(1148, 700),
          );
          expect(hidden, greaterThan(0));
          await tester.dragFrom(
            map.topLeft + const Offset(80, 200),
            const Offset(0, -120),
          );
          await tester.pumpAndSettle();
          expect(
            tester.getRect(find.byType(FieldMap)).top,
            scrolls ? lessThan(map.top - 50) : map.top,
          );
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );
  }

  for (final MapEntry(key: name, value: size) in _upright.entries) {
    group('$name em pé', () {
      testWidgets('a coleta fica em uma coluna e cabe sem rolar', (
        tester,
      ) async {
        await TestApp().pump(tester, size: size);
        final profile = tester.getRect(find.byType(LiveProfileCard));
        final button = tester.getRect(register());
        expect(profile.top, greaterThan(button.bottom));
        expect(profile.width, button.width);
        final actions = tester.getRect(labeled('Concluir ponto'));
        expect(profile.bottom, lessThanOrEqualTo(actions.top));
        // O gráfico usa a altura que sobra.
        expect(actions.top - profile.bottom, lessThan(60));
      });

      testWidgets('os relatórios ficam em uma coluna', (tester) async {
        final [first, second] = await fieldCards(tester, size);
        expect(second.left, first.left);
        expect(second.top, greaterThan(first.bottom));
      });

      testWidgets('o relatório do talhão fica em uma coluna, sem rolar', (
        tester,
      ) async {
        final (:map, :chart, :hidden) = await report(tester, size);
        expect(chart.top, greaterThan(map.bottom));
        expect(hidden, 0);
        // Os dois usam a altura que sobra.
        expect(chart.height, greaterThan(map.height));
        expect(map.height, greaterThan(size.height * 0.25));
      });
    });
  }
}
