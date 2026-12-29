import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:controla_fluxo_3d/features/products/domain/channel_fees.dart';
import 'package:controla_fluxo_3d/features/products/domain/estimate.dart';
import 'package:controla_fluxo_3d/features/products/domain/product.dart';
import 'package:controla_fluxo_3d/features/products/domain/product_from.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../simulations/simulation_fixtures.dart';
import 'product_fixtures.dart';

void main() {
  Object? profit(ProductFees values, [String price = '30.00']) =>
      switch (estimate(d(price), d('10'), values)) {
        PricingOk(:final value) => value.profit,
        PricingFailed() => null,
      };

  group('estimativa', () {
    test('RN-010-06: taxa por unidade entra inteira', () {
      expect(profit(fees()), d('10'));
    });

    test('RN-010-06: taxa por pedido é dividida pelas unidades', () {
      expect(profit(fees(basis: FixedFeeBasis.perOrder, units: 4)), d('13'));
    });

    test('RN-010-06: taxa por pedido sem unidades considera 1', () {
      expect(profit(fees(basis: FixedFeeBasis.perOrder)), d('10'));
    });

    test('RN-010-09: preço abaixo do custo é prejuízo', () {
      final result = estimate(d('10.00'), d('10'), fees());
      final value = (result as PricingOk<PriceEvaluation, PricingField>).value;
      expect(value.profit, d('-6'));
      expect(value.isLoss, isTrue);
    });
  });

  group('preço mínimo', () {
    test('RN-M010-01: usa o custo e as taxas atuais do produto', () {
      // (10 + 4) ÷ 0,80
      expect(minimumPrice(d('10'), fees()), d('17.5'));
      expect(minimumPrice(d('10'), fees(commission: '34.00')), d('23.34'));
    });

    test('RN-M010-01: taxa por pedido sem unidades considera 1', () {
      final perOrder = fees(basis: FixedFeeBasis.perOrder);
      expect(minimumPrice(d('10'), perOrder), d('17.5'));
      expect(
        minimumPrice(d('10'), fees(basis: FixedFeeBasis.perOrder, units: 4)),
        d('13.75'),
      );
    });

    test('RN-M010-01: taxas que somam 100% não têm mínimo', () {
      expect(minimumPrice(d('10'), fees(commission: '94.00')), isNull);
    });
  });

  group('taxas do canal', () {
    test('RN-010-07: traz as taxas atuais do canal', () {
      expect(feesOf(channel(), 3), fees());
      expect(
        feesOf(channel(fixedFeeBasis: FixedFeeBasis.perOrder), 3).unitsPerOrder,
        3,
      );
    });

    test('RN-010-07: decimais escritos de outra forma são iguais', () {
      final current = channel(commission: '14', tax: '6.0', fixedFee: '4');
      expect(feesChanged(fees(), current), isFalse);
    });

    test('RN-010-07: avisa quando muda cada taxa', () {
      for (final current in [
        channel(commission: '15.00'),
        channel(tax: '7.00'),
        channel(fixedFee: '5.00'),
        channel(fixedFeeBasis: FixedFeeBasis.perOrder),
      ]) {
        expect(feesChanged(fees(), current), isTrue);
      }
    });

    test('RN-010-07: sem taxa fixa, a forma de cobrança não importa', () {
      expect(
        feesChanged(
          fees(fixedFee: '0.00', basis: null),
          channel(fixedFee: '0'),
        ),
        isFalse,
      );
    });

    test('RN-010-07: canal sem configuração não dispara o aviso', () {
      expect(feesChanged(fees(), unconfigured()), isFalse);
    });
  });

  group('valores iniciais', () {
    test('CA-M010-01: da simulação vêm custo, taxas, técnicos e sugerido', () {
      final snapshot = costing();
      final seed = productFromSimulation(
        Simulation(
          info: const RecordInfo(
            id: 'sim-1',
            version: 1,
            createdAt: '2026-12-24T12:00:00Z',
            updatedAt: '2026-12-24T12:00:00Z',
          ),
          snapshot: SimulationSnapshot(
            details: (
              name: 'Suporte',
              description: 'Peça',
              notes: 'Interno',
              extraCostsDescription: 'Ímã',
              status: SimulationStatus.underReview,
            ),
            costing: snapshot,
          ),
        ),
      );

      expect(seed.name, 'Suporte');
      expect(seed.description, 'Peça');
      expect(seed.notes, isNull);
      expect(seed.sku, isNull);
      expect(seed.simulation, (id: 'sim-1', name: 'Suporte'));
      expect(seed.costOrigin, CostOrigin.simulation);
      expect(seed.unitCost, snapshot.cost.unitCost);
      expect(seed.salePrice, snapshot.quote.suggested.price);
      expect(seed.suggestedPrice, snapshot.quote.suggested.price);
      expect(seed.fees, fees());
      expect(seed.technical!.extraCostsDescription, 'Ímã');
      expect(seed.costing, same(snapshot));
    });

    test('RN-010-23: a cópia tem sufixo, sem SKU, com a mesma foto', () {
      final original = product(photoId: 'foto');
      final copy = productFromCopy(original);
      expect(copy.name, 'Suporte (cópia)');
      expect(copy.sku, isNull);
      expect(copy.photoId, 'foto');
      expect(copy.category, original.category);
      expect(copy.simulation, original.simulation);
      expect(copy.costing, same(original.costing));
      expect(copy, isNot(isA<Product>()));
    });

    test('RN-010-23: o nome da cópia cabe em 150 caracteres', () {
      final copy = productFromCopy(manualProduct(name: 'a' * 150));
      expect(copy.name, hasLength(150));
    });
  });
}
