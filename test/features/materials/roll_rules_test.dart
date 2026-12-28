import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/decimal_math.dart';
import 'package:controla_fluxo_3d/features/materials/domain/roll.dart';
import 'package:controla_fluxo_3d/features/materials/domain/roll_rules.dart';
import 'package:flutter_test/flutter_test.dart';

Decimal d(String value) => Decimal(value);

RollCost roll(String price, String shipping, String weight) =>
    (purchasePrice: d(price), shippingCost: d(shipping), netWeight: d(weight));

void main() {
  test('CA-M005-01: R\$ 100,00 + R\$ 10,00 em 1.000 g', () {
    final sample = roll('100.00', '10.00', '1000.00');
    expect(rollTotalCost(sample), d('110'));
    expect(rollCostPerGram(sample), d('0.11'));
    expect(rollCostPerKg(sample), d('110'));
  });

  test('CA-M005-02: 750 g de um rolo de R\$ 100,00 custam exatamente 100', () {
    final sample = roll('100.00', '0.00', '750.00');
    expect(rollCostPerGram(sample), d('0.1333333333'));
    expect(rollCostFor(sample, d('750')), d('100'));
  });

  test('CA-M005-03: a cópia para o custo padrão tem 6 casas', () {
    expect(defaultCostFrom(roll('100.00', '0.00', '750.00')), d('133.333333'));
  });

  test('RN-M005-01: custo zero é válido', () {
    expect(rollCostPerKg(roll('0.00', '0.00', '1000.00')), d('0'));
  });

  test('RN-M005-01: os máximos com 0,01 g cabem no custo padrão', () {
    final cost = defaultCostFrom(roll('999999.99', '999999.99', '0.01'));
    expect(cost, d('199999998000'));
    expect(compareDecimals(cost, d('999999999999')), -1);
  });

  // A mesma tabela do pgTAP do web, que prova a coluna usada para ordenar.
  for (final (price, shipping, weight, expected) in [
    ('100.00', '10.00', '1000.00', '0.11'),
    ('100.00', '0.00', '750.00', '0.133333'),
    ('80.00', '20.00', '750.00', '0.133333'),
    ('0.00', '0.00', '1000.00', '0'),
    ('2.00', '0.00', '3.00', '0.666667'),
    ('999999.99', '999999.99', '0.01', '199999998'),
    ('50.00', '0.50', '0.50', '101'),
  ]) {
    test('RN-M005-01: $price + $shipping em $weight g por grama', () {
      final perGram = rollCostPerGram(roll(price, shipping, weight));
      expect(roundDecimal(perGram, 6), d(expected));
    });
  }

  for (final (brand, color, title, label) in [
    ('Voolt', 'Preto', 'PLA Preto', 'PLA · Voolt · Preto'),
    (null, 'Preto', 'PLA Preto', 'PLA · Preto'),
    ('Voolt', null, 'PLA', 'PLA · Voolt'),
    (null, null, 'PLA', 'PLA'),
    ('', '', 'PLA', 'PLA'),
  ]) {
    test('RN-M005-02: marca $brand e cor $color', () {
      expect(rollTitle(materialName: 'PLA', color: color), title);
      expect(rollLabel(materialName: 'PLA', brand: brand, color: color), label);
    });
  }
}
