/// Porte de `channelRules.ts` do web.
library;

import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';

/// Soma dos percentuais informados.
Decimal percentSum(Iterable<Decimal?> values) => values.fold(
  Decimal('0'),
  (sum, value) => value == null ? sum : addDecimals(sum, value),
);

/// Comissão, imposto e margem somam menos de 100% (RN-006-03).
bool isPercentSumValid(Decimal commission, Decimal tax, Decimal margin) =>
    compareDecimals(percentSum([commission, tax, margin]), Decimal('100')) < 0;
