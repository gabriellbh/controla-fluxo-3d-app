import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/decimal_math.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/batch_cost.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/price.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pricing_fixtures.dart';

// Valores fictícios da spec 007 do web §7. O web confere o texto formatado;
// aqui o motor não formata, então se compara o número arredondado.

SaleTerms terms({
  String fixedFee = '4.00',
  FixedFeeBasis? basis = FixedFeeBasis.perUnit,
  int? unitsPerOrder,
  PriceMode mode = PriceMode.margin,
  String tax = '6.00',
  String commission = '14.00',
}) => SaleTerms(
  commission: d(commission),
  tax: d(tax),
  fixedFee: d(fixedFee),
  fixedFeeBasis: basis,
  unitsPerOrder: unitsPerOrder,
  priceMode: mode,
  markup: d('100.00'),
  margin: d('30.00'),
);

void main() {
  final cost = valueOf(calculateBatchCost(batch()));
  Decimal cents(Decimal value) => roundDecimal(value, 2);
  PriceQuote quote(SaleTerms sale, [Decimal? unitCost]) =>
      valueOf(quotePrice(unitCost ?? cost.unitCost, sale));

  for (final (component, exact, share) in [
    (CostComponent.material, '13.2', '32.35'),
    (CostComponent.energy, '0.418', '1.02'),
    (CostComponent.depreciation, '2.2', '5.39'),
    (CostComponent.maintenance, '1.1', '2.7'),
    (CostComponent.failureReserve, '0.890421', '2.18'),
    (CostComponent.labor, '15', '36.76'),
    (CostComponent.packaging, '6', '14.7'),
    (CostComponent.extras, '2', '4.9'),
  ]) {
    test('CA-M007-02: componente ${component.name}', () {
      final (:amount, share: actual) = cost.components[component]!;
      expect(roundDecimal(amount, 6), d(exact));
      expect(cents(actual!), d(share));
    });
  }

  test('CA-M007-02: total, custo unitário e consumo', () {
    expect(roundDecimal(cost.total, 6), d('40.808421'));
    expect(roundDecimal(cost.unitCost, 6), d('10.202105'));
    expect(cost.energyKwh, d('0.44'));
  });

  for (final (name, sale, minimum, price, fees, profit, margin) in [
    ('margem 30%', terms(), '17.76', '28.4', '9.68', '8.52', '29.99'),
    (
      'markup 100%',
      terms(mode: PriceMode.markup),
      '17.76',
      '30.51',
      '10.1',
      '10.21',
      '33.45',
    ),
    (
      'margem 30% sem taxa fixa',
      terms(fixedFee: '0', basis: null),
      '12.76',
      '20.4',
      '4.08',
      '6.12',
      '29.99',
    ),
  ]) {
    test('CA-M007-02: cenário $name', () {
      final result = quote(sale);
      expect(result.minimum, d(minimum));
      expect(result.suggested.price, d(price));
      expect(cents(result.suggested.fees), d(fees));
      expect(cents(result.suggested.profit), d(profit));
      expect(cents(result.suggested.netMargin!), d(margin));
    });
  }

  test('CA-M007-02: cenário taxa por pedido com 2 unidades', () {
    final result = quote(
      terms(basis: FixedFeeBasis.perOrder, unitsPerOrder: 2),
    );
    expect(result.minimum, d('15.26'));
    expect(result.suggested.price, d('24.4'));
  });

  test('RF-M007-01: o mesmo lote com outra embalagem', () {
    final boxed = valueOf(calculateBatchCost(batch(packagingPerPiece: '3.00')));
    expect(cents(boxed.unitCost), d('11.7'));
    expect(
      boxed.components[CostComponent.failureReserve]!.amount,
      cost.components[CostComponent.failureReserve]!.amount,
    );
    expect(quote(terms(), boxed.unitCost).minimum, d('19.63'));
  });

  test('RF-M007-02: condições de venda inválidas não impedem o custo', () {
    expect(issuesOf(quotePrice(cost.unitCost, terms(tax: '90'))), [
      (field: TermsField.tax, reason: IssueReason.limitReached),
    ]);
    expect(valueOf(calculateBatchCost(batch())).total, cost.total);
  });

  test('RF-M007-01: mudar as taxas não muda o custo', () {
    for (final commission in ['0', '50']) {
      final result = valueOf(
        evaluatePrice(d('30.00'), cost.unitCost, terms(commission: commission)),
      );
      final behind = subtractDecimals(
        subtractDecimals(d('30'), result.fees),
        result.profit,
      );
      expect(roundDecimal(behind, 6), d('10.202105'));
    }
  });
}
