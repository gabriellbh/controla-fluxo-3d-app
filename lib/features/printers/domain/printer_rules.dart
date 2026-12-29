/// Porte de `printerRules.ts` do web.
library;

import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';
import 'printer.dart';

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

Decimal? _largest(Iterable<Decimal> values) => values.fold<Decimal?>(
  null,
  (best, value) =>
      best == null || compareDecimals(value, best) > 0 ? value : best,
);

/// Potência do tipo de maior peso total; em empate, a maior (RN-004-02 e 03).
Decimal? suggestPower({
  required Decimal? defaultPower,
  required List<MaterialPower> materialPowers,
  required List<({String materialTypeId, Decimal weight})> materials,
}) {
  if (materials.isEmpty) return defaultPower;

  final totals = <String, Decimal>{};
  for (final (:materialTypeId, :weight) in materials) {
    final total = totals[materialTypeId];
    totals[materialTypeId] = total == null
        ? weight
        : addDecimals(total, weight);
  }
  final heaviest = _largest(totals.values)!;

  return _largest([
    for (final MapEntry(key: id, value: total) in totals.entries)
      if (compareDecimals(total, heaviest) == 0)
        ?(materialPowers
                .where((item) => item.materialTypeId == id)
                .firstOrNull
                ?.power ??
            defaultPower),
  ]);
}
