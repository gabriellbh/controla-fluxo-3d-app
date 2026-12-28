import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

ParseResult _ok(String value) => ParsedDecimal(Decimal(value));

void main() {
  group('parseDecimal', () {
    for (final (text, value) in [
      ('1234,5', '1234.50'),
      ('1.234,50', '1234.50'),
      ('R\$ 1.234,50', '1234.50'),
      ('R\$\u00a01.234,50', '1234.50'),
      ('  1234,56  ', '1234.56'),
      ('1.234', '1234.00'),
      ('1.234.567', '1234567.00'),
      ('0', '0.00'),
      ('007,1', '7.10'),
      (',5', '0.50'),
      ('5,', '5.00'),
      ('-0', '0.00'),
    ]) {
      test('RN-M001-02: lê "$text" como $value', () {
        expect(parseDecimal(text, decimals: 2), _ok(value));
      });
    }

    test('RN-M001-02: não perde precisão além do double', () {
      expect(
        parseDecimal('12.345.678.901.234.567,89', decimals: 2),
        _ok('12345678901234567.89'),
      );
    });

    for (final (reason, texts) in [
      (
        ParseFailure.decimalSeparator,
        [
          '1234.56',
          '1.23,4',
          '1,234.56',
          '1,2,3',
          '12.34',
          '0.500',
          '1234.567,0',
        ],
      ),
      (
        ParseFailure.invalid,
        [
          'abc',
          '12a',
          '1e5',
          'R\$',
          ',',
          '.',
          '-',
          '--1',
          '1 2',
          'NaN',
          'Infinity',
        ],
      ),
      (ParseFailure.tooManyDecimals, ['1,234', '1,500']),
      (ParseFailure.negative, ['-1', '-R\$ 1,00', 'R\$ -1,00']),
    ]) {
      for (final text in texts) {
        test('RN-M001-02: "$text" é recusado (${reason.name})', () {
          expect(parseDecimal(text, decimals: 2), ParseError(reason));
        });
      }
    }

    test('RN-M001-02: o limite de casas é do campo', () {
      expect(parseDecimal('10,202105', decimals: 6), _ok('10.202105'));
      expect(parseDecimal('12', decimals: 0), _ok('12'));
      expect(
        parseDecimal('12,1', decimals: 0),
        const ParseError(ParseFailure.tooManyDecimals),
      );
    });

    test('RN-M001-02: aceita negativo onde o campo permite', () {
      expect(
        parseDecimal('-R\$ 1.234,56', decimals: 2, allowNegative: true),
        _ok('-1234.56'),
      );
    });

    for (final text in ['', '   ']) {
      test('RN-M001-02: vazio "$text" é não informado, não zero', () {
        expect(parseDecimal(text, decimals: 2), const ParsedDecimal(null));
      });
    }

    for (final (reason, message) in [
      (ParseFailure.decimalSeparator, 'Use vírgula para as casas decimais.'),
      (ParseFailure.invalid, 'Informe um número válido.'),
      (ParseFailure.tooManyDecimals, 'Use até 2 casas decimais.'),
      (ParseFailure.negative, 'Informe um valor maior ou igual a zero.'),
    ]) {
      test('RN-M001-02: mensagem de ${reason.name}', () {
        expect(parseFailureMessage(reason, 2), message);
      });
    }
  });

  group('toInputText', () {
    for (final (value, decimals, text) in [
      ('1234.5', 2, '1234,50'),
      ('1234', 2, '1234,00'),
      ('-0.5', 2, '-0,50'),
      ('10.202105', 2, '10,202105'),
      ('10.200000', 2, '10,20'),
      ('12345678901234567.89', 2, '12345678901234567,89'),
      ('7', 0, '7'),
    ]) {
      test('RN-M001-02: $value com $decimals casas vira $text', () {
        expect(toInputText(Decimal(value), decimals), text);
      });
    }

    test('RN-M001-02: não informado vira campo vazio', () {
      expect(toInputText(null, 2), '');
    });
  });

  group('isDecimal', () {
    for (final text in ['0', '12', '1234.50', '0.000001', '-3', '-0.5']) {
      test('RN-M001-02: aceita $text', () => expect(isDecimal(text), isTrue));
    }

    for (final text in [
      '',
      ' ',
      'NaN',
      'Infinity',
      '-Infinity',
      '1e5',
      '1,5',
      '.5',
      '5.',
      '+1',
      ' 1',
      'abc',
    ]) {
      test('RN-M001-02: recusa "$text"', () {
        expect(isDecimal(text), isFalse);
        expect(() => Decimal(text), throwsFormatException);
      });
    }
  });
}
