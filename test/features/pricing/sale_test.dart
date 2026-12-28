import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/sale.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pricing_fixtures.dart';

SaleItemInput item({
  Object? quantity = 3,
  Object? unitPrice = '28.40',
  String unitCost = '10.202105',
}) => (
  quantity: quantity as int?,
  unitPrice: dn(unitPrice),
  unitCost: d(unitCost),
);

/// Exemplo de referência da spec 011 do web §9. Passar `null` apaga o campo.
SaleInput sale({
  List<SaleItemInput>? items,
  DiscountMode mode = DiscountMode.amount,
  Object? discount = '5.20',
  Object? commission = '14.00',
  Object? tax = '6.00',
  Object? fixedFee = '4.00',
  FixedFeeBasis? basis = FixedFeeBasis.perOrder,
  Object? extraPackaging = '2.00',
  Object? shipping = '10.00',
}) => SaleInput(
  items:
      items ??
      [item(), item(quantity: 1, unitPrice: '20.00', unitCost: '7.50')],
  discount: (mode: mode, value: dn(discount)),
  commission: dn(commission),
  tax: dn(tax),
  fixedFee: dn(fixedFee),
  fixedFeeBasis: basis,
  extraPackaging: dn(extraPackaging),
  shipping: dn(shipping),
);

/// Na ordem das colunas do web.
List<Decimal> row(SaleAmounts amounts) => [
  amounts.gross,
  amounts.discount,
  amounts.net,
  amounts.commission,
  amounts.tax,
  amounts.fixedFee,
  amounts.productCost,
  amounts.extraPackaging,
  amounts.shipping,
  amounts.profit,
];

List<Decimal> numbers(String text) => text.split(' ').map(d).toList();

SaleEvaluation evaluate(SaleInput input) => valueOf(evaluateSale(input));

List<PricingIssue<SaleField>> issues(SaleInput input) =>
    issuesOf(evaluateSale(input));

PricingIssue<SaleField> issue(SaleField field, IssueReason reason) =>
    (field: field, reason: reason);

void main() {
  test('CA-M007-03: totais do exemplo da 011', () {
    final result = evaluate(sale());
    expect(
      row(result.totals),
      numbers('105.2 5.2 100 14 6 4 38.11 2 10 25.89'),
    );
    expect(result.units, 4);
    expect(result.margin, d('25.89'));
    expect(result.isLoss, isFalse);
  });

  test('CA-M007-03: rateio por item, com lucros de 21,22 e 4,67', () {
    expect(evaluate(sale()).items.map(row), [
      numbers('85.2 4.21 80.99 11.34 4.86 3.24 30.61 1.62 8.1 21.22'),
      numbers('20 0.99 19.01 2.66 1.14 0.76 7.5 0.38 1.9 4.67'),
    ]);
  });

  test('RF-M007-01: taxa por unidade soma 16,00', () {
    final result = evaluate(sale(basis: FixedFeeBasis.perUnit));
    expect(result.totals.fixedFee, d('16'));
    expect(result.totals.profit, d('13.89'));
    expect(result.items.map((row) => row.fixedFee), numbers('12 4'));
  });

  test('RN-M007-02: desconto percentual arredonda meio para cima', () {
    final result = evaluate(
      sale(mode: DiscountMode.percent, discount: '12.50'),
    );
    expect(result.totals.discount, d('13.15'));
    final small = evaluate(
      sale(
        items: [item(quantity: 1, unitPrice: '0.10', unitCost: '0')],
        mode: DiscountMode.percent,
        discount: '5',
      ),
    );
    expect(small.totals.discount, d('0.01'));
  });

  test('RF-M007-01: desconto, embalagem e frete vazios valem zero', () {
    final totals = evaluate(
      sale(discount: null, extraPackaging: null, shipping: null),
    ).totals;
    expect(totals.discount, d('0'));
    expect(totals.extraPackaging, d('0'));
    expect(totals.shipping, d('0'));
  });

  for (final (mode, value) in [
    (DiscountMode.amount, '105.20'),
    (DiscountMode.percent, '100'),
  ]) {
    test('RF-M007-01: desconto de 100% (${mode.name}) zera o recebido', () {
      final result = evaluate(sale(mode: mode, discount: value));
      expect(result.totals.net, d('0'));
      expect(result.margin, isNull);
      // Sem recebido, o rateio segue a quantidade.
      expect(result.items.map((row) => row.shipping), numbers('7.5 2.5'));
      expect(result.isLoss, isTrue);
    });
  }

  test('RF-M007-02: recusa desconto acima do bruto', () {
    expect(issues(sale(discount: '105.21')), [
      issue(SaleHeaderField.discount, IssueReason.aboveGross),
    ]);
  });

  test('RF-M007-02: percentual acima de 100 e valor negativo', () {
    expect(issues(sale(mode: DiscountMode.percent, discount: '100.01')), [
      issue(SaleHeaderField.discount, IssueReason.limitReached),
    ]);
    expect(issues(sale(discount: '-1')), [
      issue(SaleHeaderField.discount, IssueReason.negative),
    ]);
  });

  test('RF-M007-01: preço zero é aceito', () {
    final result = evaluate(
      sale(
        items: [item(quantity: 2, unitPrice: '0', unitCost: '1')],
        mode: DiscountMode.percent,
        discount: '10',
      ),
    );
    expect(result.totals.gross, d('0'));
    expect(result.margin, isNull);
  });

  test('RF-M007-01: marca o prejuízo', () {
    final result = evaluate(sale(shipping: '39.09'));
    expect(result.totals.profit, d('-3.2'));
    expect(result.isLoss, isTrue);
    expect(result.margin, d('-3.2'));
  });

  test('RF-M007-01: margem efetiva e desconto equivalente', () {
    expect(effectiveMargin(d('1'), d('0')), isNull);
    expect(effectiveMargin(d('1'), d('3')), d('33.33333333333333333333'));
    expect(discountShare(d('5.20'), d('105.20'))!.value, startsWith('4.9429'));
    expect(discountShare(d('0'), d('0')), isNull);
  });

  const items = SaleHeaderField.items;
  for (final (name, input, field, reason) in [
    ('sem itens', sale(items: []), items, IssueReason.missing),
    (
      '101 itens',
      sale(items: List.filled(101, item())),
      items,
      IssueReason.limitReached,
    ),
    (
      'quantidade vazia',
      sale(items: [item(quantity: null)]),
      const ItemQuantity(0),
      IssueReason.missing,
    ),
    (
      'quantidade zero',
      sale(items: [item(quantity: 0)]),
      const ItemQuantity(0),
      IssueReason.notPositive,
    ),
    (
      'quantidade acima do máximo',
      sale(items: [item(quantity: 1000000)]),
      const ItemQuantity(0),
      IssueReason.limitReached,
    ),
    (
      'preço vazio',
      sale(items: [item(unitPrice: null)]),
      const ItemUnitPrice(0),
      IssueReason.missing,
    ),
    (
      'preço negativo',
      sale(items: [item(unitPrice: '-1')]),
      const ItemUnitPrice(0),
      IssueReason.negative,
    ),
    (
      'comissão vazia',
      sale(commission: null),
      SaleHeaderField.commission,
      IssueReason.missing,
    ),
    (
      'imposto negativo',
      sale(tax: '-1'),
      SaleHeaderField.tax,
      IssueReason.negative,
    ),
    (
      'comissão + imposto de 100',
      sale(commission: '94'),
      SaleHeaderField.tax,
      IssueReason.limitReached,
    ),
    (
      'taxa vazia',
      sale(fixedFee: null),
      SaleHeaderField.fixedFee,
      IssueReason.missing,
    ),
    (
      'taxa sem forma',
      sale(basis: null),
      SaleHeaderField.fixedFeeBasis,
      IssueReason.missing,
    ),
    (
      'embalagem negativa',
      sale(extraPackaging: '-1'),
      SaleHeaderField.extraPackaging,
      IssueReason.negative,
    ),
    (
      'frete negativo',
      sale(shipping: '-1'),
      SaleHeaderField.shipping,
      IssueReason.negative,
    ),
  ]) {
    test('RF-M007-02: $name', () {
      expect(issues(input), [issue(field, reason)]);
    });
  }

  test('RF-M007-02: itens além de 100 não geram erros próprios', () {
    final input = sale(
      items: [...List.filled(100, item()), item(quantity: null)],
    );
    expect(issues(input), [issue(items, IssueReason.limitReached)]);
  });

  test('RF-M007-02: taxa fixa zero dispensa a forma', () {
    expect(issues(sale(fixedFee: '0', basis: null)), isEmpty);
  });

  test('RF-M007-02: devolve todos os erros de uma vez', () {
    final input = sale(commission: null, tax: null, fixedFee: null);
    expect(issues(input), hasLength(3));
  });
}
