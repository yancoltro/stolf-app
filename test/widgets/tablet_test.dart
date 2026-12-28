import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/app/routes.dart';
import 'package:stolf_app/domain/examples.dart';
import 'package:stolf_app/features/collect/live_profile_card.dart';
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

      testWidgets('deitado, as duas telas ficam em duas colunas', (
        tester,
      ) async {
        final [first, second] = await fieldCards(tester, size.flipped);
        expect(second.top, first.top);
        expect(second.left, greaterThan(first.right));
        await tester.pumpWidget(const SizedBox());

        await TestApp().pump(tester, size: size.flipped);
        final profile = tester.getRect(find.byType(LiveProfileCard));
        expect(profile.left, greaterThan(tester.getRect(register()).right));
      });
    });
  }
}
