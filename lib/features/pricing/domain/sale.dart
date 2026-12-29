import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';
import '../../channels/domain/channel.dart';
import 'allocate.dart';
import 'precision.dart';
import 'pricing.dart';
import 'validation.dart';

const maxSaleItems = 100;
const maxItemQuantity = 999999;

const _zero = '0';
const _hundred = '100';

Decimal _cents(Decimal value) => roundDecimal(value, 2);

Decimal _sum(Iterable<Decimal> values) =>
    values.fold(Decimal(_zero), addDecimals);

Decimal _percentOf(Decimal base, Decimal percent) =>
    _cents(multiplyDecimals(multiplyDecimals(base, percent), Decimal('0.01')));

/// Margem efetiva em 0–100; sem recebido não se aplica.
Decimal? effectiveMargin(Decimal profit, Decimal net) {
  if (compareDecimals(net, Decimal(_zero)) == 0) return null;
  return clean(divide(multiplyDecimals(profit, Decimal(_hundred)), net));
}

/// O desconto como percentual do bruto, para mostrar o equivalente.
Decimal? discountShare(Decimal discount, Decimal gross) =>
    effectiveMargin(discount, gross);

typedef _ValidSale = ({
  List<({int units, Decimal quantity, Decimal unitPrice, Decimal unitCost})>
  items,
  Decimal discount,
  Decimal commission,
  Decimal tax,
  Decimal fixedFee,
  Decimal extraPackaging,
  Decimal shipping,
});

PricingResult<_ValidSale, SaleField> _validate(SaleInput input) {
  final reader = Reader<SaleField>();
  Decimal? optional(SaleField field, Decimal? value) =>
      value == null ? Decimal(_zero) : reader.decimal(field, value);

  if (input.items.isEmpty) {
    reader.reject(SaleHeaderField.items, IssueReason.missing);
  }
  if (input.items.length > maxSaleItems) {
    reader.reject(SaleHeaderField.items, IssueReason.limitReached);
  }
  final items = [
    for (final (index, item) in input.items.take(maxSaleItems).indexed)
      () {
        final field = ItemQuantity(index);
        final quantity = reader.integer(field, item.quantity, positive: true);
        if (quantity != null && item.quantity! > maxItemQuantity) {
          reader.reject(field, IssueReason.limitReached);
        }
        return (
          units: item.quantity,
          quantity: quantity,
          unitPrice: reader.decimal(ItemUnitPrice(index), item.unitPrice),
          unitCost: item.unitCost,
        );
      }(),
  ];

  final discount = optional(SaleHeaderField.discount, input.discount.value);
  if (input.discount.mode == DiscountMode.percent &&
      discount != null &&
      compareDecimals(discount, Decimal(_hundred)) > 0) {
    reader.reject(SaleHeaderField.discount, IssueReason.limitReached);
  }

  final commission = reader.decimal(
    SaleHeaderField.commission,
    input.commission,
  );
  final tax = reader.decimal(SaleHeaderField.tax, input.tax);
  if (commission != null &&
      tax != null &&
      compareDecimals(addDecimals(commission, tax), Decimal(_hundred)) >= 0) {
    reader.reject(SaleHeaderField.tax, IssueReason.limitReached);
  }
  final fixedFee = reader.decimal(SaleHeaderField.fixedFee, input.fixedFee);
  if (fixedFee != null &&
      compareDecimals(fixedFee, Decimal(_zero)) > 0 &&
      input.fixedFeeBasis == null) {
    reader.reject(SaleHeaderField.fixedFeeBasis, IssueReason.missing);
  }
  final extraPackaging = optional(
    SaleHeaderField.extraPackaging,
    input.extraPackaging,
  );
  final shipping = optional(SaleHeaderField.shipping, input.shipping);

  if (reader.issues.isNotEmpty) return PricingFailed(reader.issues);

  // Sem erro registrado, todas as leituras devolveram valor.
  return PricingOk((
    items: [
      for (final item in items)
        (
          units: item.units!,
          quantity: item.quantity!,
          unitPrice: item.unitPrice!,
          unitCost: item.unitCost,
        ),
    ],
    discount: discount!,
    commission: commission!,
    tax: tax!,
    fixedFee: fixedFee!,
    extraPackaging: extraPackaging!,
    shipping: shipping!,
  ));
}

/// Totais e rateio por item. Não usa as unidades por pedido do produto.
PricingResult<SaleEvaluation, SaleField> evaluateSale(SaleInput input) {
  switch (_validate(input)) {
    case PricingFailed(:final issues):
      return PricingFailed(issues);
    case PricingOk(value: final sale):
      return _evaluate(input, sale);
  }
}

PricingResult<SaleEvaluation, SaleField> _evaluate(
  SaleInput input,
  _ValidSale sale,
) {
  final items = sale.items;
  final quantities = [for (final item in items) item.units];
  final gross = [
    for (final item in items)
      _cents(multiplyDecimals(item.quantity, item.unitPrice)),
  ];
  final productCost = [
    for (final item in items)
      _cents(multiplyDecimals(item.quantity, item.unitCost)),
  ];
  final grossTotal = _sum(gross);

  final discountTotal = input.discount.mode == DiscountMode.percent
      ? _percentOf(grossTotal, sale.discount)
      : _cents(sale.discount);
  if (compareDecimals(discountTotal, grossTotal) > 0) {
    return const PricingFailed([
      (field: SaleHeaderField.discount, reason: IssueReason.aboveGross),
    ]);
  }

  final discount = allocate(discountTotal, gross, quantities);
  final net = [
    for (final (index, amount) in gross.indexed)
      subtractDecimals(amount, discount[index]),
  ];
  final netTotal = subtractDecimals(grossTotal, discountTotal);
  List<Decimal> byNet(Decimal total) => allocate(total, net, quantities);

  final commission = byNet(_percentOf(netTotal, sale.commission));
  final tax = byNet(_percentOf(netTotal, sale.tax));
  // Sem forma, a taxa é zero: a validação já recusou o contrário.
  final fee = input.fixedFeeBasis == FixedFeeBasis.perUnit
      ? [
          for (final item in items)
            _cents(multiplyDecimals(sale.fixedFee, item.quantity)),
        ]
      : byNet(_cents(sale.fixedFee));
  final extraPackaging = byNet(_cents(sale.extraPackaging));
  final shipping = byNet(_cents(sale.shipping));

  final rows = <SaleAmounts>[
    for (var i = 0; i < items.length; i++)
      (
        gross: gross[i],
        discount: discount[i],
        net: net[i],
        commission: commission[i],
        tax: tax[i],
        fixedFee: fee[i],
        productCost: productCost[i],
        extraPackaging: extraPackaging[i],
        shipping: shipping[i],
        profit: subtractDecimals(
          net[i],
          _sum([
            commission[i],
            tax[i],
            fee[i],
            productCost[i],
            extraPackaging[i],
            shipping[i],
          ]),
        ),
      ),
  ];

  Decimal total(Decimal Function(SaleAmounts) column) => _sum(rows.map(column));
  final SaleAmounts totals = (
    gross: grossTotal,
    discount: discountTotal,
    net: netTotal,
    commission: total((row) => row.commission),
    tax: total((row) => row.tax),
    fixedFee: total((row) => row.fixedFee),
    productCost: total((row) => row.productCost),
    extraPackaging: total((row) => row.extraPackaging),
    shipping: total((row) => row.shipping),
    profit: total((row) => row.profit),
  );

  return PricingOk((
    units: quantities.fold(0, (units, quantity) => units + quantity),
    totals: totals,
    items: rows,
    margin: effectiveMargin(totals.profit, totals.net),
    isLoss: compareDecimals(totals.profit, Decimal(_zero)) < 0,
  ));
}
