// Os casos de `compareSimulations.test.ts` e `copyName.test.ts` do web.
import 'package:controla_fluxo_3d/features/simulations/domain/compare_simulations.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/copy_name.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulate.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

import 'simulation_fixtures.dart';

CostingSnapshot base({int pieces = 4, String weight = '120.00', int? time}) {
  final current = draft(
    pieces: pieces,
    printMinutes: time ?? 330,
    materials: [row(weight: weight)],
  );
  return toCosting(current, simulate(current, sources()))!;
}

/// A mesma simulação com custo unitário e margem trocados.
CostingSnapshot item(String unitCost, [String? netMargin = '30']) {
  final value = base();
  final cost = value.cost;
  final sale = value.quote.suggested;
  return value.withResult(
    cost: (
      components: cost.components,
      total: cost.total,
      unitCost: d(unitCost),
      energyKwh: cost.energyKwh,
      costPerGram: cost.costPerGram,
      costPerHour: cost.costPerHour,
    ),
    quote: (
      minimum: value.quote.minimum,
      suggested: (
        price: sale.price,
        fees: sale.fees,
        profit: sale.profit,
        netMargin: netMargin == null ? null : d(netMargin),
        isLoss: sale.isLoss,
      ),
    ),
  );
}

List<ComparisonCell> row_(List<CostingSnapshot> items, ComparisonKey key) =>
    compareSimulations(items).firstWhere((line) => line.key == key).cells;

void main() {
  group('comparação de simulações', () {
    test('RF-M009-08: as linhas, na ordem da tela', () {
      expect(
        compareSimulations([base(), base()]).map((line) => line.key.name),
        [
          'pieces',
          'weight',
          'printTime',
          'material',
          'energy',
          'depreciation',
          'maintenance',
          'failureReserve',
          'labor',
          'packaging',
          'extras',
          'unitCost',
          'minimumPrice',
          'suggestedPrice',
          'unitProfit',
          'netMargin',
        ],
      );
    });

    test('RN-009-26: o componente por peça é o do lote pelas peças', () {
      final cells = row_([base(), base(pieces: 2)], .material);

      expect(cells[0].value!.value, '3.3');
      expect(cells[1].value!.value, '6.6');
      expect(cells[1].difference!.value, '3.3');
    });

    test('RN-009-26: diferença para a primeira, positiva, negativa e zero', () {
      final cells = row_([
        item('10'),
        item('11.2'),
        item('9'),
        item('10.001'),
      ], .unitCost);

      expect(
        [for (final cell in cells) cell.difference?.value],
        [null, '1.2', '-1', '0'],
      );
    });

    test('RN-009-26: peças, peso e tempo comparados', () {
      final other = base(pieces: 6, weight: '85', time: 300);

      expect(row_([base(), other], .pieces)[1].difference!.value, '2');
      expect(row_([base(), other], .weight)[1].difference!.value, '-35');
      expect(row_([base(), other], .printTime)[1].difference!.value, '-30');
    });

    test('RN-009-27: menor custo e maior margem, com empate parcial', () {
      final items = [
        item('10', '20'),
        item('9', '40'),
        item('9', '40'),
        item('12', '10'),
      ];

      expect(row_(items, .unitCost).map((cell) => cell.highlight), [
        null,
        Highlight.lowestCost,
        Highlight.lowestCost,
        null,
      ]);
      expect(row_(items, .netMargin).map((cell) => cell.highlight), [
        null,
        Highlight.highestMargin,
        Highlight.highestMargin,
        null,
      ]);
    });

    test('RN-009-27: todas iguais depois de arredondar não têm destaque', () {
      final items = [item('10.001', '30.001'), item('10.004', '29.996')];

      expect(row_(items, .unitCost).map((cell) => cell.highlight), [
        null,
        null,
      ]);
      expect(row_(items, .netMargin).map((cell) => cell.highlight), [
        null,
        null,
      ]);
    });

    test('RN-009-27: margem não aplicável não concorre', () {
      final cells = row_([
        item('1', null),
        item('1', '10'),
        item('1', '20'),
      ], .netMargin);

      expect(cells[0].value, isNull);
      expect(cells[0].highlight, isNull);
      expect(cells.map((cell) => cell.highlight), [
        null,
        null,
        Highlight.highestMargin,
      ]);
      expect(cells[1].difference, isNull);
    });
  });

  group('nome da cópia', () {
    test('RF-M009-05: acrescenta " (cópia)"', () {
      expect(copyName('Suporte'), 'Suporte (cópia)');
    });

    for (final (length, kept) in [(142, 142), (143, 142), (150, 142)]) {
      test('RN-009-28: original com $length caracteres mantém $kept', () {
        expect(copyName('a' * length), '${'a' * kept} (cópia)');
      });
    }

    test('RN-009-28: não parte um emoji no corte nem deixa espaço dobrado', () {
      expect(copyName('${'a' * 141}😀bc'), '${'a' * 141} (cópia)');
      expect(copyName('${'a' * 141} bc'), '${'a' * 141} (cópia)');
    });
  });
}
