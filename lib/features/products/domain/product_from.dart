/// Valores iniciais de um produto que parte de uma simulação ou de outro
/// produto. Porte de `productFrom.ts` do web.
library;

import '../../simulations/domain/copy_name.dart';
import '../../simulations/domain/simulation.dart';
import 'product.dart';

TechnicalData technicalOf(
  CostingSnapshot costing,
  String? extraCostsDescription,
) => TechnicalData(
  printerId: costing.printerId,
  printerName: costing.printerName,
  pieces: costing.pieces,
  printMinutes: costing.printMinutes,
  preparationMinutes: costing.preparationMinutes,
  finishingMinutes: costing.finishingMinutes,
  assemblyMinutes: costing.assemblyMinutes,
  failureRate: costing.failureRate,
  extraCosts: costing.extraCosts,
  extraCostsDescription: extraCostsDescription,
  materials: costing.materials,
);

ProductFees feesFromCosting(CostingSnapshot costing) => (
  channelId: costing.channelId,
  channelName: costing.channelName,
  commission: costing.commission,
  tax: costing.tax,
  fixedFee: costing.fixedFee,
  fixedFeeBasis: costing.fixedFeeBasis,
  unitsPerOrder: costing.unitsPerOrder,
);

/// O preço padrão começa no sugerido.
ProductSeed productFromSimulation(Simulation simulation) {
  final details = simulation.snapshot.details;
  final costing = simulation.snapshot.costing;
  return ProductSeed(
    name: details.name,
    description: details.description,
    isActive: true,
    simulation: (id: simulation.info.id, name: details.name),
    costOrigin: CostOrigin.simulation,
    unitCost: costing.cost.unitCost,
    salePrice: costing.quote.suggested.price,
    suggestedPrice: costing.quote.suggested.price,
    fees: feesFromCosting(costing),
    technical: technicalOf(costing, details.extraCostsDescription),
    costing: costing,
  );
}

/// A foto é a mesma do original; quem grava envia um arquivo próprio.
ProductSeed productFromCopy(Product product) => ProductSeed(
  name: copyName(product.name),
  description: product.description,
  notes: product.notes,
  category: product.category,
  isActive: product.isActive,
  simulation: product.simulation,
  photoId: product.photoId,
  costOrigin: product.costOrigin,
  unitCost: product.unitCost,
  salePrice: product.salePrice,
  suggestedPrice: product.suggestedPrice,
  fees: product.fees,
  technical: product.technical,
  costing: product.costing,
);
