/// Único arquivo que importa o pacote `decimal`. Toda conta passa por aqui.
///
/// Como o `decimal.js` do web, cada operação guarda 60 dígitos significativos
/// (DA15). Comparar, arredondar e subir não limitam.
library;

import 'package:decimal/decimal.dart' as exact;

import 'decimal.dart';

exact.Decimal _read(Decimal value) => exact.Decimal.parse(value.value);

// `toString` do pacote não usa notação exponencial nem deixa zeros à direita.
Decimal _write(exact.Decimal value) => Decimal(value.toString());

const _precision = 60;

/// Arredonda o resultado de uma operação, meio para longe do zero.
exact.Decimal _limit(exact.Decimal value) {
  // Até 60 caracteres não há como ter mais de 60 dígitos.
  if (value.toString().length <= _precision) return value;
  final fraction = value.toRational();
  return _significant(fraction.numerator, fraction.denominator);
}

/// A fração `numerator / denominator` (denominador positivo) com 60 dígitos
/// significativos, mesmo quando é uma dízima.
exact.Decimal _significant(BigInt numerator, BigInt denominator) {
  if (numerator == BigInt.zero) return exact.Decimal.zero;
  final magnitude = numerator.abs();

  // Posição do primeiro dígito: 0 nas unidades, -1 nos décimos.
  var exponent = '$magnitude'.length - '$denominator'.length;
  final below = exponent >= 0
      ? magnitude < denominator * BigInt.from(10).pow(exponent)
      : magnitude * BigInt.from(10).pow(-exponent) < denominator;
  if (below) exponent--;

  final places = _precision - 1 - exponent;
  final shift = BigInt.from(10).pow(places.abs());
  final dividend = places > 0 ? magnitude * shift : magnitude;
  final divisor = places < 0 ? denominator * shift : denominator;
  var digits = dividend ~/ divisor;
  if (dividend.remainder(divisor) * BigInt.two >= divisor) digits += BigInt.one;

  final rounded = exact.Decimal.fromBigInt(digits).shift(-places);
  return numerator.isNegative ? -rounded : rounded;
}

int compareDecimals(Decimal a, Decimal b) => _read(a).compareTo(_read(b)).sign;

Decimal addDecimals(Decimal a, Decimal b) =>
    _write(_limit(_read(a) + _read(b)));

Decimal subtractDecimals(Decimal a, Decimal b) =>
    _write(_limit(_read(a) - _read(b)));

Decimal multiplyDecimals(Decimal a, Decimal b) =>
    _write(_limit(_read(a) * _read(b)));

/// Arredonda a fração `numerator / denominator` (denominador positivo) na casa
/// pedida. `up` recebe o resto, já sabido diferente de zero, e diz se o
/// quociente truncado deve andar uma unidade no sentido do sinal.
Decimal _scaled(
  BigInt numerator,
  BigInt denominator,
  int places,
  bool Function(BigInt remainder) up,
) {
  final shifted = numerator * BigInt.from(10).pow(places);
  var quotient = shifted ~/ denominator;
  final remainder = shifted.remainder(denominator);
  if (remainder != BigInt.zero && up(remainder)) {
    quotient += BigInt.from(remainder.sign);
  }
  final digits = quotient.abs().toString().padLeft(places + 1, '0');
  final point = digits.length - places;
  final sign = quotient.isNegative ? '-' : '';
  final text = places == 0
      ? '$sign$digits'
      : '$sign${digits.substring(0, point)}.${digits.substring(point)}';
  return _write(exact.Decimal.parse(text));
}

/// Meio para cima.
Decimal roundDecimal(Decimal value, int places) {
  final fraction = _read(value).toRational();
  return _scaled(
    fraction.numerator,
    fraction.denominator,
    places,
    (remainder) => remainder.abs() * BigInt.two >= fraction.denominator,
  );
}

/// Sempre em direção ao infinito positivo.
Decimal ceilDecimal(Decimal value, int places) {
  final fraction = _read(value).toRational();
  return _scaled(
    fraction.numerator,
    fraction.denominator,
    places,
    (remainder) => remainder > BigInt.zero,
  );
}

exact.Decimal _divisor(Decimal value) {
  final divisor = _read(value);
  if (divisor == exact.Decimal.zero) throw ArgumentError('Division by zero');
  return divisor;
}

/// Quociente com 60 dígitos significativos e só então arredondado na escala
/// (meio para cima): dois arredondamentos, como no web.
Decimal divideDecimals(Decimal a, Decimal b, {int scale = 10}) {
  final fraction = _read(a) / _divisor(b);
  return roundDecimal(
    _write(_significant(fraction.numerator, fraction.denominator)),
    scale,
  );
}

/// Quociente inteiro e resto, sem cortar dízima. O resto usa o quociente ainda
/// inteiro, antes dos 60 dígitos.
(Decimal, Decimal) divideWithRemainder(Decimal a, Decimal b) {
  final dividend = _read(a);
  final divisor = _divisor(b);
  final fraction = dividend / divisor;
  // Trunca em direção a zero; o resto fica com o sinal do dividendo.
  final quotient = exact.Decimal.fromBigInt(
    fraction.numerator ~/ fraction.denominator,
  );
  return (
    _write(_limit(quotient)),
    _write(_limit(dividend - quotient * divisor)),
  );
}
