import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/app/app_info.dart';
import 'package:stolf_app/app/feature_flags.dart';
import 'package:stolf_app/app/routes.dart';
import 'package:stolf_app/domain/equipment.dart';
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
