/// Lucro, margem e preço mínimo pelo motor, com as taxas do produto. Nenhuma
/// fórmula é refeita aqui.
library;

import '../../../core/decimal.dart';
import '../../pricing/domain/price.dart';
import '../../pricing/domain/pricing.dart';
import 'product.dart';

/// Taxa por pedido sem unidades informadas considera 1.
PricingResult<PriceEvaluation, PricingField> estimate(
  Decimal? price,
  Decimal unitCost,
  ProductFees fees,
) => evaluatePrice(
  price,
  unitCost,
  SaleFees(
    commission: fees.commission,
    tax: fees.tax,
    fixedFee: fees.fixedFee,
    fixedFeeBasis: fees.fixedFeeBasis,
    unitsPerOrder: fees.unitsPerOrder ?? 1,
  ),
);

/// Com o custo e as taxas atuais do produto, não o da composição (RN-M010-01).
/// A margem não entra no mínimo. Nulo se as taxas não permitem preço.
Decimal? minimumPrice(Decimal unitCost, ProductFees fees) {
  final quote = quotePrice(
    unitCost,
    SaleTerms(
      commission: fees.commission,
      tax: fees.tax,
      fixedFee: fees.fixedFee,
      fixedFeeBasis: fees.fixedFeeBasis,
      unitsPerOrder: fees.unitsPerOrder ?? 1,
      priceMode: PriceMode.margin,
      margin: Decimal('0'),
      markup: null,
    ),
  );
  return switch (quote) {
    PricingOk(:final value) => value.minimum,
    PricingFailed() => null,
  };
}
