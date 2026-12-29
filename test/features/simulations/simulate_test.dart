import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/decimal_math.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:controla_fluxo_3d/features/settings/domain/settings_rules.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulate.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'simulation_fixtures.dart';

String? cents(Decimal? value) =>
    value == null ? null : roundDecimal(value, 2).value;

List<String> all(Calculation result) =>
    pending([...result.costIssues, ...result.priceIssues]);

void main() {
  group('exemplo de referência', () {
    final result = simulate(draft(), sources());

    test('CA-M008-01: mostra os seis valores do exemplo da 007', () {
      final quote = result.quote!;
      expect(cents(result.cost!.unitCost), '10.2');
      expect(cents(quote.minimum), '17.76');
      expect(cents(quote.suggested.price), '28.4');
      expect(cents(quote.suggested.fees), '9.68');
      expect(cents(quote.suggested.profit), '8.52');
      expect(cents(quote.suggested.netMargin), '29.99');
      expect(cents(result.cost!.total), '40.81');
      expect(all(result), isEmpty);
    });

    test('RF-M008-03: peso total e custo de cada linha', () {
      expect(result.totalWeight!.value, '120');
      expect(result.materials.first.costPerKg!.value, '110.000000');
      expect(result.materials.first.cost!.value, '13.2');
    });

    test('RF-M008-04: sugere potência, reserva, embalagem e condições', () {
      final s = result.suggestions;
      expect(s.averagePower, d('80.00'));
      expect(s.failureRate, d('5.00'));
      expect(s.packaging, d('1.50'));
      expect(s.commission, d('14.00'));
      expect(s.tax, d('6.00'));
      expect(s.fixedFee, d('4.00'));
      expect(s.fixedFeeBasis, FixedFeeBasis.perUnit);
      expect(s.margin, d('30.00'));
      expect(result.batch.averagePower, d('80.00'));
      expect(result.terms.margin, d('30.00'));
    });
  });

  group('manutenção (RN-008-10)', () {
    test('RN-008-10: usa a da impressora e mostra a origem', () {
      final result = simulate(
        draft(),
        sources(printers: [printer(maintenance: '0.30')]),
      );
      expect(result.maintenance!.costPerHour, d('0.30'));
      expect(result.maintenance!.source, MaintenanceSource.printer);
      expect(result.batch.maintenanceCostPerHour, d('0.30'));
    });

    test('RN-008-10: usa a geral quando a impressora não tem', () {
      expect(
        simulate(draft(), sources()).maintenance!.source,
        MaintenanceSource.general,
      );
    });

    test('RN-008-10: zero da impressora é um valor', () {
      final result = simulate(
        draft(),
        sources(printers: [printer(maintenance: '0.00')]),
      );
      expect(result.maintenance!.source, MaintenanceSource.printer);
      expect(
        result.cost!.components[CostComponent.maintenance]!.amount.value,
        '0',
      );
    });

    test('RN-008-10: sem nenhuma, fica pendente', () {
      final result = simulate(
        draft(),
        sources(parameters: settings(maintenance: null)),
      );
      expect(pending(result.costIssues), ['maintenanceCostPerHour:missing']);
      expect(result.cost, isNull);
    });
  });

  group('potência (RN-008-09)', () {
    final both = sources(
      printers: [
        printer(
          materialPowers: [
            (materialTypeId: 'pla', materialName: 'PLA', power: d('75.00')),
            (materialTypeId: 'petg', materialName: 'PETG', power: d('95.00')),
          ],
        ),
      ],
      materialTypes: [
        type(),
        type(id: 'petg', name: 'PETG'),
        type(id: 'abs', name: 'ABS'),
      ],
    );
    String? suggested(List<MaterialDraft> materials) => simulate(
      draft(materials: materials),
      both,
    ).suggestions.averagePower?.value;

    test('RN-008-09: a do tipo de maior peso total', () {
      expect(
        suggested([
          row(weight: '50'),
          row(materialTypeId: 'petg', weight: '60'),
          row(weight: '20'),
        ]),
        '75.00',
      );
    });

    test('RN-008-09: em empate, a maior', () {
      expect(suggested([row(), row(materialTypeId: 'petg')]), '95.00');
    });

    test('RN-008-09: peso vazio conta como zero só para a escolha', () {
      final result = simulate(
        draft(
          materials: [
            row(weight: null),
            row(materialTypeId: 'petg'),
          ],
        ),
        both,
      );
      expect(result.suggestions.averagePower, d('95.00'));
      expect(result.totalWeight, isNull);
      expect(pending(result.costIssues), ['materials.0.weight:missing']);
    });

    test('RN-008-09: sem potência do tipo, a padrão da impressora', () {
      expect(suggested([row(materialTypeId: 'abs')]), '80.00');
    });

    test('CA-M008-12: ajustada continua ao trocar o material, com a sugerida '
        'disponível', () {
      final result = simulate(
        draft(
          averagePower: adjusted('120.00'),
          materials: [row(materialTypeId: 'petg')],
        ),
        both,
      );
      expect(result.batch.averagePower, d('120.00'));
      expect(result.suggestions.averagePower, d('95.00'));
    });

    test('RN-008-09: sem potência sugerida, pede a potência', () {
      final result = simulate(
        draft(),
        sources(printers: [printer(defaultPower: null)]),
      );
      expect(result.suggestions.averagePower, isNull);
      expect(pending(result.costIssues), ['averagePower:missing']);
    });
  });

  group('origem do custo', () {
    test('CA-M008-11: um rolo inteiro custa exatamente o que foi pago', () {
      final result = simulate(
        draft(
          materials: [row(rollId: 'r1', weight: '750')],
        ),
        sources(rolls: [roll()]),
      );
      expect(result.materials.first.cost!.value, '100');
      expect(
        result.cost!.components[CostComponent.material]!.amount.value,
        '100',
      );
      expect(result.materials.first.roll, (
        id: 'r1',
        label: 'PLA · Voolt · Preto',
      ));
    });

    test('RN-008-20: o mesmo tipo pode aparecer em mais de uma linha', () {
      final result = simulate(draft(materials: [row(), row()]), sources());
      expect(result.totalWeight!.value, '240');
      expect(
        result.cost!.components[CostComponent.material]!.amount.value,
        '26.4',
      );
    });

    test('RN-008-11: tipo sem custo padrão e sem rolo', () {
      final result = simulate(
        draft(),
        sources(materialTypes: [type(defaultCostPerKg: null)]),
      );
      expect(pending(result.costIssues), ['materials.0.costPerKg:missing']);
    });

    test('RN-008-11: custo padrão zero é um valor', () {
      final result = simulate(
        draft(),
        sources(materialTypes: [type(defaultCostPerKg: '0')]),
      );
      expect(
        result.cost!.components[CostComponent.material]!.amount.value,
        '0',
      );
    });
  });

  group('cadastro ausente ou indisponível: uma pendência por causa', () {
    final cases = <(String, SimulationDraft, String)>[
      ('impressora não escolhida', draft(printerId: null), 'printer:missing'),
      ('impressora arquivada', draft(printerId: 'gone'), 'printer:unavailable'),
      (
        'tipo não escolhido',
        draft(materials: [row(materialTypeId: null)]),
        'materials.0.type:missing',
      ),
      (
        'tipo excluído',
        draft(materials: [row(materialTypeId: 'gone')]),
        'materials.0.type:unavailable',
      ),
      (
        'rolo arquivado',
        draft(materials: [row(rollId: 'gone')]),
        'materials.0.roll:unavailable',
      ),
      ('canal não escolhido', draft(channelId: null), 'channel:missing'),
      ('canal arquivado', draft(channelId: 'gone'), 'channel:unavailable'),
    ];
    for (final (name, current, expected) in cases) {
      test('RN-008-15: $name', () {
        final result = simulate(current, sources());
        expect(all(result), [expected]);
        expect(result.cost, isNull);
        expect(result.quote, isNull);
      });
    }

    test('RN-008-15: rolo de outro tipo não vale', () {
      final result = simulate(
        draft(materials: [row(rollId: 'r1')]),
        sources(rolls: [roll(materialTypeId: 'petg')]),
      );
      expect(pending(result.costIssues), ['materials.0.roll:unavailable']);
    });

    test('RN-008-15: impressora incompleta e sem tarifa', () {
      final result = simulate(
        draft(),
        sources(
          printers: [printer(purchasePrice: null, lifespanHours: null)],
          parameters: settings(tariff: null),
        ),
      );
      expect(pending(result.costIssues), [
        'energyTariff:missing',
        'printerLifespanHours:missing',
        'printerPrice:missing',
      ]);
    });

    test('CA-M008-04: sem tarifa, aparece a pendência, nunca zero', () {
      final result = simulate(
        draft(),
        sources(parameters: settings(tariff: null)),
      );
      expect(result.cost, isNull);
      expect(result.batch.energyTariff, isNull);
      expect(pending(result.costIssues), ['energyTariff:missing']);
    });

    test('RN-008-16: sem canal, com a embalagem informada, o custo fica', () {
      final result = simulate(
        draft(channelId: null, packaging: adjusted('1.50')),
        sources(),
      );
      expect(cents(result.cost!.total), '40.81');
      expect(pending(result.priceIssues), ['channel:missing']);
      expect(result.quote, isNull);
    });
  });

  group('ajustes e campos apagados', () {
    final cleared = <(SimulationDraft, String)>[
      (draft(averagePower: adjusted(null)), 'averagePower'),
      (draft(failureRate: adjusted(null)), 'failureRate'),
      (draft(packaging: adjusted(null)), 'packagingPerPiece'),
      (draft(preparationMinutes: null), 'preparationMinutes'),
      (draft(finishingMinutes: null), 'finishingMinutes'),
      (draft(assemblyMinutes: null), 'assemblyMinutes'),
      (draft(extraCosts: null), 'extraCosts'),
    ];
    for (final (current, field) in cleared) {
      test('RN-008-06: $field apagado não vira zero nem sugestão', () {
        expect(pending(simulate(current, sources()).costIssues), [
          '$field:missing',
        ]);
      });
    }

    final terms = <(SimulationDraft, String)>[
      (draft(commission: adjusted(null)), 'commission'),
      (draft(tax: adjusted(null)), 'tax'),
      (draft(fixedFee: adjusted(null)), 'fixedFee'),
      (draft(margin: adjusted(null)), 'margin'),
    ];
    for (final (current, field) in terms) {
      test('RN-008-16: $field apagado só tira os preços', () {
        final result = simulate(current, sources());
        expect(pending(result.priceIssues), ['$field:missing']);
        expect(result.cost, isNotNull);
        expect(result.quote, isNull);
      });
    }

    test('RN-008-15: taxa por pedido sem unidades', () {
      final result = simulate(
        draft(
          fixedFeeBasis: const Adjustment(FixedFeeBasis.perOrder),
          unitsPerOrder: null,
        ),
        sources(),
      );
      expect(pending(result.priceIssues), ['unitsPerOrder:missing']);
    });

    test('RN-008-15: forma apagada com taxa maior que zero', () {
      final result = simulate(
        draft(fixedFeeBasis: const Adjustment(null)),
        sources(),
      );
      expect(pending(result.priceIssues), ['fixedFeeBasis:missing']);
    });
  });

  test('RN-008-12: a hora de trabalho só é exigida com tempo de trabalho', () {
    final noLabor = sources(parameters: settings(labor: null));
    expect(pending(simulate(draft(), noLabor).costIssues), [
      'laborCostPerHour:missing',
    ]);
    final idle = draft(
      preparationMinutes: 0,
      finishingMinutes: 0,
      assemblyMinutes: 0,
    );
    expect(simulate(idle, noLabor).cost, isNotNull);
  });

  group('canal e preço', () {
    final other = sources(channels: [unconfigured()]);

    test('RN-008-13: canal não configurado começa sem taxas', () {
      final result = simulate(draft(channelId: 'other'), other);
      expect(pending(result.costIssues), ['packagingPerPiece:missing']);
      expect(pending(result.priceIssues), [
        'commission:missing',
        'fixedFee:missing',
        'margin:missing',
        'tax:missing',
      ]);
    });

    test('RN-008-13: os valores podem ser informados só nesta simulação', () {
      final result = simulate(
        draft(
          channelId: 'other',
          packaging: adjusted('1.50'),
          commission: adjusted('14'),
          tax: adjusted('6'),
          fixedFee: adjusted('4'),
          fixedFeeBasis: const Adjustment(FixedFeeBasis.perUnit),
          margin: adjusted('30'),
        ),
        other,
      );
      expect(cents(result.quote!.suggested.price), '28.4');
    });

    test('RN-008-16: soma de 100% ou mais mantém o custo', () {
      final result = simulate(draft(margin: adjusted('80')), sources());
      expect(result.cost, isNotNull);
      expect(pending(result.priceIssues), ['margin:limitReached']);
    });

    test('RN-008-16: pendências de preço aparecem mesmo sem custo', () {
      final result = simulate(
        draft(pieces: null, margin: adjusted(null)),
        sources(),
      );
      expect(pending(result.costIssues), ['pieces:missing']);
      expect(pending(result.priceIssues), ['margin:missing']);
    });

    test('RN-008-17: no markup, o percentual começa vazio', () {
      expect(
        pending(
          simulate(draft(priceMode: PriceMode.markup), sources()).priceIssues,
        ),
        ['markup:missing'],
      );
      expect(
        simulate(
          draft(priceMode: PriceMode.markup, markup: '100'),
          sources(),
        ).quote,
        isNotNull,
      );
    });
  });
}
