/// Sem mudança nos dados do cálculo, o resultado e a versão das regras salvos
/// são mantidos (RN-009-04). Porte de `keepSavedResult.ts` do web.
library;

import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';
import '../../pricing/domain/pricing.dart';
import 'simulation.dart';

bool _same(Decimal? a, Decimal? b) =>
    a == null || b == null ? a == b : compareDecimals(a, b) == 0;

bool _isUnchanged(
  Calculation calculation,
  SimulationDraft draft,
  CostingSnapshot original,
) {
  final batch = calculation.batch;
  final terms = calculation.terms;
  final works = [
    batch.preparationMinutes,
    batch.finishingMinutes,
    batch.assemblyMinutes,
  ].any((minutes) => (minutes ?? 0) > 0);
  final byMargin = draft.priceMode == PriceMode.margin;
  // Sem taxa e sem forma salva, a forma do cadastro não é um dado desta
  // simulação.
  final noFee =
      original.fixedFeeBasis == null &&
      terms.fixedFee != null &&
      compareDecimals(terms.fixedFee!, Decimal('0')) == 0;
  final perOrder = terms.fixedFeeBasis == .perOrder;

  bool sameLines() {
    if (batch.materials.length != original.materials.length) return false;
    for (final (index, line) in original.materials.indexed) {
      if (draft.materials[index].materialTypeId != line.materialTypeId ||
          draft.materials[index].rollId != line.rollId ||
          !_same(batch.materials[index].weight, line.weight) ||
          !_same(batch.materials[index].costPerKg, line.costPerKg)) {
        return false;
      }
    }
    return true;
  }

  return draft.printerId == original.printerId &&
      draft.channelId == original.channelId &&
      draft.priceMode == original.priceMode &&
      sameLines() &&
      batch.pieces == original.pieces &&
      batch.printMinutes == original.printMinutes &&
      batch.preparationMinutes == original.preparationMinutes &&
      batch.finishingMinutes == original.finishingMinutes &&
      batch.assemblyMinutes == original.assemblyMinutes &&
      (!works || _same(batch.laborCostPerHour, original.laborCostPerHour)) &&
      _same(batch.averagePower, original.averagePower) &&
      _same(batch.energyTariff, original.energyTariff) &&
      _same(batch.printerPrice, original.printerPrice) &&
      _same(
        batch.printerLifespanHours,
        Decimal('${original.printerLifespanHours}'),
      ) &&
      _same(batch.maintenanceCostPerHour, original.maintenanceCostPerHour) &&
      _same(batch.failureRate, original.failureRate) &&
      _same(batch.packagingPerPiece, original.packagingPerPiece) &&
      _same(batch.extraCosts, original.extraCosts) &&
      _same(terms.commission, original.commission) &&
      _same(terms.tax, original.tax) &&
      _same(terms.fixedFee, original.fixedFee) &&
      (noFee ||
          (terms.fixedFeeBasis == original.fixedFeeBasis &&
              (perOrder ? draft.unitsPerOrder : null) ==
                  original.unitsPerOrder)) &&
      (byMargin
          ? _same(terms.margin, original.margin)
          : _same(draft.markup, original.markup));
}

Calculation keepSavedResult(
  Calculation calculation,
  SimulationDraft draft,
  CostingSnapshot original,
) {
  if (calculation.printer == null || calculation.channel == null) {
    return calculation;
  }
  if (!_isUnchanged(calculation, draft, original)) return calculation;
  return calculation.keeping(original);
}
