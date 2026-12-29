// Os casos de `savedValues.test.ts` e `keepSavedResult.test.ts` do web.
import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/rules_version.dart';
import 'package:controla_fluxo_3d/features/settings/domain/settings.dart';
import 'package:controla_fluxo_3d/features/settings/domain/settings_rules.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/compare_channels.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/keep_saved_result.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/saved_values.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulate.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

import 'simulation_fixtures.dart';

const _abs = (materialTypeId: 'abs', materialName: 'ABS');

/// Os cadastros de quando a simulação foi salva.
SimulationSources before() => sources(
  printers: [
    printer(
      materialPowers: [
        (
          materialTypeId: _abs.materialTypeId,
          materialName: _abs.materialName,
          power: d('95'),
        ),
      ],
    ),
    printer(
      id: 'p2',
      isDefault: false,
      purchasePrice: '5000',
      defaultPower: '200',
    ),
  ],
  materialTypes: [
    type(),
    type(id: 'abs', name: 'ABS', defaultCostPerKg: '150'),
  ],
  rolls: [
    roll(),
    roll(id: 'r2', purchasePrice: '300'),
  ],
  channels: [channel(), feira()],
);

ChannelSummary feira() => channel(
  id: 'feira',
  name: 'Feira',
  commission: '2',
  packagingCost: '0.10',
  isDefault: false,
);

/// Os cadastros de hoje: tudo o que entra no cálculo mudou.
SimulationSources after({
  bool saved = true,
  bool rolls = true,
  bool shopee = true,
  String? otherMaintenance,
}) => sources(
  printers: [
    if (saved)
      printer(
        purchasePrice: '3000',
        lifespanHours: 5000,
        defaultPower: '90',
        maintenance: '9',
        materialPowers: [
          (materialTypeId: 'abs', materialName: 'ABS', power: d('130')),
        ],
      ),
    printer(
      id: 'p2',
      isDefault: false,
      purchasePrice: '5000',
      defaultPower: '200',
      maintenance: otherMaintenance,
    ),
  ],
  materialTypes: [
    type(defaultCostPerKg: '500'),
    type(id: 'abs', name: 'ABS', defaultCostPerKg: '150'),
  ],
  rolls: [
    if (rolls) ...[
      roll(purchasePrice: '900'),
      roll(id: 'r2', purchasePrice: '300'),
    ],
  ],
  channels: [
    if (shopee)
      channel(
        commission: '20',
        tax: '9',
        fixedFee: '8',
        targetMargin: '40',
        packagingCost: '5',
      ),
    feira(),
  ],
  parameters: Settings(
    info: settings().info,
    energy: (tariff: d('2'), updatedOn: '2026-12-25', notes: null),
    maintenance: (
      mode: MaintenanceMode.direct,
      costPerHour: d('1'),
      monthlyBudget: null,
      monthlyHours: null,
    ),
    labor: (costPerHour: d('50')),
    production: (failureRate: d('20')),
  ),
);

List<MaterialDraft> lines({
  String materialTypeId = 'pla',
  String? rollId,
  String weight = '120.00',
}) => [
  row(
    savedLine: 0,
    materialTypeId: materialTypeId,
    rollId: rollId,
    weight: weight,
  ),
];

CostingSnapshot save(SimulationDraft current, [SimulationSources? from]) =>
    toCosting(current, simulate(current, from ?? before()))!;

/// O rascunho como a tela o monta ao abrir o registro, com [change] por cima.
SimulationDraft opened(
  SimulationDraft original, {
  List<MaterialDraft>? materials,
  String? printerId,
  Object? pieces = 0,
}) => SimulationDraft(
  printerId: printerId ?? original.printerId,
  pieces: pieces == 0 ? original.pieces : pieces as int?,
  printMinutes: original.printMinutes,
  materials:
      materials ??
      [
        for (final (index, line) in original.materials.indexed)
          (
            savedLine: index,
            materialTypeId: line.materialTypeId,
            rollId: line.rollId,
            weight: line.weight,
          ),
      ],
  averagePower: original.averagePower,
  preparationMinutes: original.preparationMinutes,
  finishingMinutes: original.finishingMinutes,
  assemblyMinutes: original.assemblyMinutes,
  failureRate: original.failureRate,
  packaging: original.packaging,
  extraCosts: original.extraCosts,
  channelId: original.channelId,
  commission: original.commission,
  tax: original.tax,
  fixedFee: original.fixedFee,
  fixedFeeBasis: original.fixedFeeBasis,
  unitsPerOrder: original.unitsPerOrder,
  priceMode: original.priceMode,
  margin: original.margin,
  markup: original.markup,
);

typedef Reopened = ({
  SavedValues saved,
  SimulationDraft draft,
  EffectiveSources effective,
  Calculation calculation,
});

Reopened reopen(
  SimulationDraft original, {
  List<MaterialDraft>? materials,
  String? printerId,
  SimulationSources? current,
  SimulationSources? from,
}) {
  final saved = savedValuesOf(save(original, from));
  final draft = opened(original, materials: materials, printerId: printerId);
  final effective = withSaved(draft, current ?? after(), saved);
  return (
    saved: saved,
    draft: draft,
    effective: effective,
    calculation: simulate(draft, effective),
  );
}

/// Os números que a tela mostra, para comparar dois resultados.
List<String?> numbers(Calculation calculation) => [
  calculation.cost?.total.value,
  calculation.cost?.unitCost.value,
  calculation.quote?.minimum.value,
  calculation.quote?.suggested.price.value,
  calculation.quote?.suggested.profit.value,
];

const _perKg = '133.3333333333333333333333333333333333333333';
const _perKg2 = '413.3333333333333333333333333333333333333333';

void main() {
  group('valores salvos', () {
    test('CA-M009-01: sem trocar nada, os cadastros novos não mudam o '
        'cálculo', () {
      final original = draft();
      final result = reopen(original).calculation;

      expect(numbers(result), numbers(simulate(original, before())));
    });

    test(
      'CA-M009-08: mudar só o peso usa o kWh, o custo e as taxas salvos',
      () {
        final result = reopen(draft(), materials: lines(weight: '200'));

        expect(
          numbers(result.calculation),
          numbers(simulate(result.draft, before())),
        );
        expect(result.calculation.batch.energyTariff, d('0.950000'));
      },
    );

    test('CA-M009-09: trocar o rolo busca só o custo dele, e voltar recupera '
        'o salvo', () {
      final original = draft(materials: [row(rollId: 'r1')]);
      final changed = reopen(
        original,
        materials: lines(rollId: 'r2'),
      ).calculation;

      expect(changed.materials.first.costPerKg!.value, _perKg2);
      expect(changed.batch.energyTariff, d('0.950000'));
      expect(changed.batch.printerPrice, d('2400.00'));
      expect(changed.terms.commission, d('14.00'));

      final back = reopen(original, materials: lines(rollId: 'r1'));
      expect(back.calculation.materials.first.costPerKg!.value, _perKg);
    });

    test('RN-009-07: trocar a impressora busca os dados dela, e a geral salva '
        'continua', () {
      final changed = reopen(draft(), printerId: 'p2').calculation;

      expect(changed.batch.printerPrice, d('5000'));
      expect(changed.batch.averagePower, d('200'));
      expect(changed.batch.energyTariff, d('0.950000'));
      expect(changed.maintenance!.costPerHour, d('0.20'));
      expect(changed.maintenance!.source, MaintenanceSource.general);
    });

    test(
      'RN-009-07: manutenção salva da impressora não passa para a outra',
      () {
        final from = sources(printers: [printer(maintenance: '3')]);
        final same = reopen(draft(), from: from).calculation;
        final changed = reopen(
          draft(),
          printerId: 'p2',
          from: from,
        ).calculation;

        expect(same.maintenance!.costPerHour, d('3'));
        expect(changed.maintenance!.costPerHour, d('1'));
        expect(changed.maintenance!.source, MaintenanceSource.general);
      },
    );

    test('CA-M009-10: trocar o tipo atualiza a potência não ajustada', () {
      final abs = lines(materialTypeId: 'abs');
      final changed = reopen(draft(), materials: abs).calculation;
      final adjustedPower = reopen(
        draft(averagePower: adjusted('70')),
        materials: abs,
      ).calculation;

      expect(changed.batch.averagePower, d('130'));
      expect(adjustedPower.batch.averagePower, d('70'));
      expect(adjustedPower.suggestions.averagePower, d('130'));
    });

    test('RN-009-08: a potência salva vale com o mesmo conjunto de tipos', () {
      String? power(List<MaterialDraft> materials) => reopen(
        draft(),
        materials: materials,
      ).calculation.batch.averagePower?.value;

      expect(power(lines(weight: '999')), '80.00');
      expect(
        power([...lines(), row(materialTypeId: null, weight: null)]),
        '80.00',
      );
      expect(power([...lines(), row()]), '80.00');
      expect(
        power([...lines(), row(materialTypeId: 'abs', weight: '999')]),
        '130',
      );
    });

    test('RN-009-08: remover um tipo também atualiza', () {
      final original = draft(
        materials: [
          row(),
          row(materialTypeId: 'abs', weight: '500'),
        ],
      );

      expect(reopen(original).calculation.batch.averagePower, d('95'));
      expect(
        reopen(original, materials: lines()).calculation.batch.averagePower,
        d('90'),
      );
    });

    test('RN-009-02: o mesmo tipo em linha salva e nova usa o custo de cada '
        'uma', () {
      final result = reopen(
        draft(),
        materials: [...lines(), row()],
      ).calculation;

      expect(
        [for (final line in result.materials) line.costPerKg!.value],
        ['110.000000', '500'],
      );
    });

    test(
      'RN-009-02: remover uma linha no meio não desloca os custos salvos',
      () {
        final original = draft(
          materials: [
            row(rollId: 'r1'),
            row(materialTypeId: 'abs'),
            row(rollId: 'r2'),
          ],
        );
        final result = reopen(
          original,
          materials: [
            row(rollId: 'r1', savedLine: 0),
            row(rollId: 'r2', savedLine: 2),
          ],
        ).calculation;

        expect(
          [for (final line in result.materials) line.costPerKg!.value],
          [_perKg, _perKg2],
        );
      },
    );

    test('CA-M009-10: impressora arquivada continua legível e calcula', () {
      final result = reopen(draft(), current: after(saved: false));

      expect(result.effective.printers.map((item) => item.id), ['p2', 'a1']);
      expect(result.effective.archived.printer, isTrue);
      expect(result.effective.powerToCheck, isFalse);
      expect(numbers(result.calculation), numbers(simulate(draft(), before())));
    });

    test('RN-009-09: arquivada e tipo trocado mantêm a potência salva, para '
        'conferir', () {
      final result = reopen(
        draft(),
        materials: lines(materialTypeId: 'abs'),
        current: after(saved: false),
      );

      expect(result.calculation.batch.averagePower, d('80.00'));
      expect(result.effective.powerToCheck, isTrue);
    });

    test('RN-009-17: rolo arquivado só é oferecido à linha que o salvou', () {
      final original = draft(materials: [row(rollId: 'r1')]);
      final result = reopen(
        original,
        materials: [
          ...lines(rollId: 'r1'),
          row(),
        ],
        current: after(rolls: false),
      );

      expect(result.effective.lineRolls, [
        (id: 'r1', materialTypeId: 'pla', label: 'PLA · Voolt · Preto'),
        null,
      ]);
      expect(result.effective.archived.lines, [true, false]);
      expect(result.calculation.materials.first.roll!.id, 'r1');
      expect(result.calculation.materials.first.costPerKg!.value, _perKg);
    });

    test('RN-009-17: canal arquivado continua legível', () {
      final result = reopen(draft(), current: after(shopee: false));

      expect(result.effective.archived.channel, isTrue);
      expect(result.calculation.channel!.name, 'Shopee');
      expect(result.calculation.channel!.isArchived, isTrue);
      expect(numbers(result.calculation), numbers(simulate(draft(), before())));
    });

    test('RN-009-10 e RN-009-03: trocar o canal usa os atuais, e voltar traz '
        'taxas e ajustes', () {
      final original = draft(
        commission: adjusted('11'),
        margin: adjusted('25'),
      );
      final result = reopen(original);

      final changed = withChannel(result.draft, 'feira', result.saved);
      expect(changed.commission, isNull);
      expect(changed.margin, isNull);
      final calculation = simulate(
        changed,
        withSaved(changed, after(), result.saved),
      );
      expect(calculation.terms.commission, d('2'));
      expect(calculation.batch.packagingPerPiece, d('0.10'));

      final back = withChannel(changed, 'shopee', result.saved);
      expect(back.commission, adjusted('11'));
      expect(back.margin, adjusted('25'));
      expect(
        numbers(simulate(back, withSaved(back, after(), result.saved))),
        numbers(simulate(original, before())),
      );
    });

    test('RN-009-11: campo ajustado ao salvar tem como sugestão o valor '
        'atual', () {
      final result = reopen(draft(commission: adjusted('11'))).calculation;

      expect(result.suggestions.commission, d('20'));
      expect(result.suggestions.tax, d('6.00'));
    });

    test('RN-009-06: valor da hora e margem não salvos usam os atuais', () {
      final result = reopen(
        draft(
          preparationMinutes: 0,
          finishingMinutes: 0,
          assemblyMinutes: 0,
          priceMode: PriceMode.markup,
          markup: '50',
        ),
      );

      expect(result.saved.laborCostPerHour, isNull);
      expect(result.saved.channel.margin, isNull);
      expect(result.calculation.batch.laborCostPerHour, d('50'));
      expect(result.calculation.suggestions.margin, d('40'));
    });

    test('RN-009-12: cada linha da comparação é o resultado de escolher o '
        'canal', () {
      final original = draft(commission: adjusted('11'));
      final result = reopen(original);
      final selected = withChannel(result.draft, 'feira', result.saved);

      final rows = compareChannels(
        selected,
        withSaved(selected, after(), result.saved),
        result.saved,
      ).rows;

      expect(rows.map((item) => item.channel.id), ['feira', 'shopee']);
      expect(
        rows[1].quote.suggested.price,
        simulate(original, before()).quote!.suggested.price,
      );
    });
  });

  group('resultado mantido', () {
    /// Um registro com um resultado que o motor de hoje não daria.
    CostingSnapshot stored(SimulationDraft current) {
      final costing = save(current, sources());
      return CostingSnapshot(
        printerId: costing.printerId,
        printerName: costing.printerName,
        pieces: costing.pieces,
        printMinutes: costing.printMinutes,
        averagePower: costing.averagePower,
        energyTariff: costing.energyTariff,
        printerPrice: costing.printerPrice,
        printerLifespanHours: costing.printerLifespanHours,
        maintenanceCostPerHour: costing.maintenanceCostPerHour,
        maintenanceSource: costing.maintenanceSource,
        preparationMinutes: costing.preparationMinutes,
        finishingMinutes: costing.finishingMinutes,
        assemblyMinutes: costing.assemblyMinutes,
        laborCostPerHour: costing.laborCostPerHour,
        failureRate: costing.failureRate,
        packagingPerPiece: costing.packagingPerPiece,
        extraCosts: costing.extraCosts,
        channelId: costing.channelId,
        channelName: costing.channelName,
        commission: costing.commission,
        tax: costing.tax,
        fixedFee: costing.fixedFee,
        fixedFeeBasis: costing.fixedFeeBasis,
        unitsPerOrder: costing.unitsPerOrder,
        priceMode: costing.priceMode,
        margin: costing.margin,
        markup: costing.markup,
        adjustedFields: costing.adjustedFields,
        rulesVersion: 99,
        materials: costing.materials,
        totalWeight: costing.totalWeight,
        cost: costing.cost,
        quote: (minimum: Decimal('123.45'), suggested: costing.quote.suggested),
      );
    }

    Calculation kept(SimulationDraft original, {SimulationDraft? change}) {
      final record = stored(original);
      final current = opened(change ?? original);
      final effective = withSaved(current, sources(), savedValuesOf(record));
      return keepSavedResult(simulate(current, effective), current, record);
    }

    test('CA-M009-02: sem mudança, mantém os números e a versão das '
        'regras', () {
      final result = kept(draft());

      expect(result.rulesVersion, 99);
      expect(result.quote!.minimum, d('123.45'));
      expect(result.costIssues, isEmpty);
      expect(result.priceIssues, isEmpty);
      expect(result.kept, isNotNull);
    });

    test('RN-009-04: o retrato gravado é o original', () {
      final record = stored(draft());
      final current = opened(draft());
      final effective = withSaved(current, sources(), savedValuesOf(record));
      final written = toCosting(
        current,
        keepSavedResult(simulate(current, effective), current, record),
      )!;

      expect(written.rulesVersion, 99);
      expect(written.quote.minimum, d('123.45'));
      expect(written.materials, record.materials);
      expect(written.adjustedFields, record.adjustedFields);
    });

    test('RN-009-04: o que não entra na conta não recalcula', () {
      expect(
        kept(
          draft(),
          change: draft(
            materials: [row(weight: '120')],
            extraCosts: d('2'),
          ),
        ).kept,
        isNotNull,
      );
      expect(
        kept(
          draft(preparationMinutes: 0, finishingMinutes: 0, assemblyMinutes: 0),
        ).kept,
        isNotNull,
      );
      final markup = draft(priceMode: PriceMode.markup, markup: '50');
      expect(
        kept(
          markup,
          change: draft(
            priceMode: PriceMode.markup,
            markup: '50',
            margin: adjusted('12'),
          ),
        ).kept,
        isNotNull,
      );
      expect(kept(draft(), change: draft(unitsPerOrder: 7)).kept, isNotNull);
    });

    final changes = <String, SimulationDraft>{
      'peças': draft(pieces: 5),
      'tempo': draft(printMinutes: 331),
      'peso': draft(materials: [row(weight: '121')]),
      'material a mais': draft(
        materials: [
          row(),
          row(weight: '0'),
        ],
      ),
      'potência': draft(averagePower: adjusted('81')),
      'preparação': draft(preparationMinutes: 11),
      'acabamento': draft(finishingMinutes: 11),
      'montagem': draft(assemblyMinutes: 11),
      'reserva': draft(failureRate: adjusted('6')),
      'embalagem': draft(packaging: adjusted('2')),
      'outros custos': draft(extraCosts: d('3')),
      'comissão': draft(commission: adjusted('15')),
      'imposto': draft(tax: adjusted('7')),
      'taxa fixa': draft(fixedFee: adjusted('5')),
      'forma da taxa': draft(
        fixedFeeBasis: const Adjustment(FixedFeeBasis.perOrder),
        unitsPerOrder: 2,
      ),
      'margem': draft(margin: adjusted('31')),
      'modo de preço': draft(priceMode: PriceMode.markup, markup: '50'),
    };
    for (final MapEntry(key: name, value: change) in changes.entries) {
      test('RN-009-05: mudar $name recalcula com as regras atuais', () {
        final result = kept(draft(), change: change);

        expect(result.kept, isNull);
        expect(result.rulesVersion, pricingRulesVersion);
      });
    }

    test('RN-009-05: com pendência, nada é mantido', () {
      final record = stored(draft());
      final current = opened(draft(), pieces: null);
      final effective = withSaved(current, sources(), savedValuesOf(record));
      final result = keepSavedResult(
        simulate(current, effective),
        current,
        record,
      );

      expect(result.kept, isNull);
      expect(result.cost, isNull);
    });
  });
}
