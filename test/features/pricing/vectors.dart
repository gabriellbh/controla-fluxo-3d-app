/// Lê os vetores gerados pelo motor web e compara texto com texto. O motor não
/// lê JSON: a tradução fica toda aqui.
library;

import 'dart:convert';

import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/decimal_math.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/allocate.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/batch_cost.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/precision.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/price.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/rules_version.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/sale.dart';

typedef Json = Map<String, dynamic>;

const _maxFailures = 10;

/// As divergências de um arquivo, no máximo 10. Vazio é paridade.
List<String> checkVectors(String content) {
  final lines = const LineSplitter().convert(content);
  final header = jsonDecode(lines.first) as Json;
  if (header['rulesVersion'] != pricingRulesVersion) {
    return [
      'versão das regras: vetores ${header['rulesVersion']}, '
          'aplicativo $pricingRulesVersion',
    ];
  }
  if (header['cases'] != lines.length - 1) {
    return ['arquivo cortado: ${lines.length - 1} de ${header['cases']} casos'];
  }

  final failures = <String>[];
  for (var i = 1; i < lines.length; i++) {
    final vector = jsonDecode(lines[i]) as Json;
    final fn = vector['fn'] as String;
    final expected = jsonEncode(vector['out']);
    String actual;
    try {
      actual = jsonEncode(_run(fn, vector['args'] as List<dynamic>));
    } catch (error) {
      actual = 'exceção: $error';
    }
    if (actual != expected) {
      failures.add(
        '$fn, linha ${i + 1}\n  esperado: $expected\n  obtido:   $actual',
      );
      if (failures.length == _maxFailures) break;
    }
  }
  return failures;
}

Decimal _d(Object? value) => Decimal(value! as String);

Decimal? _optional(Object? value) => value == null ? null : _d(value);

Object? _run(String fn, List<dynamic> args) {
  Decimal first() => _d(args[0]);
  Decimal second() => _d(args[1]);

  switch (fn) {
    case 'compareDecimals':
      return compareDecimals(first(), second());
    case 'addDecimals':
      return addDecimals(first(), second()).value;
    case 'subtractDecimals':
      return subtractDecimals(first(), second()).value;
    case 'multiplyDecimals':
      return multiplyDecimals(first(), second()).value;
    case 'roundDecimal':
      return roundDecimal(first(), args[1] as int).value;
    case 'ceilDecimal':
      return ceilDecimal(first(), args[1] as int).value;
    case 'divideDecimals':
      return divideDecimals(first(), second(), scale: args[2] as int).value;
    case 'divideWithRemainder':
      final (quotient, remainder) = divideWithRemainder(first(), second());
      return [quotient.value, remainder.value];
    case 'divide':
      return divide(first(), second()).value;
    case 'clean':
      return clean(first()).value;
    case 'cleanPrice':
      return cleanPrice(first()).value;
    case 'calculateBatchCost':
      return _result(
        calculateBatchCost(_batch(args[0] as Json)),
        _batchCost,
        _pricingField,
      );
    case 'quotePrice':
      return _result(
        quotePrice(first(), _terms(args[1] as Json)),
        (quote) => {
          'minimum': quote.minimum.value,
          'suggested': _evaluation(quote.suggested),
        },
        _pricingField,
      );
    case 'evaluatePrice':
      return _result(
        evaluatePrice(_optional(args[0]), second(), _terms(args[2] as Json)),
        _evaluation,
        _pricingField,
      );
    case 'evaluateSale':
      return _result(
        evaluateSale(_sale(args[0] as Json)),
        (sale) => {
          'units': sale.units,
          'totals': _amounts(sale.totals),
          'items': sale.items.map(_amounts).toList(),
          'margin': sale.margin?.value,
          'isLoss': sale.isLoss,
        },
        _saleField,
      );
    case 'allocate':
      return [
        for (final share in allocate(
          first(),
          (args[1] as List<dynamic>).map(_d).toList(),
          (args[2] as List<dynamic>).cast<int>(),
        ))
          share.value,
      ];
    case 'materialRowCost':
      return materialRowCost(first(), second()).value;
    case 'perPiece':
      return perPiece(first(), args[1] as int).value;
    case 'perBatch':
      return perBatch(first(), args[1] as int).value;
    case 'componentShare':
      return componentShare(first(), second())?.value;
    case 'effectiveMargin':
      return effectiveMargin(first(), second())?.value;
    case 'discountShare':
      return discountShare(first(), second())?.value;
  }
  throw StateError('Função desconhecida: $fn');
}

BatchInput _batch(Json json) => BatchInput(
  pieces: json['pieces'] as int?,
  printMinutes: json['printMinutes'] as int?,
  materials: [
    for (final row in (json['materials'] as List<dynamic>).cast<Json>())
      (
        weight: _optional(row['weight']),
        costPerKg: _optional(row['costPerKg']),
      ),
  ],
  averagePower: _optional(json['averagePower']),
  energyTariff: _optional(json['energyTariff']),
  printerPrice: _optional(json['printerPrice']),
  printerLifespanHours: _optional(json['printerLifespanHours']),
  maintenanceCostPerHour: _optional(json['maintenanceCostPerHour']),
  preparationMinutes: json['preparationMinutes'] as int?,
  finishingMinutes: json['finishingMinutes'] as int?,
  assemblyMinutes: json['assemblyMinutes'] as int?,
  laborCostPerHour: _optional(json['laborCostPerHour']),
  failureRate: _optional(json['failureRate']),
  packagingPerPiece: _optional(json['packagingPerPiece']),
  extraCosts: _optional(json['extraCosts']),
);

FixedFeeBasis? _basis(Object? value) => switch (value) {
  'per_unit' => FixedFeeBasis.perUnit,
  'per_order' => FixedFeeBasis.perOrder,
  _ => null,
};

SaleTerms _terms(Json json) => SaleTerms(
  commission: _optional(json['commission']),
  tax: _optional(json['tax']),
  fixedFee: _optional(json['fixedFee']),
  fixedFeeBasis: _basis(json['fixedFeeBasis']),
  unitsPerOrder: json['unitsPerOrder'] as int?,
  priceMode: switch (json['priceMode']) {
    'markup' => PriceMode.markup,
    'margin' => PriceMode.margin,
    _ => null,
  },
  markup: _optional(json['markup']),
  margin: _optional(json['margin']),
);

SaleInput _sale(Json json) {
  final discount = json['discount'] as Json;
  return SaleInput(
    items: [
      for (final item in (json['items'] as List<dynamic>).cast<Json>())
        (
          quantity: item['quantity'] as int?,
          unitPrice: _optional(item['unitPrice']),
          unitCost: _d(item['unitCost']),
        ),
    ],
    discount: (
      mode: DiscountMode.values.byName(discount['mode'] as String),
      value: _optional(discount['value']),
    ),
    commission: _optional(json['commission']),
    tax: _optional(json['tax']),
    fixedFee: _optional(json['fixedFee']),
    fixedFeeBasis: _basis(json['fixedFeeBasis']),
    extraPackaging: _optional(json['extraPackaging']),
    shipping: _optional(json['shipping']),
  );
}

Json _result<T, F>(
  PricingResult<T, F> result,
  Object Function(T value) value,
  String Function(F field) field,
) => switch (result) {
  PricingOk(value: final ok) => {'ok': true, 'value': value(ok)},
  PricingFailed(:final issues) => {
    'ok': false,
    'issues': [
      for (final issue in issues)
        {'field': field(issue.field), 'reason': _reason(issue.reason)},
    ],
  },
};

String _reason(IssueReason reason) => switch (reason) {
  IssueReason.missing => 'missing',
  IssueReason.negative => 'negative',
  IssueReason.notPositive => 'not_positive',
  IssueReason.limitReached => 'limit_reached',
  IssueReason.aboveGross => 'above_gross',
};

String _pricingField(PricingField field) => switch (field) {
  BatchField() => field.name,
  TermsField() => field.name,
  MaterialWeight(:final index) => 'materials.$index.weight',
  MaterialCostPerKg(:final index) => 'materials.$index.costPerKg',
};

String _saleField(SaleField field) => switch (field) {
  SaleHeaderField() => field.name,
  ItemQuantity(:final index) => 'items.$index.quantity',
  ItemUnitPrice(:final index) => 'items.$index.unitPrice',
};

Json _batchCost(BatchCost cost) => {
  'components': {
    for (final MapEntry(:key, :value) in cost.components.entries)
      key.name: {'amount': value.amount.value, 'share': value.share?.value},
  },
  'total': cost.total.value,
  'unitCost': cost.unitCost.value,
  'energyKwh': cost.energyKwh.value,
  'costPerGram': cost.costPerGram.value,
  'costPerHour': cost.costPerHour.value,
};

Json _evaluation(PriceEvaluation evaluation) => {
  'price': evaluation.price.value,
  'fees': evaluation.fees.value,
  'profit': evaluation.profit.value,
  'netMargin': evaluation.netMargin?.value,
  'isLoss': evaluation.isLoss,
};

Json _amounts(SaleAmounts amounts) => {
  'gross': amounts.gross.value,
  'discount': amounts.discount.value,
  'net': amounts.net.value,
  'commission': amounts.commission.value,
  'tax': amounts.tax.value,
  'fixedFee': amounts.fixedFee.value,
  'productCost': amounts.productCost.value,
  'extraPackaging': amounts.extraPackaging.value,
  'shipping': amounts.shipping.value,
  'profit': amounts.profit.value,
};
