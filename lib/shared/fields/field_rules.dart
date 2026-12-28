/// Regras puras dos campos: devolvem a mensagem, ou `null`. Os textos são os
/// do web (RF-M003-22).
library;

import '../../core/decimal.dart';
import '../../core/decimal_math.dart';
import '../format/formats.dart';

const _required = 'Preencha este campo.';
const _invalid = 'Informe um número válido.';

String? textError(String text, {bool required = false, int? maxLength}) {
  final value = text.trim();
  if (required && value.isEmpty) return _required;
  if (maxLength != null && value.length > maxLength) {
    return 'Use até $maxLength caracteres.';
  }
  return null;
}

/// [parsed] vem do `parseDecimal`. Com [decimals] zero, o campo é inteiro.
String? decimalError(
  ParseResult parsed, {
  required int decimals,
  bool required = false,
  bool positive = false,
  Decimal? max,
}) {
  switch (parsed) {
    case ParseError(reason: ParseFailure.tooManyDecimals) when decimals == 0:
      return 'Use um número inteiro.';
    case ParseError(:final reason):
      return parseFailureMessage(reason, decimals);
    case ParsedDecimal(value: null):
      return required ? _required : null;
    case ParsedDecimal(:final value?):
      if (positive && compareDecimals(value, Decimal('0')) <= 0) {
        return 'Informe um valor maior que zero.';
      }
      if (max != null && compareDecimals(value, max) > 0) {
        return 'Informe um valor até ${formatNumber(max)}.';
      }
      return null;
  }
}

final _digits = RegExp(r'^\d{1,9}$');

/// Total em minutos. As duas partes vazias são "não informado"; uma só vazia
/// vale zero.
({int? minutes, String? error}) readDuration(
  String hours,
  String minutes, {
  bool required = false,
}) {
  final h = hours.trim();
  final m = minutes.trim();
  if (h.isEmpty && m.isEmpty) {
    return (minutes: null, error: required ? _required : null);
  }
  if ([h, m].any((part) => part.isNotEmpty && !_digits.hasMatch(part))) {
    return (minutes: null, error: _invalid);
  }
  final rest = m.isEmpty ? 0 : int.parse(m);
  if (rest > 59) return (minutes: null, error: 'Use minutos de 0 a 59.');
  return (minutes: (h.isEmpty ? 0 : int.parse(h)) * 60 + rest, error: null);
}

/// Texto dos dois campos de duração.
(String, String) durationTexts(int? minutes) =>
    minutes == null ? ('', '') : ('${minutes ~/ 60}', '${minutes % 60}');

/// Datas como `2026-12-23`, que se comparam como texto.
String? dateError(
  String? value, {
  bool required = false,
  String? min,
  String? max,
  String futureMessage = 'A data não pode ser futura.',
}) {
  if (value == null) return required ? _required : null;
  if (min != null && value.compareTo(min) < 0) {
    return 'Informe uma data a partir de ${formatDate(min)}.';
  }
  if (max != null && value.compareTo(max) > 0) return futureMessage;
  return null;
}
