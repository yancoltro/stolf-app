import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/app/app_shell.dart';
import 'package:stolf_app/app/routes.dart';
import 'package:stolf_app/domain/examples.dart';
import 'package:stolf_app/features/reports/terrain_map.dart';
import 'package:stolf_app/state/app_event.dart';
import 'package:stolf_app/state/app_state.dart';
import 'package:stolf_app/state/reducer.dart';

import '../support/app.dart';
import '../support/fixtures.dart';

const _menu = {
  AppTab.collect: 'Coletar',
  AppTab.reports: 'Relatórios',
  AppTab.equipment: 'Equipamentos',
  AppTab.export: 'Exportar',
  AppTab.about: 'Sobre',
};

void main() {
  setUpAll(loadAppFonts);

  /// Aba marcada no menu.
  AppTab marked(WidgetTester tester) => _menu.entries
      .singleWhere(
        (entry) =>
            tester
                .getSemantics(labeled(entry.value).last)
                .flagsCollection
                .isSelected ==
            Tristate.isTrue,
      )
      .key;

  Future<void> swipe(WidgetTester tester, double dx, {double? from}) async {
    final size = tester.view.physicalSize;
    await tester.flingFrom(
      Offset(size.width / 2, from ?? size.height - 90),
      Offset(dx, 0),
      1000,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('deslizar segue a ordem do menu e para nas pontas', (
    tester,
  ) async {
    await TestApp().pump(tester);
    await swipe(tester, 150);
    expect(marked(tester), AppTab.collect);
    for (final tab in AppTab.values.skip(1)) {
      await swipe(tester, -150);
      expect(marked(tester), tab);
    }
    await swipe(tester, -150);
    expect(marked(tester), AppTab.about);
    for (final tab in AppTab.values.reversed.skip(1)) {
      await swipe(tester, 150);
      expect(marked(tester), tab);
    }
  });

  testWidgets('a aba vizinha acompanha o dedo, e soltar antes volta', (
    tester,
  ) async {
    await TestApp().pump(tester);
    final neighbor = find.text('Os relatórios aparecem aqui');
    expect(neighbor, findsNothing);

    final finger = await tester.startGesture(const Offset(300, 750));
    await finger.moveBy(const Offset(-30, 0));
    await finger.moveBy(const Offset(-100, 0));
    await tester.pump();
    expect(neighbor, findsOneWidget);
    expect(marked(tester), AppTab.collect);
    await finger.moveBy(const Offset(-120, 0));
    await tester.pump();
    expect(marked(tester), AppTab.reports);
    await finger.moveBy(const Offset(130, 0));
    await tester.pump(const Duration(seconds: 1));
    await finger.up();
    await tester.pumpAndSettle();
    expect(marked(tester), AppTab.collect);
    expect(neighbor, findsNothing);
  });

  testWidgets('um arraste entrecortado também troca de aba', (tester) async {
    await TestApp().pump(tester);
    for (final stutter in Stutter.values) {
      await stutteringSwipe(tester, const Offset(320, 750), -250, stutter);
      expect(marked(tester), AppTab.reports);
      await stutteringSwipe(tester, const Offset(70, 750), 250, stutter);
      expect(marked(tester), AppTab.collect);
    }
  });

  testWidgets('arrastar a haste para o lado não troca de aba', (tester) async {
    final app = TestApp();
    await app.pump(tester);
    final rod = tester.getCenter(labeled(RegExp('^Haste')));
    await swipeFrom(tester, rod, const Offset(-150, 0));
    expect(marked(tester), AppTab.collect);
    await swipeFrom(tester, rod, const Offset(-40, -80));
    expect(marked(tester), AppTab.collect);
    expect((app.state.stage as Collecting).depthCm, greaterThan(0));
  });

  group('no relatório de um talhão', () {
    final examples = exampleData();
    final report = Routes.fieldReport(examples.fields.first.id);
    TestApp withExamples() => TestApp(
      state: reduce(
        initialState(),
        ExamplesLoaded(fields: examples.fields, points: examples.points),
      ),
    );

    testWidgets('o mapa não troca de aba, mas o resto da tela sim', (
      tester,
    ) async {
      await withExamples().pump(tester, location: report);
      final map = tester.getCenter(find.byType(TerrainMap));
      await swipeFrom(tester, map + const Offset(0, 40), const Offset(-150, 0));
      expect(marked(tester), AppTab.reports);

      await swipe(tester, -150);
      expect(marked(tester), AppTab.equipment);
      await swipe(tester, 150);
      expect(marked(tester), AppTab.reports);
      expect(find.byType(TerrainMap), findsOneWidget);
    });

    testWidgets('a pinça de lado aproxima o mapa', (tester) async {
      await withExamples().pump(tester, location: report);
      final map = tester.getCenter(find.byType(TerrainMap));
      double spread() =>
          (tester.getCenter(labeled(RegExp('^Ponto P-01'))) -
                  tester.getCenter(labeled(RegExp('^Ponto P-03'))))
              .distance;
      final before = spread();
      final left = await tester.startGesture(map - const Offset(30, -40));
      final right = await tester.startGesture(map + const Offset(30, 40));
      for (var step = 0; step < 8; step++) {
        await left.moveBy(const Offset(-10, 0));
        await right.moveBy(const Offset(10, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await left.up();
      await right.up();
      await tester.pumpAndSettle();
      expect(marked(tester), AppTab.reports);
      expect(spread(), greaterThan(before * 1.3));
    });
  });

  testWidgets('com o menu ao lado, deslizar não troca de aba', (tester) async {
    await TestApp().pump(tester, size: desktop);
    await swipe(tester, -400);
    expect(marked(tester), AppTab.collect);
  });

  testWidgets('tocar no menu continua indo direto, sem perder o lugar', (
    tester,
  ) async {
    await TestApp().pump(tester);
    await tester.tap(labeled('Sobre').last);
    await tester.pumpAndSettle();
    expect(marked(tester), AppTab.about);
    await swipe(tester, 150);
    expect(marked(tester), AppTab.export);
    await tester.tap(labeled('Coletar').last);
    await tester.pumpAndSettle();
    expect(marked(tester), AppTab.collect);
    expect(find.text('Profundidade na haste'), findsOneWidget);
  });
}

Future<void> swipeFrom(WidgetTester tester, Offset start, Offset by) async {
  await tester.flingFrom(start, by, 1000);
  await tester.pumpAndSettle();
}
