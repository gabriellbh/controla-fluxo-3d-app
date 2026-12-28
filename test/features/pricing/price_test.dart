import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/decimal_math.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/batch_cost.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/price.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pricing_fixtures.dart';

/// Custo unitário do exemplo da spec 007 do web §7.
final unitCost = d('10.20210526315789473684');

/// Taxas do exemplo. Passar `null` apaga o campo.
SaleTerms terms({
  Object? commission = '14',
  Object? tax = '6',
  Object? fixedFee = '4',
  FixedFeeBasis? basis = FixedFeeBasis.perUnit,
  int? unitsPerOrder,
  PriceMode? mode = PriceMode.margin,
  Object? markup,
  Object? margin = '30',
}) => SaleTerms(
  commission: dn(commission),
  tax: dn(tax),
  fixedFee: dn(fixedFee),
  fixedFeeBasis: basis,
  unitsPerOrder: unitsPerOrder,
  priceMode: mode,
  markup: dn(markup),
  margin: dn(margin),
);

SaleTerms noFees({
  PriceMode mode = PriceMode.margin,
  String? markup,
  String margin = '0',
}) => terms(
  commission: '0',
  tax: '0',
  fixedFee: '0',
  basis: null,
  mode: mode,
  markup: markup,
  margin: margin,
);

PriceQuote quote(SaleTerms sale, [Decimal? cost]) =>
    valueOf(quotePrice(cost ?? unitCost, sale));

PriceEvaluation evaluate(String price, SaleFees fees, [String? cost]) =>
    valueOf(evaluatePrice(d(price), cost == null ? unitCost : d(cost), fees));

List<PricingIssue<PricingField>> issues(SaleTerms sale) =>
    issuesOf(quotePrice(unitCost, sale));

PricingIssue<PricingField> issue(TermsField field, IssueReason reason) =>
    (field: field, reason: reason);

/// Lote de 20 min cujo custo é uma soma de dízimas.
Decimal unitCostOf({
  int pieces = 1,
  String averagePower = '1000',
  String energyTariff = '1',
  String printerPrice = '0',
  String maintenance = '2',
  String extras = '0',
}) => valueOf(
  calculateBatchCost(
    batch(
      pieces: pieces,
      printMinutes: 20,
      materials: [material('1', '0')],
      averagePower: averagePower,
      energyTariff: energyTariff,
      printerPrice: printerPrice,
      printerLifespanHours: '1',
      maintenanceCostPerHour: maintenance,
      preparationMinutes: 0,
      finishingMinutes: 0,
      assemblyMinutes: 0,
      laborCostPerHour: null,
      failureRate: '0',
      packagingPerPiece: '0',
      extraCosts: extras,
    ),
  ),
).unitCost;

void main() {
  test('CA-M007-02: mínimo de 17,76 e sugerido de 28,40', () {
    final result = quote(terms());
    expect(result.minimum, d('17.76'));
    expect(result.suggested.price, d('28.4'));
  });

  test('RF-M007-01: markup já embute as taxas', () {
    final result = quote(terms(mode: PriceMode.markup, markup: '100'));
    expect(result.suggested.price, d('30.51'));
  });

  test('RF-M007-01: markup acima de 100% é aceito', () {
    final sale = noFees(mode: PriceMode.markup, markup: '250');
    expect(quote(sale, d('10')).suggested.price, d('35'));
  });

  for (final (units, minimum) in [
    (null, '17.76'),
    (1, '17.76'),
    (2, '15.26'),
  ]) {
    test('RF-M007-01: taxa por pedido com unidades $units', () {
      final sale = terms(basis: FixedFeeBasis.perOrder, unitsPerOrder: units);
      expect(quote(sale).minimum, d(minimum));
    });
  }

  test('RF-M007-01: unidades ignoradas na taxa por unidade', () {
    expect(quote(terms(unitsPerOrder: 0)).minimum, d('17.76'));
  });

  test('RN-M007-02: o sugerido nunca fica abaixo do mínimo', () {
    final result = quote(terms(margin: '0'));
    expect(result.suggested.price, result.minimum);
    expect(result.suggested.isLoss, isFalse);
  });

  test('RF-M007-01: margem e markup zero dão o mínimo', () {
    for (final sale in [
      terms(margin: '0'),
      terms(mode: PriceMode.markup, markup: '0'),
      noFees(),
      noFees(mode: PriceMode.markup, markup: '0'),
    ]) {
      final result = quote(sale);
      expect(result.suggested.price, result.minimum);
    }
  });

  test('RF-M007-01: markup de 100% lucra o custo unitário', () {
    for (final sale in [
      terms(mode: PriceMode.markup, markup: '100'),
      noFees(mode: PriceMode.markup, markup: '100'),
    ]) {
      final difference = subtractDecimals(
        quote(sale).suggested.profit,
        unitCost,
      );
      expect(compareDecimals(difference, d('0.01')), lessThanOrEqualTo(0));
      expect(compareDecimals(difference, d('-0.01')), greaterThanOrEqualTo(0));
    }
  });

  test('RN-M007-01: energia de 1/3 e manutenção de 2/3 dão 1,00', () {
    expect(quote(noFees(), unitCostOf()).minimum, d('1'));
  });

  test('RN-M007-01: três parcelas de 2/3 dão mínimo de 2,00', () {
    final cost = unitCostOf(averagePower: '2000', printerPrice: '2');
    expect(quote(noFees(), cost).minimum, d('2'));
  });

  test('RN-M007-01: dízima com taxa por pedido não cria um centavo', () {
    final cost = unitCostOf(
      pieces: 3,
      energyTariff: '0',
      maintenance: '0',
      extras: '2',
    );
    final result = quote(
      terms(
        commission: '50',
        tax: '0',
        fixedFee: '1',
        basis: FixedFeeBasis.perOrder,
        unitsPerOrder: 3,
        margin: '0',
      ),
      cost,
    );
    expect(result.minimum, d('2'));
    expect(result.suggested.price, d('2'));
    expect(result.suggested.profit, d('0'));
    expect(result.suggested.isLoss, isFalse);
  });

  test('RF-M007-01: custo e taxas zero não têm margem líquida', () {
    final result = quote(noFees(), d('0'));
    expect(result.minimum, d('0'));
    expect(result.suggested, (
      price: d('0'),
      fees: d('0'),
      profit: d('0'),
      netMargin: null,
      isLoss: false,
    ));
  });

  test('RF-M007-01: taxas, lucro e margem líquida', () {
    expect(evaluate('20', terms(), '10'), (
      price: d('20'),
      fees: d('8'),
      profit: d('2'),
      netMargin: d('10'),
      isLoss: false,
    ));
  });

  test('RF-M007-01: 17,76 não dá prejuízo e 17,75 dá', () {
    expect(evaluate('17.76', terms()).isLoss, isFalse);
    expect(evaluate('17.75', terms()).isLoss, isTrue);
  });

  test('RN-M007-02: o preço é arredondado antes da conta', () {
    final result = evaluate('19.995', terms(), '10');
    expect(result.price, d('20'));
    expect(result.profit, d('2'));
  });

  test('RF-M007-01: há prejuízo mesmo exibido como zero', () {
    final result = evaluate('10', noFees(), '10.000001');
    expect(result.profit, d('-0.000001'));
    expect(result.isLoss, isTrue);
  });

  test('RF-M007-01: preço zero não tem margem líquida', () {
    final result = evaluate('0', terms());
    expect(result.fees, d('4'));
    expect(result.netMargin, isNull);
    expect(result.isLoss, isTrue);
  });

  test('RF-M007-02: preço vazio ou negativo é recusado', () {
    expect(issuesOf(evaluatePrice(null, unitCost, terms())), [
      issue(TermsField.price, IssueReason.missing),
    ]);
    expect(issuesOf(evaluatePrice(d('-1'), unitCost, terms())), [
      issue(TermsField.price, IssueReason.negative),
    ]);
  });

  test('RF-M007-02: erros do preço e das taxas juntos', () {
    expect(issuesOf(evaluatePrice(null, unitCost, terms(tax: null))), [
      issue(TermsField.price, IssueReason.missing),
      issue(TermsField.tax, IssueReason.missing),
    ]);
  });

  for (final (field, sale) in [
    (TermsField.commission, terms(commission: null)),
    (TermsField.tax, terms(tax: null)),
    (TermsField.fixedFee, terms(fixedFee: null)),
    (TermsField.margin, terms(margin: null)),
    (TermsField.priceMode, terms(mode: null)),
  ]) {
    test('RF-M007-02: ${field.name} vazio é "não informado"', () {
      expect(issues(sale), [issue(field, IssueReason.missing)]);
    });
  }

  for (final (field, sale) in [
    (TermsField.commission, terms(commission: '-1')),
    (TermsField.tax, terms(tax: '-1')),
    (TermsField.fixedFee, terms(fixedFee: '-1')),
    (TermsField.margin, terms(margin: '-1')),
  ]) {
    test('RF-M007-02: ${field.name} negativo é recusado', () {
      expect(issues(sale), [issue(field, IssueReason.negative)]);
    });
  }

  for (final (units, reason) in [
    (0, IssueReason.notPositive),
    (-1, IssueReason.negative),
  ]) {
    test('RF-M007-02: unidades por pedido $units são recusadas', () {
      final sale = terms(basis: FixedFeeBasis.perOrder, unitsPerOrder: units);
      expect(issues(sale), [issue(TermsField.unitsPerOrder, reason)]);
    });
  }

  test('RF-M007-02: taxa fixa sem forma é recusada, a zero não', () {
    expect(issues(terms(basis: null)), [
      issue(TermsField.fixedFeeBasis, IssueReason.missing),
    ]);
    expect(issues(terms(fixedFee: '0', basis: null)), isEmpty);
  });

  test('RF-M007-02: o percentual do outro modo é ignorado', () {
    expect(issues(terms(markup: '-1')), isEmpty);
    expect(
      issues(terms(mode: PriceMode.markup, markup: '0', margin: '500')),
      isEmpty,
    );
  });

  test('RF-M007-02: soma de 99,99 é aceita', () {
    for (final sale in [
      terms(commission: '90', tax: '9.99', margin: '0'),
      terms(commission: '50', tax: '9.99', margin: '40'),
      terms(commission: '90', tax: '9.99', mode: PriceMode.markup, markup: '0'),
    ]) {
      expect(issues(sale), isEmpty);
    }
  });

  for (final mode in PriceMode.values) {
    test('RF-M007-02: comissão + imposto de 100 no modo ${mode.name}', () {
      final sale = terms(commission: '94', mode: mode, markup: '0');
      expect(issues(sale), [issue(TermsField.tax, IssueReason.limitReached)]);
    });
  }

  test('RF-M007-02: comissão + imposto + margem de 100 é recusada', () {
    expect(issues(terms(margin: '80')), [
      issue(TermsField.margin, IssueReason.limitReached),
    ]);
  });

  test('RF-M007-02: todos os erros de uma vez, na ordem do web', () {
    expect(issues(terms(commission: null, basis: null, margin: '-1')), [
      issue(TermsField.commission, IssueReason.missing),
      issue(TermsField.fixedFeeBasis, IssueReason.missing),
      issue(TermsField.margin, IssueReason.negative),
    ]);
  });
}
