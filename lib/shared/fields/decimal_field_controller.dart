import 'package:flutter/widgets.dart';

import '../../core/decimal.dart';
import '../format/formats.dart';

/// Texto de um campo numérico. Com [decimals] zero, o campo é inteiro.
class DecimalFieldController extends TextEditingController {
  DecimalFieldController({
    required this.decimals,
    this.allowNegative = false,
    int? minDecimals,
    Decimal? value,
  }) : minDecimals = minDecimals ?? decimals,
       super(
         text: value == null
             ? ''
             : formatFieldNumber(value, minDecimals ?? decimals),
       );

  final int decimals;
  final bool allowNegative;

  /// Casas sempre mostradas, quando menos que [decimals], como no custo.
  final int minDecimals;

  ParseResult get parsed =>
      parseDecimal(text, decimals: decimals, allowNegative: allowNegative);

  /// Nulo quando vazio ou inválido.
  Decimal? get decimal => switch (parsed) {
    ParsedDecimal(:final value) => value,
    ParseError() => null,
  };

  set decimal(Decimal? value) =>
      text = value == null ? '' : formatFieldNumber(value, minDecimals);

  /// Ao entrar, sem milhar; ao sair, com milhar e casas. Texto inválido fica
  /// como está.
  void focusChanged({required bool focused}) {
    final value = decimal;
    if (value == null) return;
    text = focused
        ? toInputText(value, minDecimals)
        : formatFieldNumber(value, minDecimals);
  }
}
