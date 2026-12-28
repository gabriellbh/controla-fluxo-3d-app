/// Porte de `printerRules.ts` do web. A sugestão de potência fica para a M008.
library;

import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';

/// O nome vale também para `?focus=`.
enum MissingField { purchasePrice, lifespanHours, defaultPower }

/// O que falta para o cadastro ser completo. Zero conta como informado.
List<MissingField> missingForSimulation({
  required Decimal? purchasePrice,
  required int? lifespanHours,
  required Decimal? defaultPower,
}) => [
  if (purchasePrice == null) MissingField.purchasePrice,
  if (lifespanHours == null) MissingField.lifespanHours,
  if (defaultPower == null) MissingField.defaultPower,
];

/// Valor de aquisição ÷ vida útil, sem valor residual.
Decimal? depreciationPerHour(Decimal? purchasePrice, int? lifespanHours) {
  if (purchasePrice == null || lifespanHours == null || lifespanHours == 0) {
    return null;
  }
  return divideDecimals(purchasePrice, Decimal('$lifespanHours'));
}

bool isMaxPowerValid(Decimal? maxPower, Iterable<Decimal?> averages) =>
    maxPower == null ||
    averages.every(
      (power) => power == null || compareDecimals(power, maxPower) <= 0,
    );
