import 'package:flutter_test/flutter_test.dart';
import 'package:stolf_app/core/format.dart';
import 'package:stolf_app/core/local_date.dart';

void main() {
  group('formatação em pt-BR', () {
    test('usa vírgula decimal', () {
      expect(decimal(4.6, 1), '4,6');
      expect(decimal(5.6, 2), '5,60');
      expect(megapascals(5.46), '5,5 MPa');
      expect(coordinate(-22.72512), '-22,7251');
    });

    test('esconde a casa decimal quando ela é zero', () {
      expect(compact(23), '23');
      expect(compact(12.5), '12,5');
      expect(depthRange(15, 20), '15–20 cm');
      expect(depthRange(0, 2.5), '0–2,5 cm');
    });

    test('rótulo do ponto tem pelo menos dois dígitos', () {
      expect(pointLabel(8), 'P-08');
      expect(pointLabel(112), 'P-112');
    });

    test('concorda em número', () {
      expect(counted(1, 'ponto', 'pontos'), '1 ponto');
      expect(counted(0, 'ponto', 'pontos'), '0 pontos');
      expect(counted(8, 'ponto', 'pontos'), '8 pontos');
    });

    test('lê vírgula ou ponto e recusa o resto', () {
      expect(parseDecimal('12,5'), 12.5);
      expect(parseDecimal(' 12.5 '), 12.5);
      expect(parseDecimal(''), isNull);
      expect(parseDecimal('1,2,3'), isNull);
      expect(parseDecimal('NaN'), isNull);
      expect(parseDecimal('Infinity'), isNull);
    });
  });

  group('LocalDate', () {
    test('formata para telas e arquivos', () {
      const date = LocalDate(2026, 12, 4);
      expect(date.full, '04 dez 2026');
      expect(date.dayAndMonth, '04 dez');
      expect(date.iso, '2026-12-04');
    });

    test('lê de volta o que grava e recusa datas impossíveis', () {
      expect(LocalDate.tryParse('2026-12-04'), const LocalDate(2026, 12, 4));
      expect(LocalDate.tryParse('2026-13-04'), isNull);
      expect(LocalDate.tryParse('04/12/2026'), isNull);
    });

    test('ordena por calendário', () {
      final dates = [
        const LocalDate(2026, 12, 14),
        const LocalDate(2025, 12, 31),
        const LocalDate(2026, 6, 2),
      ]..sort();
      expect(dates.map((date) => date.iso), [
        '2025-12-31',
        '2026-06-02',
        '2026-12-14',
      ]);
    });

    test('coleta à noite fica no dia local', () {
      expect(
        LocalDate.of(DateTime(2026, 12, 14, 23, 50)),
        const LocalDate(2026, 12, 14),
      );
    });
  });
}
