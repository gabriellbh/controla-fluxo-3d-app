// Os casos de `recalculate.test.ts` do web, com os mesmos valores.
import 'package:controla_fluxo_3d/core/decimal_math.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:controla_fluxo_3d/features/products/domain/product.dart';
import 'package:controla_fluxo_3d/features/products/domain/recalculate.dart';
import 'package:controla_fluxo_3d/features/settings/domain/settings.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/parameter_update.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../simulations/simulation_fixtures.dart';
import 'product_fixtures.dart';

void main() {
  RecalculationPlan plan(
    Product from, [
    SimulationSources? current,
    Substitutes substitutes = noSubstitutes,
  ]) => planRecalculation(from, current ?? sources(), substitutes);

  List<Parameter> changed(RecalculationPlan result) => [
    for (final change in result.changes) change.parameter,
  ];

  Settings parameters({String? tariff = '0.950000', String? labor = '30.00'}) =>
      settings(tariff: tariff, labor: labor);

  final expensive = sources(materialTypes: [type(defaultCostPerKg: '200')]);

  group('recálculo', () {
    test('CA-M010-08: sem mudança nos cadastros, nada muda', () {
      final result = plan(product());
      expect(result.changes, isEmpty);
      expect(result.after!.unitCost, result.before.unitCost);
      expect(result.after!.suggestedPrice, result.before.suggestedPrice);
      expect(result.issues, isEmpty);
    });

    test('CA-M010-08: antes vem do que está salvo no produto', () {
      final saved = product();
      final result = plan(saved, expensive);
      expect(result.before.unitCost, saved.unitCost);
      expect(result.before.suggestedPrice, saved.suggestedPrice);
      expect(result.after!.unitCost, isNot(saved.unitCost));
      expect(changed(result), [Parameter.material]);
    });

    test('RN-010-10: atualiza a tarifa e o valor da hora', () {
      expect(
        changed(
          plan(product(), sources(parameters: parameters(tariff: '1.500000'))),
        ),
        contains(Parameter.tariff),
      );
      expect(
        changed(
          plan(product(), sources(parameters: parameters(labor: '45.00'))),
        ),
        contains(Parameter.labor),
      );
    });

    test('RN-010-10: atualiza os dados da impressora', () {
      for (final (current, parameter) in [
        (printer(purchasePrice: '3000.00'), Parameter.printerPrice),
        (printer(lifespanHours: 3000), Parameter.lifespan),
        (printer(defaultPower: '120.00'), Parameter.power),
        (printer(maintenance: '0.90'), Parameter.maintenance),
      ]) {
        expect(
          changed(plan(product(), sources(printers: [current]))),
          contains(parameter),
        );
      }
    });

    test('RN-010-10: atualiza as taxas e a embalagem do canal', () {
      for (final (current, parameter) in [
        (channel(commission: '18.00'), Parameter.commission),
        (channel(tax: '9.00'), Parameter.tax),
        (channel(fixedFee: '6.00'), Parameter.fixedFee),
        (channel(packagingCost: '3.00'), Parameter.packaging),
      ]) {
        expect(
          changed(plan(product(), sources(channels: [current]))),
          contains(parameter),
        );
      }
    });

    test('RN-010-11: mantém reserva, margem, pesos, tempos e outros', () {
      final result = plan(
        product(),
        sources(channels: [channel(targetMargin: '50.00')]),
      );
      final next = result.costing!;
      expect(result.changes, isEmpty);
      expect(next.failureRate, d('5.00'));
      expect(next.margin, d('30.00'));
      expect(next.pieces, 4);
      expect(next.printMinutes, 330);
      expect(next.preparationMinutes, 10);
      expect(next.extraCosts, d('2.00'));
      expect(next.totalWeight, d('120'));
      expect(next.adjustedFields, isEmpty);
    });

    test('RN-010-11: comissão ajustada à mão é mantida e marcada', () {
      final saved = product(from: draft(commission: adjusted('11.00')));
      final result = plan(
        saved,
        sources(channels: [channel(commission: '18.00')]),
      );
      expect(result.costing!.commission, d('11.00'));
      expect(result.costing!.adjustedFields, [AdjustedField.commission]);
      expect(changed(result), isNot(contains(Parameter.commission)));
    });

    test('RN-010-11: potência, embalagem e markup são mantidos', () {
      final saved = product(
        from: draft(
          averagePower: adjusted('99.00'),
          packaging: adjusted('0.10'),
          priceMode: PriceMode.markup,
          markup: '80.00',
        ),
      );
      final next = plan(
        saved,
        sources(
          printers: [printer(defaultPower: '150.00')],
          channels: [channel(packagingCost: '9.00')],
        ),
      ).costing!;
      expect(next.averagePower, d('99.00'));
      expect(next.packagingPerPiece, d('0.10'));
      expect(next.priceMode, PriceMode.markup);
      expect(next.markup, d('80.00'));
      expect(next.margin, isNull);
      expect(next.adjustedFields, [
        AdjustedField.averagePower,
        AdjustedField.packaging,
      ]);
    });

    test('RN-010-11: mantém as unidades por pedido', () {
      final current = sources(
        channels: [channel(fixedFeeBasis: FixedFeeBasis.perOrder)],
      );
      final saved = product(from: draft(unitsPerOrder: 3), with_: current);
      expect(plan(saved, current).costing!.unitsPerOrder, 3);
    });

    test('RN-010-11: canal que passou a cobrar por pedido não grava 1', () {
      final result = plan(
        product(),
        sources(channels: [channel(fixedFeeBasis: FixedFeeBasis.perOrder)]),
      );
      expect(result.issues, isEmpty);
      expect(result.costing!.fixedFeeBasis, FixedFeeBasis.perOrder);
      expect(result.costing!.unitsPerOrder, isNull);
      expect(changed(result), contains(Parameter.fixedFeeBasis));
    });

    test('CA-M010-08: impressora arquivada exige substituta', () {
      final current = sources(printers: [printer(id: 'p1')]);
      final pending = plan(product(), current);
      expect(pending.unavailable.printer, isTrue);
      expect(pending.after, isNull);
      expect(pending.costing, isNull);

      final chosen = plan(product(), current, (
        printerId: 'p1',
        channelId: null,
        rolls: {},
      ));
      expect(chosen.costing!.printerId, 'p1');
    });

    test('RN-010-15: rolo arquivado exige substituto ou o padrão', () {
      final saved = product(
        from: draft(materials: [row(rollId: 'r1')]),
        with_: sources(rolls: [roll()]),
      );
      final pending = plan(saved);
      expect(pending.unavailable.lines, [0]);
      expect(pending.costing, isNull);

      final chosen = plan(saved, sources(), (
        printerId: null,
        channelId: null,
        rolls: {0: null},
      ));
      expect(chosen.costing!.materials.first.rollId, isNull);
      expect(chosen.costing!.materials.first.costPerKg, d('110.000000'));
    });

    test('RN-010-12: canal trocado descarta taxas ajustadas, não a margem', () {
      final saved = product(from: draft(commission: adjusted('11.00')));
      final current = sources(
        channels: [
          channel(
            id: 'ml',
            name: 'Mercado Livre',
            commission: '17.00',
            targetMargin: '50.00',
          ),
        ],
      );
      expect(plan(saved, current).unavailable.channel, isTrue);

      final chosen = plan(saved, current, (
        printerId: null,
        channelId: 'ml',
        rolls: {},
      ));
      expect(chosen.costing!.channelId, 'ml');
      expect(chosen.costing!.commission, d('17.00'));
      expect(chosen.costing!.margin, d('30.00'));
      expect(chosen.costing!.adjustedFields, isEmpty);
      expect(changed(chosen), contains(Parameter.commission));
      expect(changed(chosen), isNot(contains(Parameter.margin)));
    });

    test('RN-010-07: usa o canal escolhido depois do cálculo', () {
      final saved = product(
        from: draft(commission: adjusted('11.00')),
        savedFees: fees(
          channelId: 'ml',
          channelName: 'Mercado Livre',
          commission: '17.00',
        ),
      );
      final next = plan(
        saved,
        sources(
          channels: [
            channel(),
            channel(id: 'ml', name: 'Mercado Livre', commission: '17.00'),
          ],
        ),
      ).costing!;
      expect(next.channelId, 'ml');
      expect(next.commission, d('17.00'));
      expect(next.adjustedFields, isEmpty);
    });

    test('RN-010-14: sem valor atual, mantém o salvo e informa', () {
      final result = plan(
        product(),
        sources(materialTypes: [type(defaultCostPerKg: null)]),
      );
      expect(result.kept, [Parameter.material]);
      expect(result.costing!.materials.first.costPerKg, d('110.000000'));
    });

    test('RN-010-14: tarifa ausente mantém a salva', () {
      final result = plan(
        product(),
        sources(parameters: parameters(tariff: null)),
      );
      expect(result.kept, [Parameter.tariff]);
      expect(result.costing!.energyTariff, d('0.950000'));
    });

    test('CA-M010-05: as margens usam o preço atual e o novo sugerido', () {
      final result = plan(product(), expensive);
      final after = result.after!;
      expect(
        compareDecimals(after.netMargin!, result.before.netMargin!),
        lessThan(0),
      );
      expect(after.netMarginAtSuggested, isNot(after.netMargin));
    });
  });

  group('primeiro recálculo de produto manual', () {
    Product manual({String failureRate = '5.00'}) =>
        manualProduct(technical: technical(failureRate: failureRate));

    test('RN-010-13: margem do canal, potência e embalagem sugeridas', () {
      final result = plan(manual());
      final expected = costing();
      expect(result.costing!.cost.unitCost, expected.cost.unitCost);
      expect(result.costing!.quote, expected.quote);
      expect(result.costing!.adjustedFields, isEmpty);
      expect(result.kept, isEmpty);
      expect(result.before.unitCost, d('5.000000'));
      expect(result.before.suggestedPrice, isNull);
    });

    test('RN-010-11: mantém a reserva de falhas do produto', () {
      final next = plan(manual(failureRate: '12.00')).costing!;
      expect(next.failureRate, d('12.00'));
    });

    test('RN-010-14: sem valor nenhum, mostra o que falta', () {
      final result = plan(
        manual(),
        sources(materialTypes: [type(defaultCostPerKg: null)]),
      );
      expect(result.costing, isNull);
      expect(result.after, isNull);
      expect(result.kept, isEmpty);
      expect(result.issues, isNotEmpty);
      expect(result.pending, isNotNull);
    });

    test('RN-010-15: impressora arquivada exige substituta', () {
      final result = plan(manual(), sources(printers: []));
      expect(result.unavailable.printer, isTrue);
      expect(result.costing, isNull);
    });
  });
}
