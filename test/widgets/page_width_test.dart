import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/app/routes.dart';
import 'package:stolf_app/design_system/page_layout.dart';
import 'package:stolf_app/domain/examples.dart';
import 'package:stolf_app/state/app_event.dart';
import 'package:stolf_app/state/app_state.dart';

import '../support/app.dart';
import '../support/fixtures.dart';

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

  Future<({Rect page, Rect title})> open(
    WidgetTester tester,
    Size size,
    String location, {
    required String title,
    AppState? state,
  }) async {
    await TestApp(state: state ?? populated())
        .pump(tester, size: size, location: location);
    final found = (
      page: tester.getRect(
        find
            .descendant(
              of: find.byType(PageWidth).first,
              matching: find.byType(ConstrainedBox),
            )
            .first,
      ),
      // O menu lateral repete o nome da tela, antes do título.
      title: tester.getRect(find.text(title).last),
    );
    await tester.pumpWidget(const SizedBox());
    return found;
  }

  for (final (name, size, width) in const [
    ('monitor grande', Size(2560, 1330), pageMaxWidth),
    ('monitor comum', Size(1920, 950), pageMaxWidth),
    ('notebook', Size(1366, 650), 1094.0),
  ]) {
    testWidgets('$name: todas as telas têm a mesma largura', (tester) async {
      final frames = {
        for (final MapEntry(key: route, value: title) in _tabs.entries)
          route: await open(tester, size, route, title: title),
        'talhão': await open(
          tester,
          size,
          Routes.fieldReport(examples.fields.first.id),
          title: examples.fields.first.name,
        ),
      };
      final expected = frames[Routes.collect]!.page;
      expect(expected.width, width);
      for (final MapEntry(key: route, value: frame) in frames.entries) {
        expect(frame.page.left, expected.left, reason: route);
        expect(frame.page.right, expected.right, reason: route);
        expect(frame.page.top, expected.top, reason: route);
      }
    });

    testWidgets('$name: os títulos ficam no mesmo lugar', (tester) async {
      final titles = [
        for (final MapEntry(key: route, value: title) in _tabs.entries)
          (await open(tester, size, route, title: title)).title,
      ];
      for (final title in titles) {
        expect(title.left, titles.first.left);
        expect(title.center.dy, closeTo(titles.first.center.dy, 1));
      }
    });
  }

  testWidgets('sem coletas, a largura também é a mesma', (tester) async {
    const size = Size(1920, 950);
    for (final (route, title) in const [
      (Routes.reports, 'Relatórios'),
      (Routes.export, 'Exportar'),
    ]) {
      final frame = await open(
        tester,
        size,
        route,
        title: title,
        state: initialState(),
      );
      expect(frame.page.width, pageMaxWidth);
    }
  });

  group('no computador, em duas colunas', () {
    const size = Size(1366, 800);

    testWidgets('exportar mostra a prévia e o botão ao lado das opções', (
      tester,
    ) async {
      await TestApp(state: populated())
          .pump(tester, size: size, location: Routes.export);
      final options = tester.getRect(labeled(RegExp('^Todas as coletas')));
      final button = tester.getRect(labeled('Exportar e compartilhar'));
      expect(button.left, greaterThan(options.right));
      expect(button.bottom, lessThan(size.height * 0.75));
    });

    testWidgets('o novo equipamento fica ao lado do que existe', (
      tester,
    ) async {
      await TestApp().pump(tester, size: size, location: Routes.equipment);
      final card = tester.getRect(labeled(RegExp('^Stolf padrão')));
      final add = tester.getRect(labeled('Novo equipamento, em breve'));
      expect(add.left, greaterThan(card.right));
      expect(add.top, card.top);
      expect(add.size, card.size);
    });

    testWidgets('sobre põe as referências ao lado do projeto', (tester) async {
      await TestApp().pump(tester, size: size, location: Routes.about);
      final project = tester.getRect(find.text('O PROJETO'));
      final references = tester.getRect(find.text('REFERÊNCIAS'));
      expect(references.left, greaterThan(project.right));
      expect(references.top, lessThan(project.top));
    });
  });

  testWidgets('no celular, o botão de exportar continua preso embaixo', (
    tester,
  ) async {
    const size = Size(390, 844);
    await TestApp(state: populated())
        .pump(tester, size: size, location: Routes.export);
    final button = tester.getRect(labeled('Exportar e compartilhar'));
    expect(button.top, greaterThan(size.height * 0.75));
    expect(button.width, size.width - 40);
  });
}
