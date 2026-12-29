import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/decimal_math.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/allocate.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pricing_fixtures.dart';

List<Decimal> shares(
  String total,
  List<String> bases, [
  List<int>? quantities,
]) => allocate(
  d(total),
  bases.map(d).toList(),
  quantities ?? List.filled(bases.length, 1),
);

List<Decimal> values(List<String> texts) => texts.map(d).toList();

void main() {
  for (final (name, total, bases, quantities, expected) in [
    (
      'centavo restante para a maior fração',
      '5.20',
      ['85.20', '20.00'],
      null,
      ['4.21', '0.99'],
    ),
    (
      'empate vai para o primeiro',
      '0.02',
      ['1', '1', '1'],
      null,
      ['0.01', '0.01', '0'],
    ),
    (
      'base zero usa a quantidade',
      '1.00',
      ['0', '0'],
      [3, 1],
      ['0.75', '0.25'],
    ),
    ('um item recebe tudo', '10.01', ['7.33'], null, ['10.01']),
    (
      'total menor que os itens',
      '0.01',
      ['1', '5', '2'],
      null,
      ['0', '0.01', '0'],
    ),
    (
      'resto exato, não dízima cortada',
      '0.01',
      ['1000000000000000000000000000000', '1000000000000000000000000000001'],
      null,
      ['0', '0.01'],
    ),
    ('total zero não distribui', '0', ['0'], [1], ['0']),
  ]) {
    test('RF-M007-01: $name', () {
      expect(shares(total, bases, quantities), values(expected));
    });
  }

  test('RN-M007-07: empate com mais de 32 itens fica com os primeiros', () {
    final result = shares('0.10', List.filled(40, '1'));
    expect(result, [...List.filled(10, d('0.01')), ...List.filled(30, d('0'))]);
  });

  test('RF-M007-01: com 100 itens a soma é sempre o total', () {
    final bases = [for (var i = 0; i < 100; i++) '${i % 7 + 1}.33'];
    for (final total in ['0', '0.99', '1234567.89', '99999999999.99']) {
      final sum = shares(total, bases).reduce(addDecimals);
      expect(sum, d(total));
    }
  });
}
