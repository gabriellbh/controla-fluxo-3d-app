import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:controla_fluxo_3d/features/settings/domain/settings_rules.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulate.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

import 'simulation_fixtures.dart';

const SimulationDetails _details = (
  name: 'Suporte',
  description: 'Peça',
  notes: null,
  extraCostsDescription: 'Ímã',
  status: SimulationStatus.approved,
);

SimulationSnapshot? _build(
  SimulationDraft current, [
  SimulationSources? from,
]) => toSnapshot(_details, current, simulate(current, from ?? sources()));

void main() {
  test('RN-008-05: guarda entradas, valores usados e resultados', () {
    final calculation = simulate(draft(), sources());
    final snapshot = _build(draft())!;
    final costing = snapshot.costing;

    expect(snapshot.details, _details);
    expect(costing.printerId, 'a1');
    expect(costing.printerName, 'A1 Mini');
    expect(costing.pieces, 4);
    expect(costing.printMinutes, 330);
    expect(costing.averagePower, d('80.00'));
    expect(costing.energyTariff, d('0.950000'));
    expect(costing.printerPrice, d('2400.00'));
    expect(costing.printerLifespanHours, 6000);
    expect(costing.maintenanceCostPerHour, d('0.20'));
    expect(costing.maintenanceSource, MaintenanceSource.general);
    expect(costing.preparationMinutes, 10);
    expect(costing.finishingMinutes, 10);
    expect(costing.assemblyMinutes, 10);
    expect(costing.laborCostPerHour, d('30.00'));
    expect(costing.failureRate, d('5.00'));
    expect(costing.packagingPerPiece, d('1.50'));
    expect(costing.extraCosts, d('2.00'));
    expect(costing.channelId, 'shopee');
    expect(costing.channelName, 'Shopee');
    expect(costing.commission, d('14.00'));
    expect(costing.tax, d('6.00'));
    expect(costing.fixedFee, d('4.00'));
    expect(costing.fixedFeeBasis, FixedFeeBasis.perUnit);
    expect(costing.unitsPerOrder, isNull);
    expect(costing.priceMode, PriceMode.margin);
    expect(costing.margin, d('30.00'));
    expect(costing.markup, isNull);
    expect(costing.adjustedFields, isEmpty);
    expect(costing.rulesVersion, 1);
    expect(costing.materials, [
      (
        materialTypeId: 'pla',
        materialName: 'PLA',
        rollId: null,
        rollLabel: null,
        weight: d('120.00'),
        costPerKg: d('110.000000'),
      ),
    ]);
    expect(costing.totalWeight.value, '120');
    expect(costing.cost.total, calculation.cost!.total);
    expect(costing.quote, calculation.quote);
  });

  test('RN-008-07: marca os campos ajustados', () {
    final snapshot = _build(
      draft(
        averagePower: adjusted('90'),
        tax: adjusted('6.00'),
        margin: adjusted('25'),
      ),
    );
    expect(snapshot!.costing.adjustedFields, [
      AdjustedField.averagePower,
      AdjustedField.tax,
      AdjustedField.margin,
    ]);
  });

  test('RN-008-07: só o percentual do modo usado é guardado', () {
    final costing = _build(
      draft(priceMode: PriceMode.markup, markup: '80', margin: adjusted('25')),
    )!.costing;
    expect(costing.margin, isNull);
    expect(costing.markup, d('80'));
    expect(costing.adjustedFields, isEmpty);
  });

  test('RN-008-07: unidades só na taxa por pedido', () {
    expect(_build(draft(unitsPerOrder: 3))!.costing.unitsPerOrder, isNull);
    final perOrder = draft(
      unitsPerOrder: 3,
      fixedFeeBasis: const Adjustment(FixedFeeBasis.perOrder),
    );
    expect(_build(perOrder)!.costing.unitsPerOrder, 3);
  });

  test('RN-008-05: identifica o rolo e guarda o custo dele', () {
    final line = _build(
      draft(materials: [row(rollId: 'r1')]),
      sources(rolls: [roll()]),
    )!.costing.materials.single;
    expect(line.rollId, 'r1');
    expect(line.rollLabel, 'PLA · Voolt · Preto');
    expect(
      line.costPerKg.value,
      '133.3333333333333333333333333333333333333333',
    );
  });

  test('RN-M008-01: com pendência de custo ou de preço não há retrato', () {
    expect(_build(draft(pieces: null)), isNull);
    expect(_build(draft(margin: adjusted(null))), isNull);
  });
}
