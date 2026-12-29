import '../../pricing/domain/pricing.dart';
import 'simulation.dart';

/// O registro do que a tela mostra. `null` com pendência: nada é gravado.
SimulationSnapshot? toSnapshot(
  SimulationDetails details,
  SimulationDraft draft,
  Calculation calculation,
) {
  final costing = toCosting(draft, calculation);
  return costing == null
      ? null
      : SimulationSnapshot(details: details, costing: costing);
}

/// O retrato sem os textos e a situação. Com o resultado completo, o motor já
/// garantiu os valores que aparecem aqui com `!`.
CostingSnapshot? toCosting(SimulationDraft draft, Calculation calculation) {
  final printer = calculation.printer;
  final channel = calculation.channel;
  final batch = calculation.batch;
  final terms = calculation.terms;
  final maintenance = calculation.maintenance;
  final cost = calculation.cost;
  final quote = calculation.quote;
  final totalWeight = calculation.totalWeight;
  if (printer == null ||
      channel == null ||
      maintenance == null ||
      cost == null ||
      quote == null ||
      totalWeight == null) {
    return null;
  }

  final byMargin = draft.priceMode == PriceMode.margin;
  bool adjusted(AdjustedField field) => switch (field) {
    .averagePower => draft.averagePower != null,
    .packaging => draft.packaging != null,
    .failureRate => draft.failureRate != null,
    .commission => draft.commission != null,
    .tax => draft.tax != null,
    .fixedFee => draft.fixedFee != null,
    .fixedFeeBasis => draft.fixedFeeBasis != null,
    // A margem ajustada não vale no markup: não marca o retrato.
    .margin => byMargin && draft.margin != null,
  };

  final adjustedFields = AdjustedField.values.where(adjusted).toList();
  final kept = calculation.kept;
  if (kept != null) return _keptCosting(kept, calculation, adjustedFields);

  return CostingSnapshot(
    printerId: printer.id,
    printerName: printer.name,
    pieces: batch.pieces!,
    printMinutes: batch.printMinutes!,
    averagePower: batch.averagePower!,
    energyTariff: batch.energyTariff!,
    printerPrice: batch.printerPrice!,
    printerLifespanHours: printer.lifespanHours!,
    maintenanceCostPerHour: maintenance.costPerHour,
    maintenanceSource: maintenance.source,
    preparationMinutes: batch.preparationMinutes!,
    finishingMinutes: batch.finishingMinutes!,
    assemblyMinutes: batch.assemblyMinutes!,
    laborCostPerHour: batch.laborCostPerHour,
    failureRate: batch.failureRate!,
    packagingPerPiece: batch.packagingPerPiece!,
    extraCosts: batch.extraCosts!,
    channelId: channel.id,
    channelName: channel.name,
    commission: terms.commission!,
    tax: terms.tax!,
    fixedFee: terms.fixedFee!,
    fixedFeeBasis: terms.fixedFeeBasis,
    unitsPerOrder: terms.fixedFeeBasis == .perOrder
        ? draft.unitsPerOrder
        : null,
    priceMode: draft.priceMode,
    margin: byMargin ? terms.margin : null,
    markup: byMargin ? null : draft.markup,
    adjustedFields: adjustedFields,
    rulesVersion: calculation.rulesVersion,
    materials: [
      for (final (index, material) in calculation.materials.indexed)
        (
          materialTypeId: material.type!.id,
          materialName: material.type!.name,
          rollId: material.roll?.id,
          rollLabel: material.roll?.label,
          weight: batch.materials[index].weight!,
          costPerKg: material.costPerKg!,
        ),
    ],
    totalWeight: totalWeight,
    cost: cost,
    quote: quote,
  );
}

/// Sem recálculo, mudam só os nomes dos itens e as marcas de ajuste
/// (RN-009-04).
CostingSnapshot _keptCosting(
  CostingSnapshot original,
  Calculation calculation,
  List<AdjustedField> adjustedFields,
) => original.renamed(
  printerName: calculation.printer!.name,
  channelName: calculation.channel!.name,
  materials: [
    for (final (index, line) in original.materials.indexed)
      (
        materialTypeId: line.materialTypeId,
        materialName: calculation.materials[index].type!.name,
        rollId: line.rollId,
        rollLabel: calculation.materials[index].roll?.label,
        weight: line.weight,
        costPerKg: line.costPerKg,
      ),
  ],
  adjustedFields: adjustedFields,
);
