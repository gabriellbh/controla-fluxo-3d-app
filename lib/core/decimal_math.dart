/// Único arquivo que importa o pacote `decimal`. Toda conta passa por aqui.
library;

import 'package:decimal/decimal.dart' as exact;

import 'decimal.dart';

exact.Decimal _read(Decimal value) => exact.Decimal.parse(value.value);

// `toString` do pacote não usa notação exponencial nem deixa zeros à direita.
Decimal _write(exact.Decimal value) => Decimal(value.toString());

int compareDecimals(Decimal a, Decimal b) => _read(a).compareTo(_read(b)).sign;

Decimal addDecimals(Decimal a, Decimal b) => _write(_read(a) + _read(b));

Decimal subtractDecimals(Decimal a, Decimal b) => _write(_read(a) - _read(b));

Decimal multiplyDecimals(Decimal a, Decimal b) => _write(_read(a) * _read(b));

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

/// Divisão racional exata, só então arredondada (meio para cima).
Decimal divideDecimals(Decimal a, Decimal b, {int scale = 10}) {
  final fraction = _read(a) / _divisor(b);
  return _scaled(
    fraction.numerator,
    fraction.denominator,
    scale,
    (remainder) => remainder.abs() * BigInt.two >= fraction.denominator,
  );
}

/// Quociente inteiro e resto exatos, sem cortar dízima.
(Decimal, Decimal) divideWithRemainder(Decimal a, Decimal b) {
  final dividend = _read(a);
  final divisor = _divisor(b);
  final fraction = dividend / divisor;
  // Trunca em direção a zero; o resto fica com o sinal do dividendo.
  final quotient = exact.Decimal.parse(
    (fraction.numerator ~/ fraction.denominator).toString(),
  );
  return (_write(quotient), _write(dividend - quotient * divisor));
}
