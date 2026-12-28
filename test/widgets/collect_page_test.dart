import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/app/app_scope.dart';
import 'package:stolf_app/data/app_repository.dart';
import 'package:stolf_app/data/state_diff.dart';
import 'package:stolf_app/features/collect/rod_ruler.dart';
import 'package:stolf_app/services/location_service.dart';
import 'package:stolf_app/state/app_event.dart';
import 'package:stolf_app/state/app_state.dart';

import '../support/app.dart';
import '../support/fixtures.dart';

final class FullDisk implements AppRepository {
  bool full = true;

  @override
  Future<AppState?> load() async => null;

  @override
  Future<void> apply(List<StoreChange> changes) async {
    if (full) throw StateError('sem espaço');
  }
}

void main() {
  setUpAll(loadAppFonts);

  Collecting draftOf(TestApp app) => app.state.stage as Collecting;

  Future<void> register(WidgetTester tester, List<double> depths) async {
    for (final depth in depths) {
      await tester.enterText(
        find.byType(EditableText).first,
        '$depth'.replaceAll('.', ','),
      );
      await tester.pump();
      await tester.tap(labeled(RegExp('^Registrar')));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  testWidgets('coleta um ponto inteiro e passa ao seguinte', (tester) async {
    final app = TestApp();
    await app.pump(tester);
    expect(find.text('P-01'), findsOneWidget);
    expect(labeled('GPS ±3 m. Ver detalhes'), findsOneWidget);

    await register(tester, sampleDepths);
    expect(find.text('5,5 MPa · 15–20 cm'), findsOneWidget);
    expect(find.text('9 golpes · 23 cm'), findsOneWidget);

    await tester.tap(labeled('Concluir ponto'));
    await tester.pumpAndSettle();
    expect(find.text('P-01 salvo'), findsOneWidget);
    expect(app.state.points.single.location, isNotNull);

    await tester.tap(labeled('Coletar P-02'));
    await tester.pumpAndSettle();
    expect(find.text('P-01 salvo'), findsNothing);
    expect(find.text('P-02'), findsOneWidget);
    expect(draftOf(app).readings, isEmpty);
  });

  testWidgets('os botões e a haste mudam a profundidade', (tester) async {
    final app = TestApp();
    await app.pump(tester);
    await tester.tap(labeled('Aumentar 0,5 cm'));
    await tester.pumpAndSettle();
    expect(draftOf(app).depthCm, 0.5);

    // 8 px por centímetro, puxando a régua para cima.
    await tester.drag(labeled(RegExp('^Haste')), const Offset(0, -80));
    await tester.pumpAndSettle();
    expect(draftOf(app).depthCm, 10.5);
    expect(find.text('10,5'), findsWidgets);

    await tester.tap(labeled('Diminuir 0,5 cm'));
    await tester.pumpAndSettle();
    expect(draftOf(app).depthCm, 10);
  });

  testWidgets('a haste funciona pelo teclado', (tester) async {
    final app = TestApp();
    await app.pump(tester);
    final ruler = find.descendant(
      of: find.byType(RodRuler),
      matching: find.byType(GestureDetector),
    );
    Focus.of(tester.element(ruler)).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    expect(draftOf(app).depthCm, 0.5);
  });

  testWidgets('profundidade menor que a última bloqueia e explica', (
    tester,
  ) async {
    final app = TestApp();
    await app.pump(tester);
    await register(tester, [6, 10]);
    await tester.enterText(find.byType(EditableText).first, '8');
    await tester.pumpAndSettle();

    final blocked = labeled(RegExp('mínimo 10,0 centímetros'));
    expect(blocked, findsOneWidget);
    await tester.tap(blocked);
    await tester.pumpAndSettle();
    expect(draftOf(app).readings, hasLength(2));
  });

  testWidgets('desfazer a conclusão volta ao ponto com as leituras', (
    tester,
  ) async {
    final app = TestApp();
    await app.pump(tester);
    await register(tester, [6, 10, 15]);
    await tester.tap(labeled('Concluir ponto'));
    await tester.pumpAndSettle();
    await tester.tap(labeled('Desfazer conclusão e voltar ao ponto'));
    await tester.pumpAndSettle();
    expect(app.state.points, isEmpty);
    expect(draftOf(app).readings, hasLength(3));
  });

  testWidgets('a animação toca o som, pode ser pulada e já gravou o ponto', (
    tester,
  ) async {
    final app = TestApp();
    await app.pump(tester, animations: true);
    await register(tester, [6, 10]);
    await tester.tap(labeled('Concluir ponto'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(app.sound.plays, 1);
    expect(app.state.points, hasLength(1));
    expect(labeled('Coletar P-02'), findsNothing);

    await tester.tap(labeled(RegExp('Pular animação')));
    await tester.pumpAndSettle();
    expect(labeled('Coletar P-02'), findsOneWidget);
  });

  testWidgets('reabrir com o resumo pendente não repete a animação', (
    tester,
  ) async {
    final app = TestApp(
      state: reduceAll(initialState(), [
        ...registering(sampleDepths),
        PointFinished(pointId: 'p1', finishedAt: december14),
      ]),
    );
    await app.pump(tester, animations: true);
    expect(labeled('Coletar P-02'), findsOneWidget);
    expect(find.textContaining('sem GPS'), findsOneWidget);
    expect(app.sound.plays, 0);
  });

  testWidgets('sem permissão de GPS, explica e tenta de novo', (tester) async {
    final app = TestApp(location: const LocationDenied());
    await app.pump(tester);
    final starts = app.location.starts;
    await tester.tap(labeled('Sem GPS. Ver detalhes'));
    await tester.pumpAndSettle();
    expect(find.text('Localização não permitida'), findsOneWidget);
    await tester.tap(labeled('Tentar de novo'));
    expect(app.location.starts, starts + 1);
  });

  testWidgets('cria um talhão sem nome e continua o ponto', (tester) async {
    final app = TestApp();
    await app.pump(tester);
    await register(tester, [6]);
    await tester.tap(labeled(RegExp('^Trocar talhão')));
    await tester.pumpAndSettle();
    expect(find.text('Talhão 2'), findsOneWidget, reason: 'nome sugerido');
    await tester.tap(labeled('Criar'));
    await tester.pumpAndSettle();
    expect(find.text('Talhão 2'), findsOneWidget);
    expect(draftOf(app).readings, hasLength(1));
  });

  testWidgets('configurar o perfil muda o gráfico e fica salvo', (
    tester,
  ) async {
    final app = TestApp();
    await app.pump(tester);
    await tester.tap(labeled('Configurar perfil ao vivo'));
    await tester.pumpAndSettle();
    await tester.tap(labeled('Mostrar pico do perfil'));
    await tester.tap(labeled('Direita'));
    await tester.pumpAndSettle();
    await tester.tap(labeled('Pronto'));
    await tester.pumpAndSettle();
    expect(app.state.settings.liveChart.showPeak, isFalse);
    await register(tester, sampleDepths);
    expect(find.text('5,5 MPa · 15–20 cm'), findsNothing);
  });

  group('risco de perder dados', () {
    testWidgets('falha ao gravar avisa e some quando resolve', (tester) async {
      final disk = FullDisk();
      final app = TestApp(repository: disk);
      await app.pump(tester);
      expect(find.textContaining('não foi gravada'), findsOneWidget);
      disk.full = false;
      await tester.tap(labeled('Tentar de novo'));
      await tester.pumpAndSettle();
      expect(find.textContaining('não foi gravada'), findsNothing);
    });

    testWidgets('navegador sem armazenamento avisa', (tester) async {
      await TestApp(storage: StorageHealth.unavailable).pump(tester);
      expect(find.textContaining('não permite guardar'), findsOneWidget);
    });
  });
}
