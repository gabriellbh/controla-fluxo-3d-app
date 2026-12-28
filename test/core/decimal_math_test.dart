import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/decimal_math.dart';
import 'package:flutter_test/flutter_test.dart';

Decimal d(String value) => Decimal(value);

void main() {
  void table(
    String name,
    Decimal Function(Decimal, Decimal) operation,
    List<(String, String, String)> cases,
  ) {
    for (final (a, b, result) in cases) {
      test('RN-M001-02: $name $a e $b', () {
        expect(operation(d(a), d(b)), d(result));
      });
    }
  }

  for (final (a, b, result) in [
    ('1', '2', -1),
    ('2.00', '2', 0),
    ('10', '9.99', 1),
    ('12345678901234567.89', '12345678901234567.88', 1),
  ]) {
    test('RN-M001-02: compara $a com $b', () {
      expect(compareDecimals(d(a), d(b)), result);
    });
  }

  table('soma', addDecimals, [
    ('0.1', '0.2', '0.3'),
    ('12345678901234567.89', '0.01', '12345678901234567.9'),
    (
      '999999999999999999999999.999999',
      '0.000001',
      '1000000000000000000000000',
    ),
    ('0.00', '0', '0'),
  ]);

  table('subtrai', subtractDecimals, [
    ('0.3', '0.1', '0.2'),
    ('1', '1.00', '0'),
    ('1', '2.5', '-1.5'),
    ('12345678901234567.89', '0.01', '12345678901234567.88'),
  ]);

  table('multiplica', multiplyDecimals, [
    ('0.1', '0.2', '0.02'),
    ('100.00', '750', '75000'),
    ('12345678901234567.89', '1000', '12345678901234567890'),
    ('0.000001', '0.000001', '0.000000000001'),
  ]);

  table('divide', divideDecimals, [
    ('2400.00', '6000', '0.4'),
    ('2000', '6000', '0.3333333333'),
    ('2', '3', '0.6666666667'),
    ('-2', '3', '-0.6666666667'),
    ('12345678901234567.89', '1', '12345678901234567.89'),
  ]);

  test('RN-M001-02: divide com outra quantidade de casas', () {
    expect(divideDecimals(d('1'), d('8'), scale: 2), d('0.13'));
  });

  test('RN-M001-02: dividir por zero é erro', () {
    expect(() => divideDecimals(d('1'), d('0.00')), throwsArgumentError);
    expect(() => divideWithRemainder(d('1'), d('0')), throwsArgumentError);
  });

  for (final (a, b, quotient, remainder) in [
    ('7', '2', '3', '1'),
    ('-7', '2', '-3', '-1'),
    ('1', '0.3', '3', '0.1'),
  ]) {
    test('RN-M001-02: quociente e resto de $a por $b', () {
      expect(divideWithRemainder(d(a), d(b)), (d(quotient), d(remainder)));
    });
  }

  for (final (value, result) in [
    ('0.005', '0.01'),
    ('0.00499', '0'),
    ('17.754', '17.75'),
    ('-0.005', '-0.01'),
    ('-1.234', '-1.23'),
    ('-0.001', '0'),
  ]) {
    test('RN-M001-02: arredonda $value para $result', () {
      expect(roundDecimal(d(value), 2), d(result));
    });
  }

  test('RN-M001-02: arredonda com outra quantidade de casas', () {
    expect(roundDecimal(d('10.2021052631'), 6), d('10.202105'));
  });

  for (final (value, result) in [
    ('17.7501', '17.76'),
    ('17.75', '17.75'),
    ('0.000001', '0.01'),
    ('-1.239', '-1.23'),
    ('-0.001', '0'),
  ]) {
    test('RN-M001-02: sobe $value para $result', () {
      expect(ceilDecimal(d(value), 2), d(result));
    });
  }
}
