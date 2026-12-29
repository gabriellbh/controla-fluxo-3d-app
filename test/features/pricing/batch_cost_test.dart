import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/decimal_math.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/batch_cost.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pricing_fixtures.dart';

/// Só 1 h de impressão com 10 g de graça: cada teste liga o componente que
/// quer medir.
BatchInput free({
  int pieces = 1,
  int printMinutes = 60,
  List<MaterialInput>? materials,
  String averagePower = '100',
  String energyTariff = '0',
  String printerPrice = '0',
  String printerLifespanHours = '1000',
  String maintenance = '0',
  int preparation = 0,
  int finishing = 0,
  int assembly = 0,
  String? labor,
  String failureRate = '0',
  String packaging = '0',
  String extras = '0',
}) => batch(
  pieces: pieces,
  printMinutes: printMinutes,
  materials: materials ?? [material('10', '0')],
  averagePower: averagePower,
  energyTariff: energyTariff,
  printerPrice: printerPrice,
  printerLifespanHours: printerLifespanHours,
  maintenanceCostPerHour: maintenance,
  preparationMinutes: preparation,
  finishingMinutes: finishing,
  assemblyMinutes: assembly,
  laborCostPerHour: labor,
  failureRate: failureRate,
  packagingPerPiece: packaging,
  extraCosts: extras,
);

BatchInput full({
  int pieces = 4,
  int preparation = 30,
  String failureRate = '10',
  String packaging = '2',
}) => free(
  pieces: pieces,
  materials: [material('100', '100')],
  energyTariff: '1',
  printerPrice: '1000',
  maintenance: '0.50',
  preparation: preparation,
  labor: '20',
  failureRate: failureRate,
  packaging: packaging,
  extras: '3',
);

BatchCost cost(BatchInput input) => valueOf(calculateBatchCost(input));

Decimal amount(BatchCost result, CostComponent component) =>
    result.components[component]!.amount;

void main() {
  test('CA-M007-02: exemplo da 007 dá o custo unitário exato', () {
    expect(cost(batch()).unitCost, d('10.20210526315789473684'));
  });

  for (final (name, component, input, expected) in [
    (
      'material soma as linhas',
      CostComponent.material,
      free(materials: [material('100', '110'), material('20', '150')]),
      '14',
    ),
    (
      'energia é potência × horas × tarifa',
      CostComponent.energy,
      free(averagePower: '80', printMinutes: 330, energyTariff: '0.95'),
      '0.418',
    ),
    (
      '1 h 30 min vale 1,5 h',
      CostComponent.maintenance,
      free(printMinutes: 90, maintenance: '2'),
      '3',
    ),
    (
      'depreciação pela vida útil',
      CostComponent.depreciation,
      free(
        printMinutes: 330,
        printerPrice: '2400',
        printerLifespanHours: '6000',
      ),
      '2.2',
    ),
    (
      'depreciação sem valor por hora arredondado',
      CostComponent.depreciation,
      free(
        printMinutes: 180,
        printerPrice: '2000',
        printerLifespanHours: '3000',
      ),
      '2',
    ),
    (
      'mão de obra soma os três tempos',
      CostComponent.labor,
      free(preparation: 10, finishing: 15, assembly: 5, labor: '30'),
      '15',
    ),
  ]) {
    test('RF-M007-01: $name', () {
      expect(amount(cost(input), component), d(expected));
    });
  }

  test('RF-M007-01: consumo em kWh', () {
    final result = cost(free(averagePower: '80', printMinutes: 330));
    expect(result.energyKwh, d('0.44'));
  });

  test('RF-M007-01: reserva é base ÷ (1 − falhas) − base', () {
    final result = cost(
      free(materials: [material('90', '100')], failureRate: '10'),
    );
    expect(amount(result, CostComponent.failureReserve), d('1'));
    expect(result.total, d('10'));
  });

  test('RF-M007-01: reserva de 99,99% é calculada', () {
    final result = cost(
      free(materials: [material('1', '1')], failureRate: '99.99'),
    );
    expect(result.total, d('10'));
  });

  test('RF-M007-01: embalagem por peça e adicionais do lote', () {
    final result = cost(free(pieces: 4, packaging: '1.50', extras: '2'));
    expect(amount(result, CostComponent.packaging), d('6'));
    expect(amount(result, CostComponent.extras), d('2'));
    expect(result.total, d('8'));
    expect(result.unitCost, d('2'));
  });

  test('RF-M007-01: reserva de 0% não altera o custo', () {
    final result = cost(full(failureRate: '0'));
    expect(amount(result, CostComponent.failureReserve), d('0'));
  });

  test('RF-M007-01: mão de obra e embalagem não alteram a reserva', () {
    expect(
      amount(
        cost(full(preparation: 600, packaging: '50')),
        CostComponent.failureReserve,
      ),
      amount(cost(full()), CostComponent.failureReserve),
    );
  });

  test('RF-M007-01: mais peças só mudam a embalagem', () {
    final one = cost(full(pieces: 1));
    final four = cost(full());
    for (final component in CostComponent.values) {
      if (component == CostComponent.packaging) continue;
      expect(amount(four, component), amount(one, component));
    }
    expect(amount(one, CostComponent.packaging), d('2'));
    expect(amount(four, CostComponent.packaging), d('8'));
  });

  test('RF-M007-01: custo unitário rateia o total', () {
    final result = cost(free(pieces: 3, extras: '2'));
    expect(result.unitCost, d('0.66666666666666666667'));
  });

  test('RF-M007-01: custo por grama e por hora usam o total', () {
    final result = cost(free(printMinutes: 90, extras: '30'));
    expect(result.costPerGram, d('3'));
    expect(result.costPerHour, d('20'));
  });

  test('RF-M007-01: componentes na ordem do web', () {
    expect(cost(batch()).components.keys, CostComponent.values);
  });

  test('RF-M007-01: as participações somam 100%', () {
    final sum = cost(full()).components.values
        .map((component) => component.share!)
        .reduce(addDecimals);
    expect(roundDecimal(sum, 15), d('100'));
  });

  test('RF-M007-01: custo zero não tem participação', () {
    final result = cost(free());
    expect(result.total, d('0'));
    expect(result.unitCost, d('0'));
    expect(
      result.components.values.map((component) => component.share),
      everyElement(isNull),
    );
  });

  test('RN-M007-01: três parcelas de 2/3 somam 2, sem resíduo', () {
    final result = cost(
      free(
        printMinutes: 20,
        averagePower: '2000',
        energyTariff: '1',
        maintenance: '2',
        printerPrice: '2',
        printerLifespanHours: '1',
      ),
    );
    expect(result.total, d('2'));
    expect(result.unitCost, d('2'));
  });

  test('RF-M007-02: entrada inválida devolve só os erros', () {
    expect(issuesOf(calculateBatchCost(free(pieces: 0))), [
      (field: BatchField.pieces, reason: IssueReason.notPositive),
    ]);
  });

  test('RF-M007-01: valores de apoio', () {
    expect(materialRowCost(d('1'), d('1')), d('0.001'));
    expect(perPiece(d('2'), 3), d('0.66666666666666666667'));
    expect(
      perBatch(d('0.66666666666666666667'), 3),
      d('2.00000000000000000001'),
    );
    expect(componentShare(d('1'), d('3')), d('33.33333333333333333333'));
    expect(componentShare(d('1'), d('0')), isNull);
  });
}
