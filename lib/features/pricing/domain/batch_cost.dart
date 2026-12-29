import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';
import 'precision.dart';
import 'pricing.dart';
import 'validation.dart';

const _zero = '0';
const _sixty = '60';
const _hundred = '100';
const _thousand = '1000';

/// Watts × minutos → kWh.
const _wattMinutesPerKwh = '60000';

Decimal _sum(Iterable<Decimal> values) =>
    values.fold(Decimal(_zero), addDecimals);

Decimal _product(List<Decimal> values) => values.reduce(multiplyDecimals);

// Cada componente multiplica antes e divide uma só vez.
Map<CostComponent, Decimal> _amounts(ValidBatch batch) {
  final minutes = batch.printMinutes;
  final material = divide(
    _sum(batch.materials.map((row) => _product([row.weight, row.costPerKg]))),
    Decimal(_thousand),
  );
  final energy = divide(
    _product([batch.averagePower, minutes, batch.energyTariff]),
    Decimal(_wattMinutesPerKwh),
  );
  final depreciation = divide(
    _product([batch.printerPrice, minutes]),
    _product([batch.printerLifespanHours, Decimal(_sixty)]),
  );
  final maintenance = divide(
    _product([batch.maintenanceCostPerHour, minutes]),
    Decimal(_sixty),
  );
  final base = _sum([material, energy, depreciation, maintenance]);

  return {
    CostComponent.material: material,
    CostComponent.energy: energy,
    CostComponent.depreciation: depreciation,
    CostComponent.maintenance: maintenance,
    // base ÷ (1 − falhas) − base, numa só divisão.
    CostComponent.failureReserve: divide(
      _product([base, batch.failureRate]),
      subtractDecimals(Decimal(_hundred), batch.failureRate),
    ),
    CostComponent.labor: divide(
      _product([batch.laborMinutes, batch.laborCostPerHour]),
      Decimal(_sixty),
    ),
    CostComponent.packaging: _product([batch.packagingPerPiece, batch.pieces]),
    CostComponent.extras: batch.extraCosts,
  };
}

/// Custo de uma linha de material, para exibição; o total do lote divide a soma
/// uma só vez.
Decimal materialRowCost(Decimal weight, Decimal costPerKg) =>
    clean(divide(_product([weight, costPerKg]), Decimal(_thousand)));

/// Participação de um valor no total, em 0–100; `null` com total zero.
Decimal? componentShare(Decimal amount, Decimal total) {
  if (compareDecimals(clean(total), Decimal(_zero)) == 0) return null;
  return clean(divide(_product([amount, Decimal(_hundred)]), total));
}

/// Um valor do lote, por peça.
Decimal perPiece(Decimal amount, int pieces) =>
    clean(divide(amount, Decimal('$pieces')));

/// Um valor por peça, no lote inteiro.
Decimal perBatch(Decimal amount, int pieces) =>
    clean(_product([amount, Decimal('$pieces')]));

PricingResult<BatchCost, PricingField> calculateBatchCost(BatchInput input) {
  switch (validateBatch(input)) {
    case PricingFailed(:final issues):
      return PricingFailed(issues);
    case PricingOk(value: final batch):
      final amounts = _amounts(batch);
      final total = _sum(amounts.values);
      return PricingOk((
        components: {
          for (final MapEntry(:key, :value) in amounts.entries)
            key: (amount: clean(value), share: componentShare(value, total)),
        },
        total: clean(total),
        unitCost: clean(divide(total, batch.pieces)),
        energyKwh: clean(
          divide(
            _product([batch.averagePower, batch.printMinutes]),
            Decimal(_wattMinutesPerKwh),
          ),
        ),
        costPerGram: clean(divide(total, batch.totalWeight)),
        costPerHour: clean(
          divide(_product([total, Decimal(_sixty)]), batch.printMinutes),
        ),
      ));
  }
}
