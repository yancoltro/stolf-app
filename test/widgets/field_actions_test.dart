import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/app/routes.dart';
import 'package:stolf_app/design_system/drag_correction.dart';
import 'package:stolf_app/design_system/swipe_actions.dart';
import 'package:stolf_app/domain/examples.dart';
import 'package:stolf_app/state/app_event.dart';
import 'package:stolf_app/state/reducer.dart';

import '../support/app.dart';
import '../support/fixtures.dart';

void main() {
  setUpAll(loadAppFonts);

  final examples = exampleData();
  Finder card() => labeled(RegExp(r'^Talhão 3 \(exemplo\)\.'));

  TestApp withExamples() => TestApp(
    state: reduce(
      initialState(),
      ExamplesLoaded(fields: examples.fields, points: examples.points),
    ),
  );

  Future<void> swipe(WidgetTester tester, double dx) async {
    await tester.timedDrag(
      card(),
      Offset(dx, 0),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();
  }

  test('a velocidade só vale no sentido do último movimento', () {
    expect(trustedVelocity(estimated: -900, lastMove: -3), -900);
    expect(trustedVelocity(estimated: 7000, lastMove: -3), 0);
    expect(trustedVelocity(estimated: 900, lastMove: 0), 0);
  });

  group('soltar o item', () {
    SwipeDirection? release(double offset, {double velocity = 0}) =>
        swipeOnRelease(offset: offset, velocity: velocity, width: 320);

    test('só vale depois do limite ou com um empurrão', () {
      expect(swipeThreshold(320), 92);
      expect(release(0, velocity: 2000), isNull);
      expect(release(60), isNull);
      expect(release(92), SwipeDirection.right);
      expect(release(-92), SwipeDirection.left);
      expect(release(40, velocity: 900), SwipeDirection.right);
      expect(release(-40, velocity: -900), SwipeDirection.left);
      expect(release(20, velocity: 900), isNull);
    });

    test('empurrar de volta desiste', () {
      expect(release(200, velocity: -900), isNull);
      expect(release(-200, velocity: 900), isNull);
    });
  });

  testWidgets('o fundo aparece durante o arraste, e soltar antes desiste', (
    tester,
  ) async {
    final app = withExamples();
    await app.pump(tester, location: Routes.reports);
    final finger = await tester.startGesture(tester.getCenter(card()));
    await finger.moveBy(const Offset(-30, 0));
    await finger.moveBy(const Offset(-50, 0));
    await tester.pump();
    expect(find.text('Excluir'), findsOneWidget);
    await finger.moveBy(const Offset(140, 0));
    await tester.pump();
    expect(find.text('Excluir'), findsNothing);
    expect(find.text('Editar'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await finger.up();
    await tester.pumpAndSettle();
    expect(find.text('Editar'), findsNothing);
    expect(app.state.fields, hasLength(3));
    // O gesto era do talhão: a aba continua a mesma.
    expect(find.text('2 talhões · 28 pontos'), findsOneWidget);
  });

  test('o começo descartado volta quando é longo', () {
    expect(skippedMove(downAt: 100, startedAt: 110), 0);
    expect(skippedMove(downAt: 100, startedAt: 240), 122);
    expect(skippedMove(downAt: 240, startedAt: 100), -122);
  });

  testWidgets('um arraste entrecortado também vale', (tester) async {
    await withExamples().pump(tester, location: Routes.reports);
    for (final (dx, stutter, title) in const [
      (-140.0, Stutter.burst, 'Excluir Talhão 3 (exemplo)?'),
      (140.0, Stutter.burst, 'Editar talhão'),
      (-140.0, Stutter.merged, 'Excluir Talhão 3 (exemplo)?'),
      (140.0, Stutter.merged, 'Editar talhão'),
    ]) {
      await stutteringSwipe(tester, tester.getCenter(card()), dx, stutter);
      expect(find.text(title), findsOneWidget);
      await tester.tap(labeled('Cancelar'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('para a esquerda exclui, depois de confirmar', (tester) async {
    final app = withExamples();
    await app.pump(tester, location: Routes.reports);
    await swipe(tester, -200);
    expect(find.text('Excluir Talhão 3 (exemplo)?'), findsOneWidget);
    expect(find.textContaining('2 coletas e 16 pontos'), findsOneWidget);
    expect(find.textContaining('ponto em andamento'), findsNothing);
    await tester.tap(labeled('Cancelar'));
    await tester.pumpAndSettle();
    expect(card(), findsOneWidget);

    await swipe(tester, -200);
    await tester.tap(labeled('Excluir'));
    await tester.pumpAndSettle();
    expect(card(), findsNothing);
    expect(find.text('1 talhão · 12 pontos'), findsOneWidget);
    expect(find.text('Talhão 3 (exemplo) excluído'), findsOneWidget);
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('avisa quando há um ponto em andamento no talhão', (
    tester,
  ) async {
    final app = TestApp(
      state: reduceAll(afterSample(), [
        const NextPointStarted(),
        ...registering([6, 10]),
      ]),
    );
    await app.pump(tester, location: Routes.reports);
    await tester.timedDrag(
      labeled(RegExp(r'^Talhão 1\.')),
      const Offset(-200, 0),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('1 coleta e 1 ponto deste'), findsOneWidget);
    expect(find.textContaining('ponto em andamento'), findsOneWidget);
    await tester.tap(labeled('Excluir'));
    await tester.pumpAndSettle();
    expect(find.text('Os relatórios aparecem aqui'), findsOneWidget);
    expect(app.state.fields.single.name, 'Talhão 1');
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('para a direita edita o nome', (tester) async {
    final app = withExamples();
    await app.pump(tester, location: Routes.reports);
    await swipe(tester, 200);
    final name = find.byType(EditableText);
    expect(
      tester.widget<EditableText>(name).controller.text,
      'Talhão 3 (exemplo)',
    );

    await tester.enterText(name, 'várzea norte (exemplo)');
    await tester.pumpAndSettle();
    expect(find.text('Já existe um talhão com esse nome.'), findsOneWidget);
    await tester.tap(labeled('Salvar'));
    await tester.pumpAndSettle();
    expect(name, findsOneWidget);

    await tester.enterText(name, ' Baixada ');
    await tester.pumpAndSettle();
    await tester.tap(labeled('Salvar'));
    await tester.pumpAndSettle();
    expect(name, findsNothing);
    expect(labeled(RegExp(r'^Baixada\.')), findsOneWidget);
  });

  testWidgets('quem usa leitor de tela tem as ações como botões', (
    tester,
  ) async {
    await withExamples().pump(tester, location: Routes.reports);
    for (final (action, title) in const [
      ('Editar Talhão 3 (exemplo)', 'Editar talhão'),
      ('Excluir Talhão 3 (exemplo)', 'Excluir Talhão 3 (exemplo)?'),
    ]) {
      tester.semantics.tap(find.semantics.byLabel(action));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      await tester.tap(labeled('Cancelar'));
      await tester.pumpAndSettle();
    }
  });
}
