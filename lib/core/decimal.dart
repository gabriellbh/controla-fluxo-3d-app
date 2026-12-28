/// Decimal exato em texto, com ponto, como `'1234.50'`. Nunca passa por
/// ponto flutuante.
extension type const Decimal._(String value) {
  factory Decimal(String text) => isDecimal(text)
      ? Decimal._(text)
      : throw const FormatException('Invalid decimal');
}

// Só dígitos, com sinal e ponto opcionais: recusa vazio, `NaN` e `1e5`.
final _canonical = RegExp(r'^-?\d+(?:\.\d+)?$');

bool isDecimal(String text) => _canonical.hasMatch(text);

enum ParseFailure { invalid, decimalSeparator, tooManyDecimals, negative }

sealed class ParseResult {
  const ParseResult();
}

/// `value` nulo é campo vazio: não informado.
final class ParsedDecimal extends ParseResult {
  const ParsedDecimal(this.value);

  final Decimal? value;

  @override
  bool operator ==(Object other) =>
      other is ParsedDecimal && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'ParsedDecimal($value)';
}

final class ParseError extends ParseResult {
  const ParseError(this.reason);

  final ParseFailure reason;

  @override
  bool operator ==(Object other) =>
      other is ParseError && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'ParseError(${reason.name})';
}

// Sinal antes ou depois do "R$", para aceitar o que a própria tela exibe.
final _parts = RegExp(r'^(-)?\s*(?:R\$)?\s*(-)?([\d.,]*)$');
// Ponto só separa milhares; "0.500" não é quinhentos.
final _ptBr = RegExp(r'^([1-9]\d{0,2}(?:\.\d{3})+|\d*)(?:,(\d*))?$');

/// Lê um número digitado em pt-BR.
ParseResult parseDecimal(
  String text, {
  required int decimals,
  bool allowNegative = false,
}) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return const ParsedDecimal(null);

  final parts = _parts.firstMatch(trimmed);
  final digits = parts?[3] ?? '';
  if (parts == null ||
      (parts[1] != null && parts[2] != null) ||
      !digits.contains(RegExp(r'\d'))) {
    return const ParseError(ParseFailure.invalid);
  }

  final number = _ptBr.firstMatch(digits);
  if (number == null) return const ParseError(ParseFailure.decimalSeparator);

  var integer = number[1]!
      .replaceAll('.', '')
      .replaceFirst(RegExp(r'^0+(?=\d)'), '');
  if (integer.isEmpty) integer = '0';
  final fraction = number[2] ?? '';
  if (fraction.length > decimals) {
    return const ParseError(ParseFailure.tooManyDecimals);
  }

  final unsigned = decimals > 0
      ? '$integer.${fraction.padRight(decimals, '0')}'
      : integer;
  final negative =
      (parts[1] != null || parts[2] != null) &&
      unsigned.contains(RegExp('[1-9]'));
  if (negative && !allowNegative) {
    return const ParseError(ParseFailure.negative);
  }

  return ParsedDecimal(Decimal._(negative ? '-$unsigned' : unsigned));
}

String parseFailureMessage(ParseFailure reason, int decimals) =>
    switch (reason) {
      ParseFailure.invalid => 'Informe um número válido.',
      ParseFailure.decimalSeparator => 'Use vírgula para as casas decimais.',
      ParseFailure.tooManyDecimals => 'Use até $decimals casas decimais.',
      ParseFailure.negative => 'Informe um valor maior ou igual a zero.',
    };

/// Texto de um campo: vírgula, sem milhares, sem perder casas que o valor já
/// tenha.
String toInputText(Decimal? value, int decimals) {
  if (value == null) return '';
  final [integer, ...rest] = value.value.split('.');
  final digits = (rest.firstOrNull ?? '')
      .replaceFirst(RegExp(r'0+$'), '')
      .padRight(decimals, '0');
  return digits.isEmpty ? integer : '$integer,$digits';
}
