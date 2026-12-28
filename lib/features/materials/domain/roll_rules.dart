/// Porte de `rollRules.ts` do web (RN-M005-01 e 02).
library;

import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';
import 'roll.dart';

/// Preço mais frete.
Decimal rollTotalCost(RollCost roll) =>
    addDecimals(roll.purchasePrice, roll.shippingCost);

/// Custo de [grams] gramas. A divisão é a **última** conta: o peso inteiro
/// custa o total exato.
Decimal rollCostFor(RollCost roll, Decimal grams, {int scale = 10}) =>
    divideDecimals(
      multiplyDecimals(rollTotalCost(roll), grams),
      roll.netWeight,
      scale: scale,
    );

Decimal rollCostPerGram(RollCost roll) => rollCostFor(roll, Decimal('1'));

/// Inclui o frete.
Decimal rollCostPerKg(RollCost roll, {int scale = 10}) =>
    rollCostFor(roll, Decimal('1000'), scale: scale);

/// O valor gravado ao copiar o custo de um rolo, com 6 casas.
Decimal defaultCostFrom(RollCost roll) => rollCostPerKg(roll, scale: 6);

String _join(List<String?> parts, String separator) =>
    parts.nonNulls.where((part) => part.isNotEmpty).join(separator);

/// Título nas listas e no detalhe: tipo e cor, como digitada.
String rollTitle({required String materialName, String? color}) =>
    _join([materialName, color], ' ');

/// Nas confirmações: tipo, marca e cor, sem as partes vazias.
String rollLabel({
  required String materialName,
  String? brand,
  String? color,
}) => _join([materialName, brand, color], ' · ');
