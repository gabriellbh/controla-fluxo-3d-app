/// Os valores lidos do formulário do rolo, a validação e os custos ao vivo.
library;

import '../../../../core/decimal.dart';
import '../../../../core/decimal_math.dart';
import '../../../../shared/fields/field_rules.dart';
import '../../domain/roll.dart';

typedef RollValues = ({
  String? typeId,
  ParseResult weight,
  ParseResult price,
  ParseResult shipping,
  String brand,
  String color,
  String? date,
  String notes,
});

const _empty = ParsedDecimal(null);
final _max = Decimal('999999.99');
final _zero = Decimal('0');

const RollValues emptyRoll = (
  typeId: null,
  weight: _empty,
  price: _empty,
  shipping: _empty,
  brand: '',
  color: '',
  date: null,
  notes: '',
);

RollValues rollValuesOf(Roll roll) => (
  typeId: roll.material.id,
  weight: ParsedDecimal(roll.cost.netWeight),
  price: ParsedDecimal(roll.cost.purchasePrice),
  shipping: ParsedDecimal(roll.cost.shippingCost),
  brand: roll.brand ?? '',
  color: roll.color ?? '',
  date: roll.purchaseDate,
  notes: roll.notes ?? '',
);

/// [today] é o dia em São Paulo, como `2026-12-28`.
Map<String, String> validateRoll(RollValues v, {required String today}) => {
  if (v.typeId == null) 'type': 'Escolha o tipo de material.',
  'weight': ?decimalError(
    v.weight,
    decimals: 2,
    required: true,
    positive: true,
    max: _max,
  ),
  'price': ?decimalError(v.price, decimals: 2, required: true, max: _max),
  'shipping': ?decimalError(v.shipping, decimals: 2, max: _max),
  'brand': ?textError(v.brand, maxLength: 100),
  'color': ?textError(v.color, maxLength: 100),
  'date': ?dateError(
    v.date,
    min: '2000-01-01',
    max: today,
    futureMessage: 'A data de compra não pode ser futura.',
  ),
  'notes': ?textError(v.notes, maxLength: 2000),
};

String? _text(String value) => value.isEmpty ? null : value;

/// Só depois de validado.
RollInput rollInputOf(RollValues v) => (
  materialTypeId: v.typeId!,
  brand: _text(v.brand),
  color: _text(v.color),
  netWeight: (v.weight as ParsedDecimal).value!,
  purchasePrice: (v.price as ParsedDecimal).value!,
  shippingCost: (v.shipping as ParsedDecimal).value ?? _zero,
  purchaseDate: v.date,
  notes: _text(v.notes),
);

/// O que dá para calcular com o digitado; nulo sem peso ou preço válidos.
RollCost? liveCost(RollValues v) {
  final (weight, price, shipping) = (v.weight, v.price, v.shipping);
  if (weight is! ParsedDecimal ||
      price is! ParsedDecimal ||
      shipping is! ParsedDecimal ||
      weight.value == null ||
      price.value == null ||
      compareDecimals(weight.value!, _zero) <= 0) {
    return null;
  }
  return (
    netWeight: weight.value!,
    purchasePrice: price.value!,
    shippingCost: shipping.value ?? _zero,
  );
}
