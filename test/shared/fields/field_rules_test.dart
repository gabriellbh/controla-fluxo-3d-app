import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/sao_paulo.dart';
import 'package:controla_fluxo_3d/shared/fields/field_rules.dart';
import 'package:flutter_test/flutter_test.dart';

String? _number(
  String text, {
  int decimals = 2,
  bool required = false,
  bool positive = false,
  String? max,
}) => decimalError(
  parseDecimal(text, decimals: decimals),
  decimals: decimals,
  required: required,
  positive: positive,
  max: max == null ? null : Decimal(max),
);

void main() {
  group('RF-M003-22: mensagens', () {
    for (final (text, message) in [
      ('1234.56', 'Use vírgula para as casas decimais.'),
      ('1.23,4', 'Use vírgula para as casas decimais.'),
      ('abc', 'Informe um número válido.'),
      ('1,234', 'Use até 2 casas decimais.'),
      ('-1', 'Informe um valor maior ou igual a zero.'),
    ]) {
      test('"$text": $message', () => expect(_number(text), message));
    }

    test('zero onde não pode', () {
      expect(_number('0', positive: true), 'Informe um valor maior que zero.');
      expect(_number('0'), isNull);
    });

    test('obrigatório vazio e opcional vazio', () {
      expect(_number('', required: true), 'Preencha este campo.');
      expect(_number(''), isNull);
    });

    test('acima do máximo', () {
      expect(
        _number('1000000', max: '999999.99'),
        'Informe um valor até 999.999,99.',
      );
      expect(_number('999999,99', max: '999999.99'), isNull);
    });

    test('decimal em campo inteiro', () {
      expect(_number('1,5', decimals: 0), 'Use um número inteiro.');
    });

    test('texto obrigatório e tamanho', () {
      expect(textError('  ', required: true), 'Preencha este campo.');
      expect(textError('', maxLength: 5), isNull);
      expect(textError('abcdef', maxLength: 5), 'Use até 5 caracteres.');
    });
  });

  group('RF-M003-16: duração', () {
    test('as duas vazias é não informado', () {
      expect(readDuration('', ''), (minutes: null, error: null));
      expect(readDuration('', '', required: true), (
        minutes: null,
        error: 'Preencha este campo.',
      ));
    });

    test('uma vazia vale zero', () {
      expect(readDuration('5', ''), (minutes: 300, error: null));
      expect(readDuration('', '30'), (minutes: 30, error: null));
    });

    test('minutos acima de 59 e texto que não é número', () {
      expect(readDuration('1', '60'), (
        minutes: null,
        error: 'Use minutos de 0 a 59.',
      ));
      expect(readDuration('a', '1'), (
        minutes: null,
        error: 'Informe um número válido.',
      ));
    });

    test('as duas partes voltam ao texto', () {
      expect(durationTexts(330), ('5', '30'));
      expect(durationTexts(30), ('0', '30'));
      expect(durationTexts(null), ('', ''));
    });
  });

  group('RF-M003-16: data', () {
    test('obrigatória, mínima e futura', () {
      expect(dateError(null, required: true), 'Preencha este campo.');
      expect(dateError(null), isNull);
      expect(
        dateError('1999-12-31', min: '2000-01-01'),
        'Informe uma data a partir de 01/01/2000.',
      );
      expect(
        dateError('2026-12-29', max: '2026-12-28'),
        'A data não pode ser futura.',
      );
      expect(dateError('2026-12-28', max: '2026-12-28'), isNull);
    });

    test('"hoje" é o de São Paulo', () {
      expect(
        todayInSaoPaulo(() => DateTime.utc(2026, 12, 29, 2, 59)),
        '2026-12-28',
      );
      expect(
        todayInSaoPaulo(() => DateTime.utc(2026, 12, 29, 3)),
        '2026-12-29',
      );
    });
  });
}
