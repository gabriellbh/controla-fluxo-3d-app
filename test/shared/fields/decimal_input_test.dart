import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/shared/fields/decimal_field_controller.dart';
import 'package:controla_fluxo_3d/shared/fields/decimal_input_formatter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Simula o teclado: troca a seleção de [before] por [inserted].
String _input(
  String before,
  String inserted, {
  bool integer = false,
  TextSelection? selection,
}) {
  final at = selection ?? TextSelection.collapsed(offset: before.length);
  final after = before.replaceRange(at.start, at.end, inserted);
  return DecimalInputFormatter(integer: integer)
      .formatEditUpdate(
        TextEditingValue(text: before, selection: at),
        TextEditingValue(
          text: after,
          selection: TextSelection.collapsed(
            offset: at.start + inserted.length,
          ),
        ),
      )
      .text;
}

const _all = TextSelection(baseOffset: 0, extentOffset: 5);

void main() {
  group('RF-M003-15: digitação', () {
    test('o ponto digitado vira vírgula', () {
      expect(_input('1234', '.'), '1234,');
      expect(_input('12,00', '.', selection: _all), ',');
      expect(
        _input('125', '.', selection: const TextSelection.collapsed(offset: 1)),
        '1,25',
      );
    });

    test('em campo inteiro, o ponto digitado é ignorado', () {
      expect(_input('60', '.', integer: true), '60');
    });

    test('vírgula e número passam como foram digitados', () {
      expect(_input('1234', ','), '1234,');
      expect(_input('1', '1'), '11');
    });

    test('apagar não muda o resto', () {
      expect(
        _input(
          '1.234',
          '',
          selection: const TextSelection(baseOffset: 4, extentOffset: 5),
        ),
        '1.23',
      );
    });
  });

  group('RF-M003-15: colagem', () {
    for (final (pasted, kept) in [
      ('1.234,56', '1.234,56'),
      ('1234,56', '1234,56'),
      (r'R$ 1.234,56', '1.234,56'),
      ('R\$\u00a01.234,56', '1.234,56'),
      ('1234.56', '1234.56'),
    ]) {
      test('"$pasted" fica "$kept"', () {
        expect(_input('', pasted), kept);
        expect(_input('12,00', pasted, selection: _all), kept);
      });
    }
  });

  group('RF-M003-15: saída e entrada do campo', () {
    test('ao sair, ganha milhar e casas; ao entrar, perde o milhar', () {
      final field = DecimalFieldController(decimals: 2)..text = '1234,5';
      addTearDown(field.dispose);

      field.focusChanged(focused: false);
      expect(field.text, '1.234,50');
      expect(field.decimal, Decimal('1234.50'));
      field.focusChanged(focused: true);
      expect(field.text, '1234,50');
    });

    test('texto inválido não é alterado', () {
      final field = DecimalFieldController(decimals: 2)..text = '1234.56';
      addTearDown(field.dispose);

      field.focusChanged(focused: false);
      expect(field.text, '1234.56');
      expect(field.decimal, isNull);
    });

    test('vazio continua vazio, e o valor inicial aparece formatado', () {
      final empty = DecimalFieldController(decimals: 2);
      final filled = DecimalFieldController(
        decimals: 0,
        value: Decimal('6000'),
      );
      addTearDown(empty.dispose);
      addTearDown(filled.dispose);

      empty.focusChanged(focused: false);
      expect(empty.text, '');
      expect(filled.text, '6.000');
    });
  });
}
