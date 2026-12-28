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
      test('RN-M007-03: $name $a e $b', () {
        expect(operation(d(a), d(b)), d(result));
      });
    }
  }

  group('RN-M007-03: 60 dígitos significativos, como o web', () {
    String zeros(int count) => '0' * count;
    String nines(int count) => '9' * count;

    // Valores esperados gerados com o decimal.js do repositório web.
    final kept = '1${zeros(59)}4'; // 61 dígitos, arredonda para baixo
    final half = '1${zeros(59)}5'; // 61 dígitos, meio exato

    table('soma', addDecimals, [
      (kept, '0', '1${zeros(60)}'),
      (half, '0', '1${zeros(58)}10'),
      ('-$half', '0', '-1${zeros(58)}10'),
    ]);

    table('subtrai', subtractDecimals, [
      ('1${zeros(61)}', '1', '1${zeros(61)}'),
      ('1', '0.${zeros(60)}1', '1'),
    ]);

    table('multiplica', multiplyDecimals, [
      ('1${zeros(30)}1', '1${zeros(30)}1', '1${zeros(30)}2${zeros(31)}'),
      ('-0.${nines(31)}', nines(31), '-${nines(30)}8'),
    ]);

    // O quociente vai a 60 dígitos antes de ir à escala pedida: sem o primeiro
    // arredondamento, o resultado seria zero.
    for (final (a, result) in [
      ('0.4${nines(60)}', '1'),
      ('-0.4${nines(60)}', '-1'),
    ]) {
      test('RN-M007-03: dois arredondamentos na divisão de $a', () {
        expect(divideDecimals(d(a), d('1'), scale: 0), d(result));
      });
    }

    test('RN-M007-03: divide além de 60 casas não inventa dígitos', () {
      expect(divideDecimals(d('2'), d('3'), scale: 70), d('0.${'6' * 59}7'));
    });

    for (final (a, b, quotient, remainder) in [
      ('2${zeros(61)}1', '3', '${'6' * 59}7${zeros(2)}', '0'),
      (
        '-2${zeros(61)}1',
        '7',
        '-28571428571428571428571428571428571428571428571428571428571400',
        '-5',
      ),
    ]) {
      test('RN-M007-03: quociente e resto de $a por $b', () {
        expect(divideWithRemainder(d(a), d(b)), (d(quotient), d(remainder)));
      });
    }

    test('RN-M007-03: comparar e arredondar não limitam os dígitos', () {
      expect(compareDecimals(d(half), d(kept)), 1);
      expect(roundDecimal(d('$half.555'), 2), d('$half.56'));
      expect(ceilDecimal(d('$half.001'), 2), d('$half.01'));
    });
  });
}
