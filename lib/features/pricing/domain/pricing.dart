/// Entradas, resultados e erros do motor de cálculo.
library;

import '../../../core/decimal.dart';
import '../../channels/domain/channel.dart';

/// Peso, tempos e custos adicionais são do lote; só a embalagem é por peça.
typedef MaterialInput = ({Decimal? weight, Decimal? costPerKg});

/// `null` é não informado.
final class BatchInput {
  const BatchInput({
    required this.pieces,
    required this.printMinutes,
    required this.materials,
    required this.averagePower,
    required this.energyTariff,
    required this.printerPrice,
    required this.printerLifespanHours,
    required this.maintenanceCostPerHour,
    required this.preparationMinutes,
    required this.finishingMinutes,
    required this.assemblyMinutes,
    required this.laborCostPerHour,
    required this.failureRate,
    required this.packagingPerPiece,
    required this.extraCosts,
  });

  final int? pieces;
  final int? printMinutes;
  final List<MaterialInput> materials;
  final Decimal? averagePower;
  final Decimal? energyTariff;
  final Decimal? printerPrice;
  final Decimal? printerLifespanHours;
  final Decimal? maintenanceCostPerHour;
  final int? preparationMinutes;
  final int? finishingMinutes;
  final int? assemblyMinutes;
  final Decimal? laborCostPerHour;
  final Decimal? failureRate;
  final Decimal? packagingPerPiece;
  final Decimal? extraCosts;
}

/// Na ordem do web, que é também a da soma.
enum CostComponent {
  material,
  energy,
  depreciation,
  maintenance,
  failureReserve,
  labor,
  packaging,
  extras,
}

/// `share` em 0–100; `null` é não aplicável.
typedef ComponentCost = ({Decimal amount, Decimal? share});

typedef BatchCost = ({
  Map<CostComponent, ComponentCost> components,
  Decimal total,
  Decimal unitCost,
  Decimal energyKwh,
  Decimal costPerGram,
  Decimal costPerHour,
});

final class SaleFees {
  const SaleFees({
    required this.commission,
    required this.tax,
    required this.fixedFee,
    required this.fixedFeeBasis,
    required this.unitsPerOrder,
  });

  final Decimal? commission;
  final Decimal? tax;
  final Decimal? fixedFee;
  final FixedFeeBasis? fixedFeeBasis;
  final int? unitsPerOrder;
}

enum PriceMode { markup, margin }

final class SaleTerms extends SaleFees {
  const SaleTerms({
    required super.commission,
    required super.tax,
    required super.fixedFee,
    required super.fixedFeeBasis,
    required super.unitsPerOrder,
    required this.priceMode,
    required this.markup,
    required this.margin,
  });

  final PriceMode? priceMode;
  final Decimal? markup;
  final Decimal? margin;
}

/// `netMargin` em 0–100; `null` é não aplicável.
typedef PriceEvaluation = ({
  Decimal price,
  Decimal fees,
  Decimal profit,
  Decimal? netMargin,
  bool isLoss,
});

typedef PriceQuote = ({Decimal minimum, PriceEvaluation suggested});

enum DiscountMode { amount, percent }

typedef SaleDiscount = ({DiscountMode mode, Decimal? value});

typedef SaleItemInput = ({int? quantity, Decimal? unitPrice, Decimal unitCost});

/// `null` é não informado; desconto, embalagem extra e frete vazios valem zero.
final class SaleInput {
  const SaleInput({
    required this.items,
    required this.discount,
    required this.commission,
    required this.tax,
    required this.fixedFee,
    required this.fixedFeeBasis,
    required this.extraPackaging,
    required this.shipping,
  });

  final List<SaleItemInput> items;
  final SaleDiscount discount;
  final Decimal? commission;
  final Decimal? tax;
  final Decimal? fixedFee;
  final FixedFeeBasis? fixedFeeBasis;
  final Decimal? extraPackaging;
  final Decimal? shipping;
}

/// Valores em centavos, da venda ou de um item.
typedef SaleAmounts = ({
  Decimal gross,
  Decimal discount,
  Decimal net,
  Decimal commission,
  Decimal tax,
  Decimal fixedFee,
  Decimal productCost,
  Decimal extraPackaging,
  Decimal shipping,
  Decimal profit,
});

/// `margin` em 0–100; `null` é não aplicável.
typedef SaleEvaluation = ({
  int units,
  SaleAmounts totals,
  List<SaleAmounts> items,
  Decimal? margin,
  bool isLoss,
});

/// Campo do lote ou das condições de venda.
sealed class PricingField {}

enum BatchField implements PricingField {
  pieces,
  printMinutes,
  materials,
  averagePower,
  energyTariff,
  printerPrice,
  printerLifespanHours,
  maintenanceCostPerHour,
  preparationMinutes,
  finishingMinutes,
  assemblyMinutes,
  laborCostPerHour,
  failureRate,
  packagingPerPiece,
  extraCosts,
}

enum TermsField implements PricingField {
  commission,
  tax,
  fixedFee,
  fixedFeeBasis,
  unitsPerOrder,
  priceMode,
  markup,
  margin,
  price,
}

/// Campo de uma linha de material.
sealed class MaterialField implements PricingField {
  const MaterialField(this.index);

  final int index;

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is MaterialField &&
      other.index == index;

  @override
  int get hashCode => Object.hash(runtimeType, index);

  @override
  String toString() => '$runtimeType($index)';
}

final class MaterialWeight extends MaterialField {
  const MaterialWeight(super.index);
}

final class MaterialCostPerKg extends MaterialField {
  const MaterialCostPerKg(super.index);
}

sealed class SaleField {}

enum SaleHeaderField implements SaleField {
  items,
  discount,
  commission,
  tax,
  fixedFee,
  fixedFeeBasis,
  extraPackaging,
  shipping,
}

/// Campo de um item da venda.
sealed class SaleItemField implements SaleField {
  const SaleItemField(this.index);

  final int index;

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is SaleItemField &&
      other.index == index;

  @override
  int get hashCode => Object.hash(runtimeType, index);

  @override
  String toString() => '$runtimeType($index)';
}

final class ItemQuantity extends SaleItemField {
  const ItemQuantity(super.index);
}

final class ItemUnitPrice extends SaleItemField {
  const ItemUnitPrice(super.index);
}

enum IssueReason { missing, negative, notPositive, limitReached, aboveGross }

typedef PricingIssue<F> = ({F field, IssueReason reason});

/// O resultado ou a lista completa de erros, sem exceção e sem texto de tela.
sealed class PricingResult<T, F> {
  const PricingResult();
}

final class PricingOk<T, F> extends PricingResult<T, F> {
  const PricingOk(this.value);

  final T value;
}

final class PricingFailed<T, F> extends PricingResult<T, F> {
  const PricingFailed(this.issues);

  final List<PricingIssue<F>> issues;
}
