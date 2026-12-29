// Os casos de `parameterUpdate.test.ts` do web.
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:controla_fluxo_3d/features/settings/domain/settings.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/parameter_update.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/saved_values.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulate.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

import 'saved_values_test.dart' show opened, numbers;
import 'simulation_fixtures.dart';

/// Abre a simulação salva sobre os cadastros de hoje e planeja a atualização.
UpdatePlan plan(
  SimulationSources current, {
  SimulationDraft? original,
  SimulationSources? before,
  String? printerId,
  Object? pieces = 0,
  Substitutes substitutes = noSubstitutes,
}) {
  final base = original ?? draft();
  final saved = savedValuesOf(
    toCosting(base, simulate(base, before ?? sources()))!,
  );
  return planUpdate(
    opened(base, printerId: printerId, pieces: pieces),
    current,
    saved,
    substitutes,
  );
}

List<List<Object?>> summary(UpdatePlan result) => [
  for (final change in result.changes)
    [change.parameter, '${change.before}', '${change.after}'],
];

Calculation applied(UpdatePlan result, SimulationSources current) =>
    simulate(result.draft, withSaved(result.draft, current, result.saved));

Settings _with({
  String? tariff = '0.950000',
  String labor = '30.00',
  String failureRate = '5.00',
}) {
  final base = settings(tariff: tariff, labor: labor);
  return Settings(
    info: base.info,
    energy: base.energy,
    maintenance: base.maintenance,
    labor: base.labor,
    production: (failureRate: d(failureRate)),
  );
}

void main() {
  test('RF-M009-06: sem diferença, não há mudança', () {
    final result = plan(sources());

    expect(result.changes, isEmpty);
    expect(result.kept, isEmpty);
    expect(result.unavailable.printer, isFalse);
    expect(result.unavailable.channel, isFalse);
    expect(result.unavailable.lines, isEmpty);
  });

  final cases = <String, (SimulationSources, Parameter, String, String)>{
    'custo do material': (
      sources(materialTypes: [type(defaultCostPerKg: '200')]),
      .material,
      '110.000000',
      '200',
    ),
    'valor da impressora': (
      sources(printers: [printer(purchasePrice: '3000')]),
      .printerPrice,
      '2400.00',
      '3000',
    ),
    'vida útil': (
      sources(printers: [printer(lifespanHours: 5000)]),
      .lifespan,
      '6000',
      '5000',
    ),
    'manutenção': (
      sources(printers: [printer(maintenance: '9')]),
      .maintenance,
      '0.20',
      '9',
    ),
    'potência': (
      sources(printers: [printer(defaultPower: '90')]),
      .power,
      '80.00',
      '90',
    ),
    'kWh': (sources(parameters: _with(tariff: '2')), .tariff, '0.950000', '2'),
    'valor da hora': (
      sources(parameters: _with(labor: '50')),
      .labor,
      '30.00',
      '50',
    ),
    'reserva': (
      sources(parameters: _with(failureRate: '9')),
      .failureRate,
      '5.00',
      '9',
    ),
    'embalagem': (
      sources(channels: [channel(packagingCost: '3')]),
      .packaging,
      '1.50',
      '3',
    ),
    'comissão': (
      sources(channels: [channel(commission: '20')]),
      .commission,
      '14.00',
      '20',
    ),
    'imposto': (sources(channels: [channel(tax: '9')]), .tax, '6.00', '9'),
    'taxa fixa': (
      sources(channels: [channel(fixedFee: '8')]),
      .fixedFee,
      '4.00',
      '8',
    ),
    'forma da taxa': (
      sources(channels: [channel(fixedFeeBasis: FixedFeeBasis.perOrder)]),
      .fixedFeeBasis,
      'FixedFeeBasis.perUnit',
      'FixedFeeBasis.perOrder',
    ),
    'margem': (
      sources(channels: [channel(targetMargin: '40')]),
      .margin,
      '30.00',
      '40',
    ),
  };
  for (final MapEntry(key: name, value: (current, parameter, from, to))
      in cases.entries) {
    test('RN-009-19: $name', () {
      final result = plan(current);

      expect(summary(result), [
        [parameter, from, to],
      ]);
      expect(numbers(applied(result, current)), numbers(result.after!));
      expect(
        numbers(applied(result, current)),
        numbers(simulate(draft(), current)),
      );
    });
  }

  test('CA-M009-11: campos ajustados não mudam nem geram aviso', () {
    final current = sources(
      channels: [channel(commission: '20', tax: '9')],
    );
    final result = plan(current, original: draft(commission: adjusted('11')));

    expect(summary(result), [
      [Parameter.tax, '6.00', '9'],
    ]);
    expect(result.after!.terms.commission, d('11'));
  });

  test('RN-009-18: o que não entra na conta não gera aviso', () {
    final noWork = draft(
      preparationMinutes: 0,
      finishingMinutes: 0,
      assemblyMinutes: 0,
    );
    expect(
      plan(
        sources(parameters: _with(labor: '50')),
        original: noWork,
      ).changes,
      isEmpty,
    );
    expect(
      plan(
        sources(channels: [channel(targetMargin: '40')]),
        original: draft(priceMode: PriceMode.markup, markup: '50'),
      ).changes,
      isEmpty,
    );
  });

  test(
    'RN-009-18: mudar só o nome não gera aviso, e o nome novo é copiado',
    () {
      final current = sources(
        materialTypes: [type(name: 'PLA+')],
        channels: [channel(name: 'Shopee BR')],
      );
      final result = plan(current);

      expect(result.changes, isEmpty);
      expect(result.after!.channel!.name, 'Shopee BR');
      expect(result.after!.materials.first.type!.name, 'PLA+');
    },
  );

  test('RN-009-21: parâmetro sem valor atual mantém o salvo', () {
    final current = sources(
      parameters: _with(tariff: null),
      materialTypes: [type(defaultCostPerKg: null)],
    );
    final result = plan(current);

    expect(result.changes, isEmpty);
    expect(result.kept, [Parameter.material, Parameter.tariff]);
    expect(
      numbers(applied(result, current)),
      numbers(simulate(draft(), sources())),
    );
  });

  test('RN-009-21: sem valor atual junto com outros que mudam', () {
    final current = sources(
      parameters: _with(tariff: null),
      printers: [printer(purchasePrice: null, lifespanHours: 5000)],
    );
    final result = plan(current);

    expect(result.kept, [Parameter.printerPrice, Parameter.tariff]);
    expect(summary(result), [
      [Parameter.lifespan, '6000', '5000'],
    ]);
    expect(result.after!.cost, isNotNull);
  });

  test('CA-M009-10: impressora arquivada exige substituto', () {
    final current = sources(
      printers: [printer(id: 'p2', purchasePrice: '5000')],
    );
    final pendingPlan = plan(current);

    expect(pendingPlan.unavailable.printer, isTrue);
    expect(pendingPlan.after, isNull);
    expect(pendingPlan.kept, isEmpty);

    final done = plan(
      current,
      substitutes: (printerId: 'p2', channelId: null, rolls: const {}),
    );
    expect(done.draft.printerId, 'p2');
    expect(summary(done), [
      [Parameter.printerPrice, '2400.00', '5000'],
    ]);
    expect(numbers(applied(done, current)), numbers(done.after!));
  });

  for (final (name, chosen, cost) in [
    ('outro rolo', 'r2', '413.3333333333333333333333333333333333333333'),
    ('o custo padrão', null, '110.000000'),
  ]) {
    test('RN-009-20: rolo arquivado trocado por $name', () {
      final rolled = draft(materials: [row(rollId: 'r1')]);
      final before = sources(rolls: [roll()]);
      final current = sources(
        rolls: [roll(id: 'r2', purchasePrice: '300')],
      );
      final waiting = plan(current, original: rolled, before: before);
      final done = plan(
        current,
        original: rolled,
        before: before,
        substitutes: (printerId: null, channelId: null, rolls: {0: chosen}),
      );

      expect(waiting.unavailable.lines, [0]);
      expect(waiting.after, isNull);
      expect(done.draft.materials.first.rollId, chosen);
      expect(done.after!.materials.first.costPerKg!.value, cost);
    });
  }

  test('RN-009-20: canal substituto descarta taxas e margem ajustadas', () {
    final current = sources(
      channels: [channel(id: 'feira', name: 'Feira', commission: '2')],
    );
    final original = draft(
      commission: adjusted('11'),
      packaging: adjusted('9'),
    );
    final waiting = plan(current, original: original);
    final done = plan(
      current,
      original: original,
      substitutes: (printerId: null, channelId: 'feira', rolls: const {}),
    );

    expect(waiting.unavailable.channel, isTrue);
    expect(waiting.after, isNull);
    expect(done.draft.commission, isNull);
    expect(done.draft.packaging, adjusted('9'));
    expect(summary(done), [
      [Parameter.commission, '11', '2'],
    ]);
  });

  test('RN-009-20: item arquivado que já não está escolhido não pede '
      'substituto', () {
    final other = printer(id: 'p2');
    final result = plan(
      sources(printers: [other]),
      before: sources(printers: [printer(), other]),
      printerId: 'p2',
    );

    expect(result.unavailable.printer, isFalse);
    expect(result.after, isNotNull);
  });

  test('RF-M009-06: formulário com pendência mostra as mudanças', () {
    final result = plan(sources(parameters: _with(tariff: '2')), pieces: null);

    expect(summary(result), [
      [Parameter.tariff, '0.950000', '2'],
    ]);
    expect(result.after!.cost, isNull);
  });
}
