import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/app/routes.dart';
import 'package:stolf_app/chart/chart_view.dart';
import 'package:stolf_app/design_system/surfaces.dart';
import 'package:stolf_app/domain/examples.dart';
import 'package:stolf_app/features/collect/live_profile_card.dart';
import 'package:stolf_app/features/reports/field_map.dart';
import 'package:stolf_app/state/app_event.dart';
import 'package:stolf_app/state/app_state.dart';

import '../support/app.dart';
import '../support/fixtures.dart';

/// Telas com o menu ao lado, a largura do menu e a margem de cada lado.
const _screens = {
  'monitor grande': Size(2560, 1330),
  'monitor comum': Size(1920, 950),
  'notebook': Size(1366, 650),
  'tablet deitado': Size(1148, 800),
};
const _menuWidth = 216.0;
const _margin = 28.0;

/// Cada tela do menu, com o título dela.
const _tabs = {
  Routes.collect: 'P-02',
  Routes.reports: 'Relatórios',
  Routes.equipment: 'Equipamentos',
  Routes.export: 'Exportar',
  Routes.about: 'Sobre',
};

void main() {
  setUpAll(loadAppFonts);

  final examples = exampleData();

  AppState populated() => reduceAll(afterSample(), [
    const NextPointStarted(),
    ExamplesLoaded(fields: examples.fields, points: examples.points),
  ]);

  for (final MapEntry(key: name, value: size) in _screens.entries) {
    group(name, () {
      Future<void> open(WidgetTester tester, String location) =>
          TestApp(state: populated())
              .pump(tester, size: size, location: location);

      void expectFullWidth(Rect rect, {String? reason}) {
        expect(rect.left, _menuWidth + _margin, reason: reason);
        expect(rect.right, size.width - _margin, reason: reason);
      }

      /// Um embaixo do outro, todos na largura toda.
      void expectStacked(List<Rect> items) {
        items.forEach(expectFullWidth);
        for (final (index, item) in items.skip(1).indexed) {
          expect(item.top, greaterThan(items[index].bottom));
        }
      }

      testWidgets('os títulos ficam no mesmo lugar', (tester) async {
        final titles = <Rect>[];
        for (final MapEntry(key: route, value: title) in _tabs.entries) {
          await open(tester, route);
          // O menu lateral repete o nome da tela, antes do título.
          titles.add(tester.getRect(find.text(title).last));
          await tester.pumpWidget(const SizedBox());
        }
        for (final title in titles) {
          expect(title.left, _menuWidth + _margin);
          expect(title.center.dy, closeTo(titles.first.center.dy, 1));
        }
      });

      testWidgets('coletar fica em uma coluna, com os botões embaixo', (
        tester,
      ) async {
        await open(tester, Routes.collect);
        expectStacked([
          tester.getRect(labeled(RegExp('^Registrar'))),
          tester.getRect(find.byType(LiveProfileCard)),
        ]);
        final finish = tester.getRect(labeled('Concluir ponto'));
        expect(finish.right, size.width - _margin);
        expect(finish.bottom, size.height - 12);
      });

      testWidgets('os talhões ficam um embaixo do outro', (tester) async {
        await open(tester, Routes.reports);
        expectStacked([
          for (final name in ['Talhão 3', 'Várzea norte'])
            tester.getRect(labeled(RegExp('^$name \\(exemplo\\)\\.'))),
        ]);
      });

      testWidgets('o gráfico do talhão fica embaixo do mapa', (tester) async {
        await open(tester, Routes.fieldReport(examples.fields.first.id));
        final map = tester.getRect(find.byType(FieldMap));
        final chart = tester.getRect(find.byType(ChartPreview));
        expectFullWidth(map);
        expect(chart.top, greaterThan(map.bottom));
        expect(chart.width, greaterThan(map.width - 60));
      });

      testWidgets('o novo equipamento fica preso embaixo', (tester) async {
        await open(tester, Routes.equipment);
        final add = tester.getRect(labeled('Novo equipamento, em breve'));
        expectStacked([tester.getRect(labeled(RegExp('^Stolf padrão'))), add]);
        expect(add.bottom, size.height - 14);
      });

      testWidgets('o botão de exportar fica preso embaixo', (tester) async {
        await open(tester, Routes.export);
        final action = tester.getRect(labeled('Exportar e compartilhar'));
        expectStacked([
          tester.getRect(labeled(RegExp('^Todas as coletas'))),
          action,
        ]);
        expect(action.bottom, size.height - 14);
      });

      testWidgets('sobre fica em uma coluna', (tester) async {
        await open(tester, Routes.about);
        final cards = find.byType(AppCard);
        expect(cards, findsNWidgets(5));
        expectStacked([
          for (var i = 0; i < 5; i++) tester.getRect(cards.at(i)),
        ]);
      });

      testWidgets('sem coletas, o aviso também usa a largura toda', (
        tester,
      ) async {
        for (final route in const [Routes.reports, Routes.export]) {
          await TestApp(state: initialState())
              .pump(tester, size: size, location: route);
          expectFullWidth(
            tester.getRect(find.byType(EmptyCard)),
            reason: route,
          );
          await tester.pumpWidget(const SizedBox());
        }
      });
    });
  }
}
