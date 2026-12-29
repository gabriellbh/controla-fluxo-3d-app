import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';
import 'precision.dart';
import 'pricing.dart';
import 'validation.dart';

const _zero = '0';
const _hundred = '100';

/// `(custo × fator + F) ÷ (1 − percentuais)`, numa só divisão: a taxa por pedido
/// entra como `taxa ÷ unidades` sem ser dividida antes.
Decimal _rawPrice(
  Decimal cost,
  ValidFees fees,
  Decimal factor,
  Decimal percent,
) {
  final (rate: _, :fixedFee, :unitsPerOrder) = fees;
  final costShare = multiplyDecimals(
    multiplyDecimals(cost, factor),
    unitsPerOrder,
  );
  return divide(
    addDecimals(costShare, multiplyDecimals(fixedFee, Decimal(_hundred))),
    multiplyDecimals(
      unitsPerOrder,
      subtractDecimals(Decimal(_hundred), percent),
    ),
  );
}

Decimal _suggestedRawPrice(Decimal unitCost, ValidTerms terms) {
  final (:fees, :mode, :percent) = terms;
  return switch (mode) {
    PriceMode.markup => _rawPrice(
      unitCost,
      fees,
      addDecimals(Decimal(_hundred), percent),
      fees.rate,
    ),
    PriceMode.margin => _rawPrice(
      unitCost,
      fees,
      Decimal(_hundred),
      addDecimals(fees.rate, percent),
    ),
  };
}

/// A mesma conta vale para o preço sugerido e para o digitado. `price` já está
/// em centavos.
PriceEvaluation _evaluate(Decimal price, Decimal unitCost, ValidFees fees) {
  final (:rate, :fixedFee, :unitsPerOrder) = fees;
  final total = divide(
    addDecimals(
      multiplyDecimals(multiplyDecimals(price, rate), unitsPerOrder),
      multiplyDecimals(fixedFee, Decimal(_hundred)),
    ),
    multiplyDecimals(unitsPerOrder, Decimal(_hundred)),
  );
  final profit = subtractDecimals(subtractDecimals(price, unitCost), total);
  final cleanProfit = clean(profit);

  return (
    price: price,
    fees: clean(total),
    profit: cleanProfit,
    netMargin: compareDecimals(price, Decimal(_zero)) == 0
        ? null
        : clean(divide(multiplyDecimals(profit, Decimal(_hundred)), price)),
    isLoss: compareDecimals(cleanProfit, Decimal(_zero)) < 0,
  );
}

/// `unitCost` é o de `calculateBatchCost`, sem arredondamento a centavos.
PricingResult<PriceQuote, PricingField> quotePrice(
  Decimal unitCost,
  SaleTerms terms,
) {
  switch (validateTerms(terms)) {
    case PricingFailed(:final issues):
      return PricingFailed(issues);
    case PricingOk(:final value):
      final fees = value.fees;
      final minimum = ceilDecimal(
        cleanPrice(_rawPrice(unitCost, fees, Decimal(_hundred), fees.rate)),
        2,
      );
      final rounded = roundDecimal(
        cleanPrice(_suggestedRawPrice(unitCost, value)),
        2,
      );
      final suggested = compareDecimals(rounded, minimum) < 0
          ? minimum
          : rounded;

      return PricingOk((
        minimum: minimum,
        suggested: _evaluate(suggested, unitCost, fees),
      ));
  }
}

PricingResult<PriceEvaluation, PricingField> evaluatePrice(
  Decimal? price,
  Decimal unitCost,
  SaleFees fees,
) {
  switch (validatePrice(price, fees)) {
    case PricingFailed(:final issues):
      return PricingFailed(issues);
    case PricingOk(:final value):
      return PricingOk(_evaluate(value.price, unitCost, value.fees));
  }
}
