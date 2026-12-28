import 'package:flutter/widgets.dart';

import '../../core/decimal.dart';
import '../format/formats.dart';

/// Texto de um campo numérico. Com [decimals] zero, o campo é inteiro.
class DecimalFieldController extends TextEditingController {
  DecimalFieldController({
    required this.decimals,
    this.allowNegative = false,
    Decimal? value,
  }) : super(text: value == null ? '' : formatFieldNumber(value, decimals));

  final int decimals;
  final bool allowNegative;

  ParseResult get parsed =>
      parseDecimal(text, decimals: decimals, allowNegative: allowNegative);

  /// Nulo quando vazio ou inválido.
  Decimal? get decimal => switch (parsed) {
    ParsedDecimal(:final value) => value,
    ParseError() => null,
  };

  set decimal(Decimal? value) =>
      text = value == null ? '' : formatFieldNumber(value, decimals);

  /// Ao entrar, sem milhar; ao sair, com milhar e casas. Texto inválido fica
  /// como está.
  void focusChanged({required bool focused}) {
    final value = decimal;
    if (value == null) return;
    text = focused
        ? toInputText(value, decimals)
        : formatFieldNumber(value, decimals);
  }
}
