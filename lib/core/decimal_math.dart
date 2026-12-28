/// Toda conta com decimais passa por aqui.
///
/// Como o `decimal.js` do web, cada operação guarda 60 dígitos significativos
/// (DA15). Comparar, arredondar e subir não limitam.
///
/// Por dentro, um número é um inteiro com escala (`units / 10^scale`): sem
/// frações nem `gcd`, para o motor de cálculo caber num quadro de tela.
library;

import 'decimal.dart';

typedef _Scaled = ({BigInt units, int scale});

const _precision = 60;

/// Até aqui (menos de 2^199) não há como passar de 60 dígitos.
const _safeBits = 199;

final _powers = <BigInt>[BigInt.one];

BigInt _pow10(int exponent) {
  while (_powers.length <= exponent) {
    _powers.add(_powers.last * BigInt.from(10));
  }
  return _powers[exponent];
}

/// Quantos dígitos tem um inteiro positivo. 30103/100000 é o log10 de 2.
int _digits(BigInt value) {
  final estimate = (value.bitLength - 1) * 30103 ~/ 100000;
  return value >= _pow10(estimate + 1) ? estimate + 2 : estimate + 1;
}

/// Dígitos que cabem com folga num `int`. A conversão de `BigInt` em texto, e
/// a volta, são a maior parte do custo: em blocos deste tamanho, são baratas.
const _chunk = 18;

/// `digits` pode começar com `-`.
BigInt _parse(String digits) {
  if (digits.length <= _chunk) return BigInt.from(int.parse(digits));
  final negative = digits.startsWith('-');
  final start = negative ? 1 : 0;
  // O primeiro bloco fica com a sobra, para os demais terem o tamanho cheio.
  var end = start + (digits.length - start - 1) % _chunk + 1;
  var result = BigInt.from(int.parse(digits.substring(start, end)));
  for (; end < digits.length; end += _chunk) {
    result =
        result * _pow10(_chunk) +
        BigInt.from(int.parse(digits.substring(end, end + _chunk)));
  }
  return negative ? -result : result;
}

/// Os dígitos de um inteiro que não é negativo.
String _format(BigInt value) {
  if (value.isValidInt) return value.toInt().toString();
  final low = value.remainder(_pow10(_chunk)).toInt().toString();
  return _format(value ~/ _pow10(_chunk)) + low.padLeft(_chunk, '0');
}

_Scaled _read(Decimal value) {
  final text = value.value;
  final point = text.indexOf('.');
  if (point < 0) return (units: _parse(text), scale: 0);
  return (
    units: _parse(text.substring(0, point) + text.substring(point + 1)),
    scale: text.length - point - 1,
  );
}

/// Sem notação exponencial, sem zeros à direita e sem zero com sinal.
Decimal _write(_Scaled number) {
  final (:units, :scale) = number;
  if (units == BigInt.zero) return Decimal('0');
  var digits = _format(units.abs());
  if (scale > 0) {
    if (digits.length <= scale) digits = digits.padLeft(scale + 1, '0');
    final point = digits.length - scale;
    var end = digits.length;
    while (end > point && digits.codeUnitAt(end - 1) == 0x30) {
      end--;
    }
    digits = end == point
        ? digits.substring(0, point)
        : '${digits.substring(0, point)}.${digits.substring(point, end)}';
  }
  return Decimal(units.isNegative ? '-$digits' : digits);
}

/// Arredonda o resultado de uma operação, meio para longe do zero.
_Scaled _limit(BigInt units, int scale) {
  if (units.bitLength <= _safeBits) return (units: units, scale: scale);
  final magnitude = units.abs();
  final excess = _digits(magnitude) - _precision;
  if (excess <= 0) return (units: units, scale: scale);
  final rounded = _quotient(magnitude, _pow10(excess), _halfUp);
  final signed = units.isNegative ? -rounded : rounded;
  return scale >= excess
      ? (units: signed, scale: scale - excess)
      : (units: signed * _pow10(excess - scale), scale: 0);
}

bool _halfUp(BigInt remainder, BigInt divisor) =>
    remainder.abs() * BigInt.two >= divisor;

bool _ceiling(BigInt remainder, BigInt divisor) => remainder > BigInt.zero;

/// `numerator / denominator` (denominador positivo) em inteiro. `up` recebe o
/// resto, já sabido diferente de zero, e diz se o quociente truncado deve andar
/// uma unidade no sentido do sinal.
BigInt _quotient(
  BigInt numerator,
  BigInt denominator,
  bool Function(BigInt remainder, BigInt divisor) up,
) {
  final quotient = numerator ~/ denominator;
  final remainder = numerator.remainder(denominator);
  return remainder != BigInt.zero && up(remainder, denominator)
      ? quotient + BigInt.from(remainder.sign)
      : quotient;
}

/// A fração `numerator / denominator` (denominador positivo) com 60 dígitos
/// significativos, mesmo quando é uma dízima.
_Scaled _significant(BigInt numerator, BigInt denominator) {
  if (numerator == BigInt.zero) return (units: BigInt.zero, scale: 0);
  final magnitude = numerator.abs();

  // Posição do primeiro dígito: 0 nas unidades, -1 nos décimos.
  var exponent = _digits(magnitude) - _digits(denominator);
  final below = exponent >= 0
      ? magnitude < denominator * _pow10(exponent)
      : magnitude * _pow10(-exponent) < denominator;
  if (below) exponent--;

  final places = _precision - 1 - exponent;
  final rounded = _quotient(
    places > 0 ? magnitude * _pow10(places) : magnitude,
    places < 0 ? denominator * _pow10(-places) : denominator,
    _halfUp,
  );
  final signed = numerator.isNegative ? -rounded : rounded;
  return places >= 0
      ? (units: signed, scale: places)
      : (units: signed * _pow10(-places), scale: 0);
}

/// Os dois números na mesma escala.
(BigInt, BigInt, int) _align(Decimal a, Decimal b) {
  final first = _read(a);
  final second = _read(b);
  final scale = first.scale > second.scale ? first.scale : second.scale;
  return (
    first.units * _pow10(scale - first.scale),
    second.units * _pow10(scale - second.scale),
    scale,
  );
}

int compareDecimals(Decimal a, Decimal b) {
  final (first, second, _) = _align(a, b);
  return first.compareTo(second).sign;
}

Decimal addDecimals(Decimal a, Decimal b) {
  final (first, second, scale) = _align(a, b);
  return _write(_limit(first + second, scale));
}

Decimal subtractDecimals(Decimal a, Decimal b) {
  final (first, second, scale) = _align(a, b);
  return _write(_limit(first - second, scale));
}

Decimal multiplyDecimals(Decimal a, Decimal b) {
  final first = _read(a);
  final second = _read(b);
  return _write(_limit(first.units * second.units, first.scale + second.scale));
}

Decimal _cut(
  _Scaled number,
  int places,
  bool Function(BigInt remainder, BigInt divisor) up,
) {
  final excess = number.scale - places;
  if (excess <= 0) return _write(number);
  return _write((
    units: _quotient(number.units, _pow10(excess), up),
    scale: places,
  ));
}

/// Meio para cima.
Decimal roundDecimal(Decimal value, int places) =>
    _cut(_read(value), places, _halfUp);

/// Sempre em direção ao infinito positivo.
Decimal ceilDecimal(Decimal value, int places) =>
    _cut(_read(value), places, _ceiling);

/// Os dois números na mesma escala, recusando divisor zero.
(BigInt, BigInt, int) _division(Decimal a, Decimal b) {
  final aligned = _align(a, b);
  if (aligned.$2 == BigInt.zero) throw ArgumentError('Division by zero');
  return aligned;
}

/// Quociente com 60 dígitos significativos e só então arredondado na escala
/// (meio para cima): dois arredondamentos, como no web.
Decimal divideDecimals(Decimal a, Decimal b, {int scale = 10}) {
  final (dividend, divisor, _) = _division(a, b);
  final quotient = _significant(
    divisor.isNegative ? -dividend : dividend,
    divisor.abs(),
  );
  return _cut(quotient, scale, _halfUp);
}

/// Quociente inteiro e resto, sem cortar dízima. O resto usa o quociente ainda
/// inteiro, antes dos 60 dígitos.
(Decimal, Decimal) divideWithRemainder(Decimal a, Decimal b) {
  final (dividend, divisor, scale) = _division(a, b);
  // Trunca em direção a zero; o resto fica com o sinal do dividendo.
  final quotient = dividend ~/ divisor;
  return (
    _write(_limit(quotient, 0)),
    _write(_limit(dividend - quotient * divisor, scale)),
  );
}
