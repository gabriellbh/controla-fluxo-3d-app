import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';

const _zero = '0';

/// Rateia `total` (já em centavos) pelas bases, pelos maiores restos. Com bases
/// somando zero, segue as quantidades. A soma é sempre igual a `total`.
List<Decimal> allocate(
  Decimal total,
  List<Decimal> bases,
  List<int> quantities,
) {
  final zero = Decimal(_zero);
  final baseSum = bases.fold(zero, addDecimals);
  final useQuantities = compareDecimals(baseSum, zero) == 0;
  final weights = useQuantities
      ? [for (final quantity in quantities) Decimal('$quantity')]
      : bases;
  final sum = useQuantities ? weights.fold(zero, addDecimals) : baseSum;

  final cents = multiplyDecimals(total, Decimal('100'));
  final parts = [
    for (final weight in weights)
      divideWithRemainder(multiplyDecimals(cents, weight), sum),
  ];
  final shares = [for (final (quotient, _) in parts) quotient];

  // Sobra menos de um centavo por item. `List.sort` não é estável: no empate
  // decide a posição.
  var left = subtractDecimals(cents, shares.fold(zero, addDecimals));
  final byRemainder = List.generate(parts.length, (index) => index)
    ..sort((a, b) {
      final order = compareDecimals(parts[b].$2, parts[a].$2);
      return order != 0 ? order : a.compareTo(b);
    });
  for (final index in byRemainder) {
    if (compareDecimals(left, zero) <= 0) break;
    shares[index] = addDecimals(shares[index], Decimal('1'));
    left = subtractDecimals(left, Decimal('1'));
  }

  return [for (final share in shares) multiplyDecimals(share, Decimal('0.01'))];
}
