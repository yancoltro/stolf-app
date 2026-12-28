import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/state/app_event.dart';

import '../support/app.dart';
import '../support/fixtures.dart';

/// Lista "Onde você está coletando?", aberta na tela de coleta.
void main() {
  setUpAll(loadAppFonts);

  /// Talhão 1 com um ponto, e Baixada, sem pontos e em uso.
  TestApp withEmptyField({List<double> draft = const []}) => TestApp(
    state: reduceAll(afterSample(), [
      const NextPointStarted(),
      FieldCreated(fieldId: 'baixada', name: 'Baixada', createdAt: december14),
      ...registering(draft),
    ]),
  );

  Future<void> openList(WidgetTester tester, TestApp app) async {
    await app.pump(tester);
    await tester.tap(labeled(RegExp('^Trocar talhão')));
    await tester.pumpAndSettle();
  }

  Future<void> swipe(WidgetTester tester, String label, double dx) async {
    await tester.timedDrag(
      labeled(label),
      Offset(dx, 0),
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('para a direita edita um talhão sem pontos', (tester) async {
    final app = withEmptyField();
    await openList(tester, app);
    await swipe(tester, 'Baixada, novo', 200);
    expect(find.text('Editar talhão'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).last, 'Várzea');
    await tester.pumpAndSettle();
    await tester.tap(labeled('Salvar'));
    await tester.pumpAndSettle();

    // Volta para a lista, já com o nome novo.
    expect(find.text('Onde você está coletando?'), findsOneWidget);
    expect(labeled('Várzea, novo'), findsOneWidget);
    expect(app.state.currentField.name, 'Várzea');
  });

  testWidgets('para a esquerda exclui um talhão sem pontos', (tester) async {
    final app = withEmptyField();
    await openList(tester, app);
    await swipe(tester, 'Baixada, novo', -200);
    expect(find.text('Excluir Baixada?'), findsOneWidget);
    expect(find.textContaining('ainda não tem pontos'), findsOneWidget);
    expect(find.textContaining('ponto em andamento'), findsNothing);
    expect(find.textContaining('é o único'), findsNothing);
    await tester.tap(labeled('Cancelar'));
    await tester.pumpAndSettle();
    expect(labeled('Baixada, novo'), findsOneWidget);

    await swipe(tester, 'Baixada, novo', -200);
    await tester.tap(labeled('Excluir'));
    await tester.pumpAndSettle();
    expect(find.text('Onde você está coletando?'), findsOneWidget);
    expect(labeled('Baixada, novo'), findsNothing);
    // A coleta passa ao talhão que ficou, com os pontos dele.
    expect(app.state.currentField.name, 'Talhão 1');
    expect(app.state.points, hasLength(1));
  });

  testWidgets('avisa do ponto em andamento e do único talhão', (tester) async {
    final app = withEmptyField(draft: [6, 10]);
    await openList(tester, app);
    await swipe(tester, 'Baixada, novo', -200);
    expect(find.textContaining('ponto em andamento'), findsOneWidget);
    await tester.tap(labeled('Excluir'));
    await tester.pumpAndSettle();
    expect(draftOf(app).readings, isEmpty);

    await swipe(tester, 'Talhão 1, 1 ponto', -200);
    expect(find.textContaining('1 coleta e 1 ponto deste'), findsOneWidget);
    expect(find.textContaining('é o único'), findsOneWidget);
    await tester.tap(labeled('Excluir'));
    await tester.pumpAndSettle();
    expect(labeled('Talhão 1, novo'), findsOneWidget);
    expect(app.state.points, isEmpty);
  });

  testWidgets('um toque continua escolhendo o talhão', (tester) async {
    final app = withEmptyField();
    await openList(tester, app);
    await tester.tap(labeled('Talhão 1, 1 ponto'));
    await tester.pumpAndSettle();
    expect(find.text('Onde você está coletando?'), findsNothing);
    expect(app.state.currentField.name, 'Talhão 1');
  });

  testWidgets('o "i" explica o gesto', (tester) async {
    await openList(tester, withEmptyField());
    await tester.tap(labeled('Sobre os talhões'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Deslize um talhão'), findsOneWidget);
  });
}
