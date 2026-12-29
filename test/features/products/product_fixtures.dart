// Produtos calculados sobre o exemplo de referência das simulações, como os do
// web.
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/products/domain/product.dart';
import 'package:controla_fluxo_3d/features/products/domain/product_from.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulate.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/snapshot.dart';

import '../simulations/simulation_fixtures.dart';

CostingSnapshot costing({SimulationDraft? from, SimulationSources? with_}) {
  final current = from ?? draft();
  return toCosting(current, simulate(current, with_ ?? sources()))!;
}

ProductFees fees({
  String channelId = 'shopee',
  String channelName = 'Shopee',
  String commission = '14.00',
  String tax = '6.00',
  String fixedFee = '4.00',
  FixedFeeBasis? basis = FixedFeeBasis.perUnit,
  int? units,
}) => (
  channelId: channelId,
  channelName: channelName,
  commission: d(commission),
  tax: d(tax),
  fixedFee: d(fixedFee),
  fixedFeeBasis: basis,
  unitsPerOrder: units,
);

TechnicalData technical({String failureRate = '5.00'}) => TechnicalData(
  printerId: 'a1',
  printerName: 'A1 Mini',
  pieces: 4,
  printMinutes: 330,
  preparationMinutes: 10,
  finishingMinutes: 10,
  assemblyMinutes: 10,
  failureRate: d(failureRate),
  extraCosts: d('2.00'),
  extraCostsDescription: 'Ímã',
  materials: [
    (
      materialTypeId: 'pla',
      materialName: 'PLA',
      rollId: null,
      rollLabel: null,
      weight: d('120.00'),
      costPerKg: null,
    ),
  ],
);

const _record = RecordInfo(
  id: 'p1',
  version: 1,
  createdAt: '2026-12-24T12:00:00Z',
  updatedAt: '2026-12-24T12:00:00Z',
  createdBy: 'Ana',
  updatedBy: 'Ana',
);

Product manualProduct({TechnicalData? technical, String name = 'Suporte'}) =>
    Product(
      info: _record,
      name: name,
      sku: 'SUP-1',
      description: 'Peça',
      category: (id: 'c1', name: 'Decoração'),
      isActive: true,
      costOrigin: CostOrigin.manual,
      unitCost: d('5.000000'),
      salePrice: d('30.00'),
      fees: fees(),
      technical: technical,
    );

/// Com composição: o retrato do rascunho informado.
Product product({
  SimulationDraft? from,
  SimulationSources? with_,
  ProductFees? savedFees,
  String? photoId,
  String name = 'Suporte',
  bool isActive = true,
  SimulationRef? origin,
}) {
  final snapshot = costing(from: from, with_: with_);
  return Product(
    info: _record,
    name: name,
    sku: 'SUP-1',
    description: 'Peça',
    category: (id: 'c1', name: 'Decoração'),
    isActive: isActive,
    photoId: photoId,
    simulation: origin ?? (id: 'sim-1', name: 'Simulação'),
    costOrigin: CostOrigin.simulation,
    unitCost: snapshot.cost.unitCost,
    salePrice: d('30.00'),
    suggestedPrice: snapshot.quote.suggested.price,
    fees: savedFees ?? feesFromCosting(snapshot),
    technical: technicalOf(snapshot, 'Ímã'),
    costing: snapshot,
  );
}

/// O mesmo produto, com a composição salva por regras que o app não conhece.
ProductSeed withNewerRules(Product base) => ProductSeed(
  name: base.name,
  isActive: true,
  costOrigin: base.costOrigin,
  unitCost: base.unitCost,
  salePrice: base.salePrice,
  fees: base.fees,
  technical: base.technical,
  costing: newerRules(base.costing!),
);
