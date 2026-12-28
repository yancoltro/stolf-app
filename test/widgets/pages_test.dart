import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:stolf_app/design_system/decimal_keyboard.dart';
import 'package:stolf_app/domain/map_source.dart';
import 'package:stolf_app/features/reports/map_pin.dart';
import 'package:stolf_app/features/reports/terrain_map.dart';
import 'package:stolf_app/app/app_info.dart';
import 'package:stolf_app/app/feature_flags.dart';
import 'package:stolf_app/app/routes.dart';
import 'package:stolf_app/domain/equipment.dart';
import 'package:stolf_app/design_system/surfaces.dart';
import 'package:stolf_app/domain/examples.dart';
import 'package:stolf_app/state/app_event.dart';
import 'package:stolf_app/state/app_state.dart';
import 'package:stolf_app/state/reducer.dart';
import 'package:stolf_app/state/settings.dart';

import '../support/app.dart';
import '../support/fixtures.dart';

AppState withExamples() {
  final examples = exampleData();
  return reduce(
    initialState(),
    ExamplesLoaded(fields: examples.fields, points: examples.points),
  );
}

void main() {
  setUpAll(loadAppFonts);

  final talhao3 = exampleData().fields.first;

  group('relatórios', () {
    testWidgets('vazio oferece os exemplos, que podem ser removidos', (
      tester,
    ) async {
      final app = TestApp();
      await app.pump(tester, location: Routes.reports);
      await tester.tap(labeled('Ver com dados de exemplo'));
      await tester.pumpAndSettle();
      expect(find.text('2 talhões · 28 pontos'), findsOneWidget);
      expect(
        find.text('Última coleta: 6 de 8 pontos acima de 2 MPa'),
        findsOneWidget,
      );

      await tester.tap(labeled('Remover exemplos'));
      await tester.pumpAndSettle();
      expect(find.text('Os relatórios aparecem aqui'), findsOneWidget);
    });

    testWidgets('o "i" explica os talhões e fecha com um toque ou Esc', (
      tester,
    ) async {
      final explanation = find.textContaining('são criados na tela de coleta');
      for (final size in const [smallPhone, phone, desktop]) {
        await TestApp(state: withExamples())
            .pump(tester, size: size, location: Routes.reports);
        expect(explanation, findsNothing);

        await tester.tap(labeled('Sobre os talhões'));
        await tester.pumpAndSettle();
        final bubble = tester.getRect(explanation);
        expect((Offset.zero & size).deflate(16).contains(bubble.topLeft), true);
        expect(size.width - bubble.right, greaterThan(16));
        await tester.tapAt(size.bottomCenter(const Offset(0, -20)));
        await tester.pumpAndSettle();
        expect(explanation, findsNothing);
        expect(find.text('Relatórios'), findsWidgets);

        await tester.tap(labeled('Sobre os talhões'));
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(explanation, findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('a legenda mostra as faixas em MPa, no centro', (tester) async {
      for (final size in const [smallPhone, phone, desktop]) {
        await TestApp(state: withExamples())
            .pump(tester, size: size, location: Routes.reports);
        final first = tester.getRect(find.text('<1 MPa'));
        final last = tester.getRect(find.text('>4 MPa'));
        final card = tester.getRect(labeled(RegExp('^Talhão 3')));
        expect(first.top, last.top);
        for (final range in ['1–2 MPa', '2–4 MPa']) {
          expect(find.text(range), findsOneWidget);
        }
        final names = tester
            .getRect(find.text('Baixa'))
            .expandToInclude(tester.getRect(find.text('Muito alta')));
        final page = tester.getRect(find.byType(PageHeader));
        expect(names.center.dx, closeTo(page.center.dx, 12));
        expect(names.left, greaterThanOrEqualTo(card.left));
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('abre o talhão no ponto mais resistente', (tester) async {
      await TestApp(state: withExamples())
          .pump(tester, location: Routes.fieldReport(talhao3.id));
      expect(find.text('P-08'), findsOneWidget);
      await tester.tap(labeled(RegExp('^Ponto P-02')));
      await tester.pumpAndSettle();
      expect(find.text('P-02'), findsOneWidget);
      await tester.tap(labeled(RegExp('^Média do talhão')));
      await tester.pumpAndSettle();
      expect(find.text('Média dos 8 pontos'), findsOneWidget);
    });

    testWidgets('toque longo compara perfis e Limpar volta a um', (
      tester,
    ) async {
      await TestApp(state: withExamples())
          .pump(tester, location: Routes.fieldReport(talhao3.id));
      await tester.longPress(labeled(RegExp('^Ponto P-01')));
      await tester.pumpAndSettle();
      expect(find.text('Comparando 2 pontos'), findsOneWidget);
      await tester.tap(labeled('Limpar comparação'));
      await tester.pumpAndSettle();
      expect(find.text('P-08'), findsOneWidget);
    });

    testWidgets('mostra a imagem de satélite do lugar dos pontos', (
      tester,
    ) async {
      final app = TestApp(state: withExamples());
      await app.pump(tester, location: Routes.fieldReport(talhao3.id));
      expect(app.mapTiles.requested, isNotEmpty);
      expect(
        app.mapTiles.requested,
        everyElement(contains('/World_Imagery/MapServer/tile/')),
      );
      await tester.tap(labeled(RegExp('^Powered by Esri')));
      expect(app.openedLinks, [Uri.parse('https://www.esri.com')]);
    });

    testWidgets('troca o satélite pelas ruas e guarda a escolha', (
      tester,
    ) async {
      final app = TestApp(state: withExamples());
      await app.pump(tester, location: Routes.fieldReport(talhao3.id));
      await tester.tap(labeled('Configurar mapa'));
      await tester.pumpAndSettle();
      app.mapTiles.requested.clear();
      await tester.tap(labeled('Ruas'));
      await tester.pumpAndSettle();
      expect(app.state.settings.map.background, MapBackground.streets);
      expect(
        app.mapTiles.requested,
        everyElement(startsWith('https://tile.openstreetmap.org/')),
      );
      expect(app.mapTiles.requested, isNotEmpty);
      expect(labeled(RegExp('OpenStreetMap')), findsOneWidget);
    });

    testWidgets('sem a chave da Esri, mostra as ruas e não oferece escolha', (
      tester,
    ) async {
      final app = TestApp(
        state: withExamples(),
        mapTiles: FakeMapTiles(arcgisKey: ''),
      );
      await app.pump(tester, location: Routes.fieldReport(talhao3.id));
      expect(labeled(RegExp('OpenStreetMap')), findsOneWidget);
      await tester.tap(labeled('Configurar mapa'));
      await tester.pumpAndSettle();
      expect(labeled('Satélite'), findsNothing);
    });

    testWidgets('todos os pinos aparecem dentro do mapa', (tester) async {
      for (final size in const [smallPhone, phone, desktop]) {
        await TestApp(state: withExamples())
            .pump(tester, size: size, location: Routes.fieldReport(talhao3.id));
        final map = tester.getRect(find.byType(TerrainMap));
        final pins = find.byType(MapPin);
        expect(pins, findsNWidgets(9));
        for (final pin in pins.evaluate()) {
          final center = tester.getCenter(find.byWidget(pin.widget));
          expect(map.deflate(13).contains(center), isTrue, reason: '$size');
        }
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('mapa em tela cheia aproxima, escolhe e devolve a escolha', (
      tester,
    ) async {
      final app = TestApp(state: withExamples());
      await app.pump(tester, location: Routes.fieldReport(talhao3.id));
      await tester.tap(labeled('Abrir mapa em tela cheia'));
      await tester.pumpAndSettle();
      Offset place(String pin) => tester.getCenter(labeled(RegExp(pin)).last);
      final before = place('^Ponto P-01') - place('^Ponto P-03');
      await tester.tap(labeled('Aproximar'));
      await tester.pumpAndSettle();
      final after = place('^Ponto P-01') - place('^Ponto P-03');
      expect(after.distance, closeTo(before.distance * 2, 2));
      await tester.tap(labeled('Ver tudo'));
      await tester.pumpAndSettle();
      await tester.tap(labeled(RegExp('^Ponto P-02')).last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Ponto P-02: '), findsOneWidget);
      await tester.tap(labeled('Fechar mapa'));
      await tester.pumpAndSettle();
      expect(find.text('P-02'), findsOneWidget);
      expect(app.mapTiles.openSessions, 1);
    });

    group('mapa pequeno e tela cheia mostram o mesmo lugar:', () {
      /// Posição de cada pino em relação ao centro do mapa que está na frente.
      List<Offset> framing(WidgetTester tester) {
        final map = find.byType(TerrainMap).last;
        return [
          for (final pin in const ['Ponto P-01', 'Ponto P-03', 'Ponto P-08'])
            tester.getCenter(
                  find.descendant(of: map, matching: labeled(RegExp('^$pin'))),
                ) -
                tester.getCenter(map),
        ];
      }

      Matcher sameAs(List<Offset> framing) => pairwiseCompare<Offset, Offset>(
        framing,
        (expected, actual) => (expected - actual).distance < 1,
        'a menos de 1 px de',
      );

      Future<void> press(WidgetTester tester, String label) async {
        await tester.tap(labeled(label).last);
        await tester.pumpAndSettle();
      }

      Future<void> drag(WidgetTester tester, Offset offset) async {
        final map = tester.getRect(find.byType(TerrainMap).last);
        await tester.dragFrom(map.topLeft + const Offset(20, 20), offset);
        await tester.pumpAndSettle();
      }

      testWidgets('o ajuste da tela cheia fica ao fechar', (tester) async {
        await TestApp(state: withExamples())
            .pump(tester, location: Routes.fieldReport(talhao3.id));
        final whole = framing(tester);
        await press(tester, 'Abrir mapa em tela cheia');
        await drag(tester, const Offset(60, 45));
        await press(tester, 'Aproximar');
        final adjusted = framing(tester);
        expect(adjusted, isNot(sameAs(whole)));
        await press(tester, 'Fechar mapa');
        expect(framing(tester), sameAs(adjusted));

        await press(tester, 'Abrir mapa em tela cheia');
        expect(framing(tester), sameAs(adjusted));
        await press(tester, 'Fechar mapa');
        await press(tester, 'Ver tudo');
        expect(framing(tester), sameAs(whole));
      });

      testWidgets('a tela cheia abre no lugar ajustado no relatório', (
        tester,
      ) async {
        await TestApp(
          state: withExamples(),
        ).pump(tester, size: desktop, location: Routes.fieldReport(talhao3.id));
        await drag(tester, const Offset(90, 60));
        final adjusted = framing(tester);
        await press(tester, 'Abrir mapa em tela cheia');
        expect(framing(tester), sameAs(adjusted));
      });

      testWidgets('abrir e fechar, ou voltar a Ver tudo, não muda nada', (
        tester,
      ) async {
        await TestApp(state: withExamples())
            .pump(tester, location: Routes.fieldReport(talhao3.id));
        final whole = framing(tester);
        await press(tester, 'Abrir mapa em tela cheia');
        await press(tester, 'Fechar mapa');
        expect(framing(tester), sameAs(whole));

        await press(tester, 'Abrir mapa em tela cheia');
        await press(tester, 'Aproximar');
        await press(tester, 'Ver tudo');
        await press(tester, 'Fechar mapa');
        expect(framing(tester), sameAs(whole));
        expect(labeled('Ver tudo'), findsNothing);
      });

      testWidgets('outra coleta volta a mostrar todos os pontos', (
        tester,
      ) async {
        await TestApp(state: withExamples())
            .pump(tester, location: Routes.fieldReport(talhao3.id));
        await press(tester, 'Abrir mapa em tela cheia');
        await press(tester, 'Aproximar');
        await press(tester, 'Fechar mapa');
        expect(labeled('Ver tudo'), findsOneWidget);
        await press(tester, '02 jun 2026');
        expect(labeled('Ver tudo'), findsNothing);
        final map = tester.getRect(find.byType(TerrainMap));
        for (final pin in find.byType(MapPin).evaluate()) {
          final center = tester.getCenter(find.byWidget(pin.widget));
          expect(map.deflate(13).contains(center), isTrue);
        }
      });
    });

    testWidgets('no celular, arrastar sobre o mapa rola a página', (
      tester,
    ) async {
      await TestApp(state: withExamples()).pump(
        tester,
        size: smallPhone,
        location: Routes.fieldReport(talhao3.id),
      );
      final before = tester.getTopLeft(find.byType(TerrainMap));
      await tester.dragFrom(
        tester.getRect(find.byType(TerrainMap)).topLeft + const Offset(40, 90),
        const Offset(0, -80),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byType(TerrainMap)).dy,
        lessThan(before.dy),
      );
      expect(labeled('Ver tudo'), findsNothing);
    });

    testWidgets('no computador, arrastar move o mapa e Ver tudo volta', (
      tester,
    ) async {
      await TestApp(
        state: withExamples(),
      ).pump(tester, size: desktop, location: Routes.fieldReport(talhao3.id));
      Offset place() => tester.getCenter(labeled(RegExp('^Ponto P-01')));
      final before = place();
      await tester.dragFrom(
        tester.getRect(find.byType(TerrainMap)).topLeft + const Offset(20, 20),
        const Offset(90, 60),
      );
      await tester.pumpAndSettle();
      expect((place() - before).distance, greaterThan(50));
      await tester.tap(labeled('Ver tudo'));
      await tester.pumpAndSettle();
      expect((place() - before).distance, lessThan(1));
    });

    testWidgets('sem internet, avisa e mantém os pinos', (tester) async {
      final app = TestApp(state: withExamples());
      await app.pump(tester, location: Routes.fieldReport(talhao3.id));
      app.mapTiles.failing.value = true;
      await tester.pumpAndSettle();
      expect(find.textContaining('Não foi possível carregar'), findsOneWidget);
      expect(find.byType(MapPin), findsNWidgets(9));
      app.mapTiles.requested.clear();
      await tester.tap(labeled('Tentar de novo'));
      await tester.pumpAndSettle();
      expect(app.mapTiles.requested, isNotEmpty);
      app.mapTiles.failing.value = false;
      await tester.pumpAndSettle();
      expect(find.textContaining('Não foi possível carregar'), findsNothing);
    });

    testWidgets('um só ponto aparece no centro do mapa', (tester) async {
      final app = TestApp(state: initialState().copyWith(points: [point()]));
      await app.pump(tester, location: Routes.fieldReport('talhao-1'));
      final map = tester.getRect(find.byType(TerrainMap));
      final pin = tester.getCenter(find.byType(MapPin));
      expect((pin - map.center).distance, lessThan(20));
      expect(app.mapTiles.requested, everyElement(contains('/tile/18/')));
    });

    testWidgets('sem nenhum GPS, não abre mapa nem pede imagens', (
      tester,
    ) async {
      final app = TestApp(
        state: initialState().copyWith(
          points: [point(location: null), point(number: 2, location: null)],
        ),
      );
      await app.pump(tester, location: Routes.fieldReport('talhao-1'));
      expect(find.text('Nenhum ponto com GPS nesta coleta'), findsOneWidget);
      expect(find.byType(MapPin), findsNWidgets(3));
      expect(labeled('Abrir mapa em tela cheia'), findsNothing);
      expect(app.mapTiles.requested, isEmpty);
    });

    testWidgets('troca a data da coleta', (tester) async {
      await TestApp(state: withExamples())
          .pump(tester, location: Routes.fieldReport(talhao3.id));
      await tester.tap(labeled('02 jun 2026'));
      await tester.pumpAndSettle();
      expect(find.textContaining('02 jun, '), findsOneWidget);
    });

    testWidgets('intervalo personalizado só aceita valores possíveis', (
      tester,
    ) async {
      final app = TestApp(state: withExamples());
      await app.pump(tester, location: Routes.fieldReport(talhao3.id));
      await tester.tap(labeled('Configurar mapa'));
      await tester.pumpAndSettle();
      await tester.tap(labeled(RegExp('^Intervalo personalizado')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).last, '35');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('0–35 cm', findRichText: true),
        findsOneWidget,
      );
      await tester.enterText(find.byType(EditableText).first, '50');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('0–35 cm', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('fechar a explicação do gráfico mantém a folha aberta', (
      tester,
    ) async {
      await TestApp(state: withExamples())
          .pump(tester, location: Routes.fieldReport(talhao3.id));
      await tester.tap(labeled('Configurar gráfico'));
      await tester.pumpAndSettle();
      await tester.tap(labeled('Sobre estas configurações'));
      await tester.pumpAndSettle();
      expect(find.textContaining('vale para todos os pontos'), findsOneWidget);
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.textContaining('vale para todos os pontos'), findsNothing);
      expect(find.text('Exibição do gráfico'), findsOneWidget);
    });

    testWidgets('configurações do gráfico valem na hora', (tester) async {
      final app = TestApp(state: withExamples());
      await app.pump(tester, location: Routes.fieldReport(talhao3.id));
      await tester.tap(labeled('Configurar gráfico'));
      await tester.pumpAndSettle();
      await tester.tap(labeled('Barras'));
      await tester.tap(labeled('10 cm'));
      await tester.tap(labeled('4 MPa'));
      await tester.pumpAndSettle();
      final settings = app.state.settings.reportChart;
      expect(settings.type, ChartType.bars);
      expect(settings.layerCm, 10);
      expect(settings.criticalMpa, 4);
      expect(labeled('Unir os pontos'), findsNothing);
    });

    testWidgets('gráfico em tela cheia aproxima e volta', (tester) async {
      await TestApp(state: withExamples())
          .pump(tester, location: Routes.fieldReport(talhao3.id));
      await tester.tap(labeled(RegExp('Abrir em tela cheia')));
      await tester.pumpAndSettle();
      expect(find.text('0–40 cm'), findsOneWidget);
      await tester.tap(labeled('Aumentar zoom'));
      await tester.pumpAndSettle();
      expect(find.text('0–40 cm'), findsNothing);
      await tester.tap(labeled('Ver tudo'));
      await tester.pumpAndSettle();
      expect(find.text('0–40 cm'), findsOneWidget);
    });

    testWidgets('talhão inexistente oferece a volta', (tester) async {
      await TestApp().pump(tester, location: Routes.fieldReport('nada'));
      expect(
        find.text('Este talhão não tem pontos coletados.'),
        findsOneWidget,
      );
    });
  });

  group('equipamentos', () {
    testWidgets('sem a feature, o cadastro fica como "em breve"', (
      tester,
    ) async {
      await TestApp().pump(tester, location: Routes.newEquipment);
      expect(find.text('em breve'), findsOneWidget);
      expect(find.text('Novo equipamento'), findsOneWidget);
      expect(find.text('Salvar equipamento'), findsNothing);
    });

    testWidgets('o "i" explica os equipamentos, com e sem o cadastro', (
      tester,
    ) async {
      for (final (flags, text) in const [
        (FeatureFlags(), 'Todas as coletas usam o Stolf padrão.'),
        (
          FeatureFlags(customEquipment: true),
          'O equipamento marcado é usado nas próximas coletas.',
        ),
      ]) {
        await TestApp(flags: flags).pump(tester, location: Routes.equipment);
        expect(find.text(text), findsNothing);
        await tester.tap(labeled('Sobre os equipamentos'));
        await tester.pumpAndSettle();
        expect(find.text(text), findsOneWidget);
        await tester.tapAt(const Offset(195, 600));
        await tester.pumpAndSettle();
        expect(find.text(text), findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('os títulos das abas ficam na mesma altura', (tester) async {
      final tops = <double>{};
      for (final (location, title) in const [
        (Routes.reports, 'Relatórios'),
        (Routes.equipment, 'Equipamentos'),
        (Routes.export, 'Exportar'),
      ]) {
        await TestApp(state: withExamples()).pump(tester, location: location);
        final header = find.descendant(
          of: find.byType(PageHeader),
          matching: find.text(title),
        );
        tops.add(tester.getTopLeft(header).dy);
        await tester.pumpWidget(const SizedBox());
      }
      expect(tops, hasLength(1));
    });

    testWidgets('com a feature, cadastra e passa a usar', (tester) async {
      final app = TestApp(flags: const FeatureFlags(customEquipment: true));
      await app.pump(tester, location: Routes.equipment);
      await tester.tap(labeled('Novo equipamento'));
      await tester.pumpAndSettle();

      await tester.tap(labeled('Salvar equipamento'));
      await tester.pumpAndSettle();
      expect(find.text('Dê um nome ao aparelho'), findsOneWidget);

      for (final (index, text) in const [
        'Stolf caseiro',
        '3',
        '3,5',
        '50',
        '13',
      ].indexed) {
        await tester.enterText(find.byType(EditableText).at(index), text);
      }
      await tester.pumpAndSettle();
      expect(find.text('R = 4,90 + 5,22 N'), findsOneWidget);

      await tester.tap(labeled('Salvar equipamento'));
      await tester.pumpAndSettle();
      expect(app.state.activeEquipment, isA<CustomEquipment>());
      expect(find.text('Stolf caseiro'), findsOneWidget);
      expect(find.text('PADRÃO'), findsOneWidget);
    });
  });

  testWidgets('só os campos de número pedem o teclado numérico', (
    tester,
  ) async {
    final app = TestApp(
      state: withExamples(),
      flags: const FeatureFlags(customEquipment: true),
    );
    await app.pump(tester, location: Routes.newEquipment);
    List<bool> marked() => [
      for (final field in find.byType(TextField).evaluate())
        tester.getSemantics(find.byWidget(field.widget)).identifier ==
            decimalFieldIdentifier,
    ];
    expect(marked(), [false, true, true, true, true]);
    await tester.pumpWidget(const SizedBox());

    await app.pump(tester, location: Routes.collect);
    expect(marked(), [true]);
  });

  group('exportar', () {
    testWidgets('gera o CSV da coleta com as opções marcadas', (tester) async {
      final app = TestApp(
        state: reduceAll(initialState(), [
          ...registering(sampleDepths),
          PointFinished(pointId: 'p1', finishedAt: december14),
        ]),
      );
      await app.pump(tester, location: Routes.export);
      expect(find.text('Talhão 1 · hoje'), findsOneWidget);
      expect(find.text('4 linhas'), findsOneWidget);
      await tester.tap(labeled('Leituras brutas (golpe e profundidade)'));
      await tester.pumpAndSettle();
      await tester.tap(labeled('Exportar e compartilhar'));
      await tester.pump();
      expect(app.exporter.exported.single.map((file) => file.name), [
        'stolf_talhao1_2026-12-14.csv',
        'leituras_brutas.csv',
      ]);
      expect(
        find.text('Pronto para WhatsApp, e-mail ou Drive'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 7));
    });

    testWidgets('sem chave do Google, o Drive fica como "em breve"', (
      tester,
    ) async {
      await TestApp(state: withExamples())
          .pump(tester, location: Routes.export);
      expect(labeled('Google Drive, em breve'), findsOneWidget);
    });

    testWidgets('com a chave, entra e envia para a pasta escolhida', (
      tester,
    ) async {
      final drive = FakeDrive();
      final app = TestApp(state: withExamples(), drive: drive);
      await app.pump(tester, location: Routes.export);
      expect(drive.prepared, 0);
      await tester.tap(labeled('Google Drive'));
      await tester.pumpAndSettle();
      expect(drive.prepared, 1);
      await tester.tap(labeled('Entrar e enviar para o Drive'));
      await tester.pump();
      await tester.pump();
      expect(drive.uploads.single.folder, 'stolfapp');
      expect(drive.uploads.single.documents.single.tabs, hasLength(2));
      expect(find.text('produtor@example.com'), findsOneWidget);
      await tester.pump(const Duration(seconds: 7));
    });

    testWidgets('falha do Drive é explicada', (tester) async {
      final app = TestApp(
        state: withExamples(),
        drive: FakeDrive()..fails = true,
      );
      await app.pump(tester, location: Routes.export);
      await tester.tap(labeled('Google Drive'));
      await tester.pumpAndSettle();
      await tester.tap(labeled('Entrar e enviar para o Drive'));
      await tester.pump();
      await tester.pump();
      expect(
        find.text('Não foi possível acessar o Google Drive'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 7));
    });
  });

  group('sobre', () {
    testWidgets('mostra a versão e expande as referências', (tester) async {
      await TestApp().pump(tester, location: Routes.about);
      expect(find.text('Versão $appVersion'), findsOneWidget);
      expect(find.textContaining('VAZ, C. M. P.'), findsNothing);
      final more = labeled('Ver todas as 14 referências');
      await tester.ensureVisible(more);
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(find.textContaining('VAZ, C. M. P.'), findsOneWidget);
    });

    test('a versão mostrada é a do pubspec', () {
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('version: $appVersion+'),
      );
    });
  });

  testWidgets('a abertura segue sozinha para a coleta', (tester) async {
    await TestApp().pump(tester, location: Routes.splash, animations: true);
    expect(find.text('Novo ponto'), findsOneWidget);
  });

  group('cabe em qualquer tela', () {
    const screens = {
      'celular': phone,
      'celular pequeno': smallPhone,
      'celular deitado': Size(740, 360),
      'tablet': Size(820, 1180),
      'computador': desktop,
    };
    final pages = [
      Routes.collect,
      Routes.reports,
      Routes.fieldReport(exampleData().fields.first.id),
      Routes.equipment,
      Routes.newEquipment,
      Routes.export,
      Routes.about,
    ];
    for (final MapEntry(key: name, value: size) in screens.entries) {
      testWidgets('$name, com texto normal e ampliado', (tester) async {
        for (final page in pages) {
          for (final scale in [1.0, 2.0]) {
            await TestApp(
              state: withExamples(),
              flags: const FeatureFlags(customEquipment: true),
            ).pump(tester, size: size, location: page, textScale: scale);
            expect(
              tester.takeException(),
              isNull,
              reason: '$page em $size, texto x$scale',
            );
            await tester.pumpWidget(const SizedBox());
          }
        }
      });
    }
  });
}
